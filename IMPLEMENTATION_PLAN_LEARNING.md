# Learning Implementation Plan - Microservices Architecture

**Goal:** Understand how microservices work by completing essential components  
**Timeline:** 5-9 days (learning project, not production)  
**Focus:** Job handlers, error handling, and end-to-end workflow

---

## Overview

This plan focuses on what you MUST implement to truly understand microservices architecture:

✅ **Essential (Will Implement):**
- 4 Job handlers (async communication pattern)
- Error handling (resilience pattern)
- End-to-end workflow testing (validation)

⏸️ **Optional (Implement Later):**
- Input validation (not architecture)
- Unit tests (not architecture)
- Payment gateway (not essential)
- API documentation (not architecture)

---

## Phase 1: Async Job Handlers (2-3 Days) 🔴 CRITICAL

### Why This Matters

This is THE core pattern in microservices. Without it, you won't understand how services communicate asynchronously. Currently jobs are queued but never processed.

### 1.1: BookingConfirmedJob

**What:** When a booking is created, this job processes the next step (payment)

**File:** `booking-service/app/Jobs/BookingConfirmedJob.php`

**What You'll Learn:**
- How to handle async job dispatch
- How to receive data in job handlers
- How to call other services from background jobs
- How to chain jobs together

**Implementation Steps:**

```php
<?php

namespace App\Jobs;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use App\Models\Booking;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class BookingConfirmedJob implements ShouldQueue
{
    use Dispatchable, Queueable;

    public $tries = 3;        // Retry 3 times if fails
    public $timeout = 300;    // 5 minute timeout

    public function __construct(public Booking $booking)
    {
    }

    public function handle()
    {
        Log::info('Processing booking', ['booking_id' => $this->booking->id]);

        try {
            // STEP 1: Call Payment Service
            $response = Http::timeout(5)->post('http://payment-service:8080/api/payments', [
                'booking_id' => $this->booking->id,
                'amount' => $this->booking->total_price,
                'user_id' => $this->booking->user_id,
            ]);

            if ($response->failed()) {
                throw new \Exception('Payment service error: ' . $response->status());
            }

            // STEP 2: Dispatch next job
            $payment = $response->json();
            dispatch(new PaymentProcessedJob($this->booking, $payment));

            // STEP 3: Log success
            Log::info('Booking confirmed job completed', ['booking_id' => $this->booking->id]);

        } catch (\Exception $e) {
            Log::error('Booking confirmed job failed', [
                'booking_id' => $this->booking->id,
                'error' => $e->getMessage(),
            ]);
            throw $e; // Rethrow to trigger retry
        }
    }

    public function failed(\Throwable $exception)
    {
        Log::error('Booking job failed permanently', [
            'booking_id' => $this->booking->id,
            'error' => $exception->getMessage(),
        ]);
    }
}
```

**Key Concepts:**
- `ShouldQueue` interface: This job runs asynchronously
- `$tries`: How many times to retry
- `$timeout`: Max execution time before timeout
- `handle()`: The actual work
- `failed()`: Called if all retries fail
- `throw $e`: Retrigger retry mechanism

**Testing:**
```bash
# Start queue worker
docker-compose exec booking-service php artisan queue:work redis --tries=3

# Create booking in another terminal
curl -X POST http://localhost:8003/api/bookings \
  -H "Content-Type: application/json" \
  -d '{"user_id": 1, "event_id": 1, "seats": [1,2,3]}'

# Watch queue worker process job
```

**Effort:** 4-6 hours

---

### 1.2: PaymentProcessedJob

**What:** When payment completes, this job generates ticket or handles failure

**File:** `payment-service/app/Jobs/PaymentProcessedJob.php`

**What You'll Learn:**
- Conditional job logic (success vs failure paths)
- Error recovery (release seats on payment failure)
- Chaining multiple services

**Implementation Steps:**

