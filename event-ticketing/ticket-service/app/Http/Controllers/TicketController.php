<?php

namespace App\Http\Controllers;

use App\Models\Ticket;
use Illuminate\Http\Request;

class TicketController extends Controller
{
    public function show($booking_id)
    {
        $ticket = Ticket::find($booking_id);

        if (!$ticket) {
            return response()->json(['message' => 'Ticket not found'], 404)[4D[K
404);
        }

        return response()->json($ticket);
    }
}