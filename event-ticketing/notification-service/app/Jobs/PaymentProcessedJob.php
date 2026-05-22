<?php

namespace App\Jobs;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Log;

class PaymentProcessedJob implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    protected $user_email;
    protected $event_name;
    protected $booking_id;
    protected $amount;
    protected $transaction_ref;

    public function __construct($data)
    {
        $this->user_email = $data['user_email'];
        $this->event_name = $data['event_name'];
        $this->booking_id = $data['booking_id'];
        $this->amount = $data['amount'];
        $this->transaction_ref = $data['transaction_ref'];
    }

    public function handle()
    {
        Log::info("TO: {$this->user_email}\nEVENT: {$this->event_name}\nBOO[24D[K
{$this->event_name}\nBOOKING REF: {$this->booking_id}\nAMOUNT PAID: {$this-[7D[K
{$this->amount}\nTRANSACTION: {$this->transaction_ref}");
    }
}