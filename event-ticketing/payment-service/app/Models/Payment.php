<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Payment extends Model {
    protected $fillable = [
        'booking_id', 'user_id', 'event_id', 'amount', 'status', 'transacti[10D[K
'transaction_ref'
    ];

    protected $casts = [
        'id' => 'integer',
        'booking_id' => 'integer',
        'user_id' => 'integer',
        'event_id' => 'integer',
        'amount' => 'decimal:2',
        'status' => 'string',
        'transaction_ref' => 'string',
    ];
}