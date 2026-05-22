<?php

namespace App\Jobs;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;

class PaymentProcessedJob implements ShouldQueue {
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    protected $booking_id;
    protected $user_id;
    protected $event_id;
    protected $event_name;
    protected $user_email;
    protected $amount;
    protected $transaction_ref;

    public function __construct($booking_id, $user_id, $event_id, $event_na[9D[K
$event_name, $user_email, $amount, $transaction_ref) {
        $this->booking_id = $booking_id;
        $this->user_id = $user_id;
        $this->event_id = $event_id;
        $this->event_name = $event_name;
        $this->user_email = $user_email;
        $this->amount = $amount;
        $this->transaction_ref = $transaction_ref;
    }

    public function handle() {
        // Simulate payment processing logic here
    }
}