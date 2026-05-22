<?php

namespace App\Jobs;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\MustBeQueued;
use Illuminate\Queue\SerializesModels;
use App\Models\Booking;
use Cache;

class BookingConfirmedJob implements ShouldQueue {
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    protected $booking_id;
    protected $user_id;
    protected $event_id;
    protected $seats_booked;
    protected $total_amount;

    public function __construct($booking_id, $user_id, $event_id, $seats_bo[9D[K
$seats_booked, $total_amount) {
        $this->booking_id = $booking_id;
        $this->user_id = $user_id;
        $this->event_id = $event_id;
        $this->seats_booked = $seats_booked;
        $this->total_amount = $total_amount;
    }

    public function handle() {
        // Logic to handle the confirmed booking
    }
}