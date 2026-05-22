<?php

use Illuminate\Http\Request;

Route::post('/api/auth/register', function (Request $request) {
    return proxy($request, config('services.user.api.register'));
});

Route::post('/api/auth/login', function (Request $request) {
    return proxy($request, config('services.user.api.login'));
});

Route::middleware(['jwt'])->group(function () {
    Route::get('/api/events', function (Request $request) {
        return proxy($request, config('services.event.api.events'));
    });

    Route::get('/api/events/{id}', function (Request $request, $id) {
        return proxy($request, config('services.event.api.events_id', ['id'[5D[K
['id' => $id]));
    });

    Route::post('/api/bookings', function (Request $request) {
        return proxy($request, config('services.booking.api.bookings'));
    });

    Route::get('/api/bookings/{id}', function (Request $request, $id) {
        return proxy($request, config('services.booking.api.bookings_id', [[1D[K
['id' => $id]));
    });

    Route::get('/api/tickets/{id}', function (Request $request, $id) {
        return proxy($request, config('services.ticket.api.tickets_id', ['i[3D[K
['id' => $id]));
    });
});