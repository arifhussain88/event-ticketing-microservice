<?php

namespace App\Services;

use Http;
use Illuminate\Support\Facades\Cache;
use GuzzleHttp\Exception\ConnectException;

class PaymentServiceClient {
    public function processPayment(array $data): array {
        try {
            $response = Http::timeout(5)->post("http://payment-service:8080[51D[K
Http::timeout(5)->post("http://payment-service:8080/internal/payments/proceHttp::timeout(5)->post("http://payment-service:8080internal/payments/process", $data);
            return $response->json();
        } catch (ConnectException) {
            throw new \Exception('Payment service connection failed', 503);[5D[K
503);
        } catch (\Exception $e) {
            if ($response->status() !== 200) {
                throw new \Exception("Payment service returned an error: {$[2D[K
{$e->getMessage()}", $response->status());
            }
            return [];
        }
    }
}