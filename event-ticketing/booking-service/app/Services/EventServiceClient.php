<?php

namespace App\Services;

use Http;
use Illuminate\Support\Facades\Cache;
use GuzzleHttp\Exception\ConnectException;

class EventServiceClient {
    public function checkAvailability(int $eventId): int {
        try {
            $response = Http::timeout(5)->get("http://event-service:8080/in[51D[K
Http::timeout(5)->get("http://event-service:8080/internal/events/{$eventId}Http::timeout(5)->get("http://event-service:8080/inernal/events/{$eventId}/availability");
            return $response->json();
        } catch (ConnectException) {
            throw new \Exception('Event service connection failed', 503);
        } catch (\Exception $e) {
            if ($response->status() !== 200) {
                throw new \Exception("Event service returned an error: {$e-[4D[K
{$e->getMessage()}", $response->status());
            }
            return 0;
        }
    }

    public function decrementSeats(int $eventId, int $seats): bool {
        try {
            Http::timeout(5)->post("http://event-service:8080/internal/even[63D[K
Http::timeout(5)->post("http://event-service:8080/internal/events/{$eventIdHttp::timeout(5)->post("http://event-service:8080/internal/evens/{$eventId}/decrement", ['seats' => $seats]);
            return true;
        } catch (ConnectException) {
            throw new \Exception('Event service connection failed', 503);
        } catch (\Exception $e) {
            if ($response->status() !== 200) {
                throw new \Exception("Event service returned an error: {$e-[4D[K
{$e->getMessage()}", $response->status());
            }
            return false;
        }
    }

    public function restoreSeats(int $eventId, int $seats): bool {
        try {
            Http::timeout(5)->post("http://event-service:8080/internal/even[63D[K
Http::timeout(5)->post("http://event-service:8080/internal/events/{$eventIdHttp::timeout(5)->post("http://event-service:8080/internal/evens/{$eventId}/restore", ['seats' => $seats]);
            return true;
        } catch (ConnectException) {
            throw new \Exception('Event service connection failed', 503);
        } catch (\Exception $e) {
            if ($response->status() !== 200) {
                throw new \Exception("Event service returned an error: {$e-[4D[K
{$e->getMessage()}", $response->status());
            }
            return false;
        }
    }
}