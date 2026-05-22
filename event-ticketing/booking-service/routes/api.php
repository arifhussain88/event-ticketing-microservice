<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\BookingController;

Route::post('/api/bookings', [BookingController::class, 'store']);
Route::get('/api/bookings/{id}', [BookingController::class, 'show']);