```php
<?php

namespace App\Jobs;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use App\Models\Booking;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\DB;

class PaymentProcessedJob implements ShouldQueue
{
    use Dispatchable, Queueable;

    public $tries = 3;
    public $timeout = 300;

    public function __construct(
        public Booking $booking,
        public array $payment
    ) {
    }

    public function handle()
    {
        Log::info('Processing payment result', [
            'booking_id' => $this->booking->id,
            'status' => $this->payment['status'],
        ]);

        try {
            if ($this->payment['status'] === 'success') {
                // STEP 1: Payment succeeded - generate ticket
                dispatch(new \App\Jobs\GenerateTicketJob($this->booking));
                
                // STEP 2: Update booking status
                $this->booking->update(['status' => 'confirmed']);

                Log::info('Payment successful, ticket generation queued', [
                    'booking_id' => $this->booking->id,
                ]);

            } else {
                // STEP 1: Payment failed - release seats
                $this->releaseSeat();
                
                // STEP 2: Update booking status
                $this->booking->update(['status' => 'failed']);

                Log::warning('Payment failed, seats released', [
                    'booking_id' => $this->booking->id,
                ]);
            }

        } catch (\Exception $e) {
            Log::error('Payment processing job failed', [
                'booking_id' => $this->booking->id,
                'error' => $e->getMessage(),
            ]);
            throw $e;
        }
    }

    private function releaseSeat()
    {
        // Release all seats back to available
        DB::table('seats')
            ->whereIn('id', $this->booking->seats)
            ->update(['status' => 'available', 'booking_id' => null]);
    }

    public function failed(\Throwable $exception)
    {
        Log::error('Payment processing job failed permanently', [
            'booking_id' => $this->booking->id,
            'error' => $exception->getMessage(),
        ]);
    }
}
```

**Key Concepts:**
- Conditional logic (if-else for different outcomes)
- Transaction handling (releasing resources on failure)
- Logging decisions for debugging
- Error recovery

**Testing:**
```bash
# Watch the payment → ticket generation flow
docker-compose logs -f ticket-service
```

**Effort:** 4-6 hours

---

### 1.3: GenerateTicketJob

**What:** When payment succeeds, create ticket for user

**File:** `ticket-service/app/Jobs/GenerateTicketJob.php`

**What You'll Learn:**
- Creating business data in response to events
- Generating unique identifiers
- Storing results for other services

**Implementation Steps:**

```php
<?php

namespace App\Jobs;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use App\Models\Booking;
use App\Models\Ticket;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class GenerateTicketJob implements ShouldQueue
{
    use Dispatchable, Queueable;

    public $tries = 3;
    public $timeout = 300;

    public function __construct(public Booking $booking)
    {
    }

    public function handle()
    {
        Log::info('Generating tickets', ['booking_id' => $this->booking->id]);

        try {
            // STEP 1: Generate unique ticket code
            $ticketCode = $this->generateTicketCode();

            // STEP 2: Create ticket record
            $ticket = Ticket::create([
                'booking_id' => $this->booking->id,
                'user_id' => $this->booking->user_id,
                'event_id' => $this->booking->event_id,
                'ticket_code' => $ticketCode,
                'status' => 'valid',
                'generated_at' => now(),
            ]);

            // STEP 3: Dispatch notification
            dispatch(new \App\Jobs\SendNotificationJob($this->booking, $ticket));

            // STEP 4: Update booking with ticket reference
            $this->booking->update(['ticket_id' => $ticket->id]);

            Log::info('Ticket generated successfully', [
                'booking_id' => $this->booking->id,
                'ticket_code' => $ticketCode,
            ]);

        } catch (\Exception $e) {
            Log::error('Ticket generation failed', [
                'booking_id' => $this->booking->id,
                'error' => $e->getMessage(),
            ]);
            throw $e;
        }
    }

    private function generateTicketCode(): string
    {
        // Generate unique ticket code: EVT-XXXXX-XXXXX
        return 'EVT-' . strtoupper(Str::random(5) . '-' . Str::random(5));
    }

    public function failed(\Throwable $exception)
    {
        Log::error('Ticket generation job failed permanently', [
            'booking_id' => $this->booking->id,
            'error' => $exception->getMessage(),
        ]);
    }
}
```

