<?php

namespace App\Jobs;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class BookingConfirmedJob implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    protected $data;

    public function __construct($data)
    {
        $this->data = $data;
    }

    public function handle()
    {
        $ticket_code = Str::uuid();
        $qr_string = base64_encode(json_encode([
            'booking_id' => $this->data['booking_id'],
            'user_id' => $this->data['user_id'],
            'event_id' => $this->data['event_id'],
            'ticket_code' => $ticket_code
        ]));

        Ticket::create([
            'booking_id' => $this->data['booking_id'],
            'user_id' => $this->data['user_id'],
            'event_id' => $this->data['event_id'],
            'ticket_code' => $ticket_code,
            'qr_string' => $qr_string
        ]);

        Log::info("Ticket generated: {$ticket_code} for booking {$this->dat[11D[K
{$this->data['booking_id']}");
    }
}