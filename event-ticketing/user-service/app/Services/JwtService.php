<?php

namespace App\Services;

use Illuminate\Support\Facades\Env;
use Carbon\Carbon;

class JwtService {
    private $secret;

    public function __construct() {
        $this->secret = Env::get('JWT_SECRET');
    }

    public function encode($payload): string {
        $header = json_encode(['alg' => 'HS256', 'typ' => 'JWT']);
        $encodedHeader = base64UrlEncode($header);
        $encodedPayload = base64UrlEncode(json_encode($payload));
        $signature = hash_hmac('sha256', "$encodedHeader.$encodedPayload", [K
$this->secret, true);
        $encodedSignature = base64UrlEncode($signature);

        return "$encodedHeader.$encodedPayload.$encodedSignature";
    }

    public function decode(string $token): array {
        list($header, $payload, $signature) = explode('.', $token);

        if (hash_hmac('sha256', "$header.$payload", $this->secret, true) !=[2D[K
!== base64_decode($signature)) {
            throw new \Exception("Invalid signature");
        }

        return json_decode(base64UrlDecode($payload), true);
    }
}