<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;

class JwtMiddleware
{
    public function handle(Request $request, Closure $next)
    {
        $token = $request->header('Authorization');
        if (!$token || !preg_match('/^Bearer\s+(\S+)$/', $token, $matches))[10D[K
$matches)) {
            return response()->json(['success' => false, 'data' => null, 'm[2D[K
'message' => 'Unauthorized'], 401);
        }

        $payload = $this->validateToken($matches[1]);
        if (!$payload) {
            return response()->json(['success' => false, 'data' => null, 'm[2D[K
'message' => 'Unauthorized'], 401);
        }

        $request->attributes->set('jwt_payload', $payload);
        return $next($request);
    }

    private function validateToken(string $token): ?array
    {
        try {
            $header = base64_decode(explode('.', $token)[0]);
            $payload = base64_decode(explode('.', $token)[1]);

            if ($header !== json_encode(['alg' => 'HS256', 'typ' => 'JWT'])[7D[K
'JWT'])) {
                return null;
            }

            return json_decode($payload, true);
        } catch (\Exception $e) {
            return null;
        }
    }
}