**Key Concepts:**
- Generating unique business data
- Storing results for later reference
- Passing data between jobs
- Service composition

**Testing:**
```bash
# Check tickets were created
docker-compose exec ticket-service php artisan tinker
>>> \App\Models\Ticket::latest()->first()
```

**Effort:** 3-4 hours

---

### 1.4: SendNotificationJob

**What:** When ticket generated, notify user

**File:** `notification-service/app/Jobs/SendNotificationJob.php`

**What You'll Learn:**
- Completing the event chain
- Logging business events
- Marking workflow complete

**Implementation Steps:**

```php
<?php

namespace App\Jobs;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use App\Models\Booking;
use App\Models\Ticket;
use App\Models\Notification;
use Illuminate\Support\Facades\Log;

class SendNotificationJob implements ShouldQueue
{
    use Dispatchable, Queueable;

    public $tries = 3;
    public $timeout = 300;

    public function __construct(
        public Booking $booking,
        public Ticket $ticket
    ) {
    }

    public function handle()
    {
        Log::info('Sending notification', [
            'booking_id' => $this->booking->id,
            'user_id' => $this->booking->user_id,
        ]);

        try {
            // STEP 1: Create notification record
            $notification = Notification::create([
                'booking_id' => $this->booking->id,
                'user_id' => $this->booking->user_id,
                'type' => 'booking_confirmation',
                'subject' => 'Your booking is confirmed!',
                'body' => "Your ticket code is: {$this->ticket->ticket_code}",
                'sent_at' => now(),
            ]);

            // STEP 2: Log the notification
            Log::info('Notification recorded', [
                'booking_id' => $this->booking->id,
                'notification_id' => $notification->id,
                'ticket_code' => $this->ticket->ticket_code,
            ]);

            // STEP 3: Complete workflow
            $this->booking->update(['status' => 'completed']);

            Log::info('Booking workflow complete!', [
                'booking_id' => $this->booking->id,
                'ticket_code' => $this->ticket->ticket_code,
            ]);

        } catch (\Exception $e) {
            Log::error('Notification job failed', [
                'booking_id' => $this->booking->id,
                'error' => $e->getMessage(),
            ]);
            throw $e;
        }
    }

    public function failed(\Throwable $exception)
    {
        Log::error('Notification job failed permanently', [
            'booking_id' => $this->booking->id,
            'error' => $exception->getMessage(),
        ]);
    }
}
```

**Key Concepts:**
- Completing event chains
- Recording all business events
- Logging the complete workflow
- Marking workflow complete

**Testing:**
```bash
# Check notifications were created
docker-compose exec notification-service php artisan tinker
>>> \App\Models\Notification::latest()->first()

# Check full booking flow in logs
docker-compose logs | grep "Booking workflow complete"
```

**Effort:** 2-3 hours

---

**Phase 1 Total Effort:** 13-19 hours (2-3 days)

---

## Phase 2: Error Handling & Resilience (1-2 Days) 🟡 IMPORTANT

### Why This Matters

Understanding failure scenarios is crucial. Services fail, networks fail, databases fail. Real microservices are built on resilience.

### 2.1: Add Error Handling to All Job Handlers

Update each job handler with:
- Try-catch blocks
- Specific error messages
- Retry logic
- Logging context

### 2.2: Add Timeout Protection

```php
// In each service calling another service
$response = Http::timeout(5)
    ->post('http://other-service:8080/api/endpoint', [...]);
```

### 2.3: Test Failure Scenarios

1. **Stop a service** - See what happens
   ```bash
   docker-compose stop payment-service
   docker-compose exec booking-service php artisan queue:work redis
   # Watch job retry 3 times then fail
   ```

