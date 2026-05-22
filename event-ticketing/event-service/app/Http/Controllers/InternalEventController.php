<?php

namespace App\Http\Controllers;

use App\Models\Event;
use Illuminate\Http\Request;

class InternalEventController extends Controller
{
    public function availability($id)
    {
        $event = Event::find($id);
        if ($event) {
            return response()->json([
                'success' => true,
                'data' => [
                    'total_seats' => $event->total_seats,
                    'available_seats' => $event->available_seats
                ],
                'message' => 'Event availability fetched successfully.'
            ]);
        } else {
            return response()->json([
                'success' => false,
                'data' => null,
                'message' => 'Event not found.'
            ], 404);
        }
    }

    public function decrementSeats(Request $request, $id)
    {
        $event = Event::find($id);
        if ($event) {
            $quantity = $request->input('quantity', 1);
            if ($event->decreaseAvailableSeats($quantity)) {
                return response()->json([
                    'success' => true,
                    'data' => null,
                    'message' => "Successfully decremented {$quantity} seat[4D[K
seats."
                ]);
            } else {
                return response()->json([
                    'success' => false,
                    'data' => null,
                    'message' => "Not enough available seats to decrement."[11D[K
decrement."
                ], 400);
            }
        } else {
            return response()->json([
                'success' => false,
                'data' => null,
                'message' => 'Event not found.'
            ], 404);
        }
    }

    public function restoreSeats(Request $request, $id)
    {
        $event = Event::find($id);
        if ($event) {
            $quantity = $request->input('quantity', 1);
            $event->restoreAvailableSeats($quantity);
            return response()->json([
                'success' => true,
                'data' => null,
                'message' => "Successfully restored {$quantity} seats."
            ]);
        } else {
            return response()->json([
                'success' => false,
                'data' => null,
                'message' => 'Event not found.'
            ], 404);
        }
    }
}