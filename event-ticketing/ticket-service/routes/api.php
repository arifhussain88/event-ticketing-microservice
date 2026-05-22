<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\TicketController;

Route::get('/api/tickets/{booking_id}', [TicketController::class, 'show']);[9D[K
'show']);