2. **Corrupt data** - See recovery
3. **Queue failure** - See queue backup

**Effort:** 4-6 hours

---

## Phase 3: End-to-End Testing (1-2 Days) 🟡 IMPORTANT

### Test Complete Workflow

```bash
# Terminal 1: Start queue workers
docker-compose exec booking-service php artisan queue:work redis
docker-compose exec payment-service php artisan queue:work redis
docker-compose exec ticket-service php artisan queue:work redis
docker-compose exec notification-service php artisan queue:work redis

# Terminal 2: Perform workflow
# 1. Register user
curl -X POST http://localhost:8001/api/register \
  -H "Content-Type: application/json" \
  -d '{"name":"John","email":"john@test.com","password":"pass123"}'

# 2. Login and get token
TOKEN=$(curl -X POST http://localhost:8001/api/login \
  -H "Content-Type: application/json" \
  -d '{"email":"john@test.com","password":"pass123"}' | jq -r '.token')

# 3. Create event
curl -X POST http://localhost:8002/api/events \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"name":"Concert","date":"2024-07-20","price":99.99}'

# 4. Book event
curl -X POST http://localhost:8003/api/bookings \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"event_id":1,"seats":[1,2]}'

# Terminal 3: Watch logs
docker-compose logs -f
# You should see:
# - BookingConfirmedJob starts
# - PaymentProcessedJob starts
# - GenerateTicketJob starts
# - SendNotificationJob starts
# - "Booking workflow complete!"
```

### Verify Each Step

1. Booking created in database
2. Payment recorded
3. Ticket generated with unique code
4. Notification logged

**Effort:** 3-4 hours

---

## Phase 4: Documentation (1-2 Days) 🟡 OPTIONAL

### What to Document

1. **Architecture Diagrams**
   - Service interaction flow
   - Job queue flow
   - Database schema

2. **Workflow Examples**
   - Happy path (success)
   - Failure scenarios
   - Retry behavior

3. **Code Comments**
   - Explain why jobs are async
   - Explain error handling
   - Explain retries

4. **Troubleshooting Guide**
   - Queue worker won't start
   - Jobs stuck in queue
   - Services can't communicate

**Effort:** 3-4 hours

---

## What NOT to Do

❌ **Don't optimize prematurely**
- Focus on understanding first
- Optimize after it works

❌ **Don't add features not in plan**
- Validation, tests, documentation - all optional
- Focus on job handlers first

❌ **Don't integrate real payment gateway**
- Leave as placeholder
- Not essential to understand architecture

❌ **Don't try to scale**
- Single instance sufficient for learning
- Scaling comes later

---

## Success Criteria

When you finish, you should understand:

- ✅ How async jobs work
- ✅ How services communicate via queues
- ✅ How workflows chain together
- ✅ What happens when services fail
- ✅ Why microservices pattern is powerful
- ✅ When to use sync vs async communication
- ✅ Database per service benefits
- ✅ Service independence and scaling

---

## Progress Tracking

Update as you implement:

| Component | Status | Date | Notes |
|-----------|--------|------|-------|
| BookingConfirmedJob | [ ] | | |
| PaymentProcessedJob | [ ] | | |
| GenerateTicketJob | [ ] | | |
| SendNotificationJob | [ ] | | |
| Error Handling | [ ] | | |
| End-to-End Test | [ ] | | |
| Documentation | [ ] | | |

---

## Resources

- **Understanding the patterns:** [MICROSERVICES_ARCHITECTURE_GUIDE.md](./MICROSERVICES_ARCHITECTURE_GUIDE.md)
- **Status and service details:** [PROJECT_STATUS.md](./PROJECT_STATUS.md)
- **Quick reference:** [QUICK_REFERENCE.md](./QUICK_REFERENCE.md)

---

**Document Version:** 1.0  
**Purpose:** Learning-Focused Implementation  
**Created:** May 22, 2026
