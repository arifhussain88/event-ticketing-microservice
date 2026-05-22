<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Booking;
use App\Services\EventServiceClient;
use App\Services\PaymentServiceClient;
use Cache;

class BookingController extends Controller {
    protected $eventServiceClient;
    protected $paymentServiceClient;

    public function __construct(EventServiceClient $eventServiceClient, Pay[3D[K
PaymentServiceClient $paymentServiceClient) {
        $this->eventServiceClient = $eventServiceClient;
        $this->paymentServiceClient = $paymentServiceClient;
    }

    public function store(Request $request) {
        $validatedData = $request->validate([
            'user_id' => 'required|integer',
            'event_id' => 'required|integer',
            'seats_booked' => 'required|integer|min:1',
            'total_amount' => 'required|numeric'
        ]);

        try {
            $availableSeats = $this->eventServiceClient->checkAvailability([45D[K
$this->eventServiceClient->checkAvailability($validatedData['event_id']);
            if ($validatedData['seats_booked'] > $availableSeats) {
                return response()->json(['success' => false, 'message' => '[1D[K
'Not enough seats available'], 400);
            }

            if (!$this->eventServiceClient->decrementSeats($validatedData['[60D[K
(!$this->eventServiceClient->decrementSeats($validatedData['event_id'], $va[3D[K
$validatedData['seats_booked'])) {
                return response()->json(['success' => false, 'message' => '[1D[K
'Failed to decrement seats'], 500);
            }

            $booking = Booking::create([
                'user_id' => $validatedData['user_id'],
                'event_id' => $validatedData['event_id'],
                'seats_booked' => $validatedData['seats_booked'],
                'status' => 'pending',
                'total_amount' => $validatedData['total_amount']
            ]);

            $paymentResult = $this->paymentServiceClient->processPayment([
                'booking_id' => $booking->id,
                'user_id' => $booking->user_id,
                'event_id' => $booking->event_id,
                'seats_booked' => $booking->seats_booked,
                'total_amount' => $booking->total_amount
            ]);

            if ($paymentResult['success'] === false) {
                $this->eventServiceClient->restoreSeats($validatedData['eve[59D[K
$this->eventServiceClient->restoreSeats($validatedData['event_id'], $valida[7D[K
$validatedData['seats_booked']);
                Booking::where('id', $booking->id)->update(['status' => 'fa[3D[K
'failed']);
                return response()->json(['success' => false, 'message' => $[1D[K
$paymentResult['message']], 500);
            }

            Booking::where('id', $booking->id)->update(['status' => 'confir[7D[K
'confirmed']);

            BookingConfirmedJob::dispatch($booking->id, $booking->user_id, [K
$booking->event_id, $booking->seats_booked, $booking->total_amount);

            return response()->json(['success' => true, 'data' => $booking][9D[K
$booking], 201);
        } catch (\Exception $e) {
            return response()->json(['success' => false, 'message' => $e->g[5D[K
$e->getMessage()], 500);
        }
    }

    public function show($id) {
        $booking = Booking::find($id);
        if ($booking) {
            return response()->json(['success' => true, 'data' => $booking][9D[K
$booking], 200);
        } else {
            return response()->json(['success' => false, 'message' => 'Book[5D[K
'Booking not found'], 404);
        }
    }
}