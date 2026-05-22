<?php

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/events', [EventController::class, 'index']);
    Route::get('/events/{id}', [EventController::class, 'show']);
});

Route::prefix('/internal')->group(function () {
    Route::get('/events/{id}/availability', [InternalEventController::class[31D[K
[InternalEventController::class, 'availability']);
    Route::post('/events/{id}/decrement-seats', [InternalEventController::c[27D[K
[InternalEventController::class, 'decrementSeats']);
    Route::post('/events/{id}/restore-seats', [InternalEventController::cla[29D[K
[InternalEventController::class, 'restoreSeats']);
});