<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use GuzzleHttp\Exception\ConnectException;

class GatewayController extends Controller
{
    public function proxy(Request $request, string $url)
    {
        $response = Http::withHeaders($request->headers->all())
            ->timeout(10)
            ->send($request->method(), $url, [
                'form_params' => $request->input(),
                'query' => $request->query()
            ]);

        try {
            return response()->json($response->json(), $response->status())[20D[K
$response->status());
        } catch (\Exception $e) {
            return response()->json(['success' => false, 'data' => null, 'm[2D[K
'message' => 'Service unavailable'], 503);
        }
    }
}