<?php

namespace App\Http\Controllers;

use App\Models\Event;
use Illuminate\Http\Request;

class EventController extends Controller
{
    public function index()
    {
        return response()->json([
            'success' => true,
            'data' => Event::all(),
            'message' => 'Events fetched successfully.'
        ]);
    }

    public function show($id)
    {
        $event = Event::find($id);
        if ($event) {
            return response()->json([
                'success' => true,
                'data' => $event,
                'message' => 'Event fetched successfully.'
            ]);
        } else {
            return response()->json([
                'success' => false,
                'data' => null,
                'message' => 'Event not found.'
            ], 404);
        }
    }

    public function store(Request $request)
    {
        $event = Event::create($request->all());
        return response()->json([
            'success' => true,
            'data' => $event,
            'message' => 'Event created successfully.'
        ], 201);
    }
}