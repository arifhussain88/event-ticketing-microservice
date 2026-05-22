<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Payment;
use App\Jobs\PaymentProcessedJob;
use Illuminate\Support\Facades\Queue;

class InternalPaymentController extends Controller {
    public function process(Request $request) {
        $transaction_ref = uniqid('TXN_', true);

        Payment::create([
            'booking_id' => $request->booking_id,
            'user_id' => $request->user_id,
            'event_id' => $request->event_id,
            'amount' => $request->amount,
            'status' => 'success',
            'transaction_ref' => $transaction_ref,
        ]);

        Queue::dispatch(new PaymentProcessedJob(
            $request->booking_id,
            $request->user_id,
            $request->event_id,
            $request->event_name,
            $request->user_email,
            $request->amount,
            $transaction_ref
        ));

        return response()->json([
            'success' => true,
            'data' => ['transaction_ref' => $transaction_ref],
            'message' => 'Payment processed',
        ]);
    }
}