# Microservices Architecture Guide - Learning Resource

**Purpose:** Understand how microservices architecture works through the Event Ticketing Platform  
**Created:** May 22, 2026

---

## 🎯 What You'll Learn

This project demonstrates real-world microservices patterns. By studying it, you'll understand:

1. **Service Boundaries** - How to split functionality into independent services
2. **Inter-Service Communication** - How services talk to each other
3. **Async Workflows** - How to coordinate work across services
4. **Data Isolation** - Each service owns its own database
5. **Failure Handling** - What happens when services fail
6. **Scalability** - How to scale individual services independently

---

## 📐 Architecture Overview

### Service Decomposition

```
MONOLITH (Bad)                    MICROSERVICES (Good)
┌─────────────────────────────┐   ┌──────────┐  ┌──────────┐  ┌──────────┐
│  User Management            │   │  User    │  │  Event   │  │ Booking  │
│  Event Management           │   │  Service │  │  Service │  │ Service  │
│  Booking System             │   └──────────┘  └──────────┘  └──────────┘
│  Payment Processing         │        ↓             ↓             ↓
│  Ticket Generation          │      MySQL         MySQL         MySQL
│  Notifications              │
│                             │
│  Single DB                  │   All services can scale, deploy,
│  Hard to scale              │   and update independently
└─────────────────────────────┘
```

### Your Project Structure

```
7 Independent Services + 1 API Gateway
├─ API Gateway (8000)          → Single entry point
├─ User Service (8001)         → User data & auth
├─ Event Service (8002)        → Event catalog
├─ Booking Service (8003)      → Orchestrates booking workflow
├─ Payment Service (8004)      → Payment records (intentionally simple)
├─ Ticket Service (8005)       → Ticket generation
└─ Notification Service (8006) → User notifications

Shared Infrastructure:
├─ MySQL Database              → Each service has own tables
├─ Redis                       → Message queue & cache
└─ Docker Network              → Service discovery
```

---

## 🔗 Key Microservices Patterns in Your Project

### 1. API Gateway Pattern

**What:** Single entry point for all client requests

**Your Implementation:**
```
Client → API Gateway (8000) → Routes to:
                               ├─ User Service (8001)
                               ├─ Event Service (8002)
                               ├─ Booking Service (8003)
                               └─ Other Services
```

**Benefits:**
- Clients see single API endpoint
- Centralized authentication (JWT validation)
- Easy to add rate limiting, logging, version management
- Can route requests intelligently

**In Your Code:**
- API Gateway acts as Nginx reverse proxy
- Extracts JWT token and validates
- Forwards request to appropriate backend service
- Returns response to client

---

### 2. Service Boundaries Pattern

**What:** Each service owns specific business capability

**Your Services:**

| Service | Owns | Responsible For |
|---------|------|-----------------|
| **User Service** | Users table | Authentication, user registration |
| **Event Service** | Events, seats tables | Event catalog, seat inventory |
| **Booking Service** | Bookings table | Order processing, workflow orchestration |
| **Payment Service** | Payments table | Payment records |
| **Ticket Service** | Tickets table | Ticket generation and tracking |
| **Notification Service** | Notifications table | Sending user notifications |

**Key Rule:** A service ONLY directly accesses its own database.
```php
// ✅ GOOD - User Service queries users table
$user = User::find($id);

// ❌ BAD - User Service should NOT query bookings table
$booking = Booking::where('user_id', $id)->first(); // DON'T DO THIS!
```

**Why?**
- Prevents tight coupling
- Allows independent scaling
- Each service can choose own database type
- Services can evolve independently

---

### 3. Synchronous Communication (HTTP/REST)

**What:** One service directly calls another via HTTP

**Example - Booking Service calls User Service:**
```php
// In BookingService Controller
public function create(Request $request)
{
    // Need user data? Call User Service
    $user = Http::get('http://user-service:8080/api/users/' . $request->user_id);
    
    // Create booking
    $booking = Booking::create([...]);
    
    return $response;
}
```

**Pros:**
- Simple to understand
- Immediate feedback
- Good for simple lookups

**Cons:**
- Tightly coupled
- If User Service is slow/down, Booking Service fails
- Not ideal for long-running operations

---

### 4. Asynchronous Communication (Message Queue)

**What:** Services communicate through a message queue instead of direct calls

**Your Project Uses Redis Queue:**

```
Booking Service wants to trigger payment:

INSTEAD OF:
Booking Service → PaymentService → Wait for response

DO THIS:
Booking Service → Redis Queue (async job)
                 ↓
            PaymentService picks up job later
            ↓
            Executes whenever ready
            ↓
            Updates database
```

**How It Works in Code:**

```php
// Step 1: BookingService creates a job and queues it
dispatch(new BookingConfirmedJob($booking));

// Step 2: Job sits in Redis queue
// Step 3: Queue worker (separate process) picks it up
// Step 4: Job handler executes the logic

// In the job handler:
class BookingConfirmedJob implements ShouldQueue
{
    public function handle()
    {
        // Process payment
        // This runs LATER, not blocking the API request
    }
}
```

**Why This Matters:**

```
Scenario: 100 users book events simultaneously

Synchronous (Blocking):
Request 1: Book → Call PaymentService → Wait 5s → Return
Request 2: Book → Queue behind Request 1 → Wait 10s → Return
Request 3: Book → Queue behind Request 2 → Wait 15s → Return
Result: Slow API, users frustrated

Asynchronous (Non-blocking):
Request 1: Book → Queue job → Return immediately (100ms)
Request 2: Book → Queue job → Return immediately (100ms)
Request 3: Book → Queue job → Return immediately (100ms)
Workers: Process queued jobs in background at own pace
Result: Fast API, users happy
```

**This Is The Key Pattern To Understand!**

---

### 5. Event-Driven Architecture

**What:** Services react to events that happen

**Your Booking Workflow (Event-Driven):**

```
1. User books event
   ↓ Booking created event
   ↓
2. BookingConfirmedJob triggered
   ├─ Call Payment Service
   ├─ Get payment result
   ↓ PaymentProcessed event
   ↓
3. PaymentProcessedJob triggered
   ├─ If payment succeeded
   ↓ GenerateTicket event
   ↓
4. GenerateTicketJob triggered
   ├─ Create ticket
   ↓ TicketGenerated event
   ↓
5. SendNotificationJob triggered
   ├─ Send email to user
   ↓
6. Complete! User has ticket

If payment fails at step 2:
   ↓ PaymentFailed event
   ↓
   Release seats back to available
   Notify user payment failed
   End workflow
```

**This is CRUCIAL to understand!**

Each step triggers the next step through asynchronous jobs.

---

### 6. Database Per Service Pattern

**What:** Each microservice has its own database

**Your Project:**
```
User Service          Event Service       Booking Service
├─ users table        ├─ events table      ├─ bookings table
└─ MySQL              ├─ seats table       ├─ booking_items table
                      └─ MySQL            └─ MySQL

Payment Service       Ticket Service      Notification Service
├─ payments table     ├─ tickets table     ├─ notifications table
└─ MySQL             └─ MySQL            └─ MySQL
```

**Benefits:**
- Each service can choose database type (MySQL, PostgreSQL, MongoDB, etc.)
- No shared database means no bottleneck
- Services scale independently
- Data is truly isolated

**Tradeoff:**
- No direct SQL joins across services
- Must call service APIs to fetch related data
- Eventual consistency instead of immediate consistency

---

### 7. Service Discovery

**What:** Services find each other automatically

**In Docker Compose:**
```yaml
services:
  user-service:
    container_name: user-service
    # Now other services can reach it via http://user-service:8080
  
  booking-service:
    # Can call: http://user-service:8080/api/users
    # DNS resolves 'user-service' to container IP
```

**Benefits:**
- No hardcoded IPs/URLs
- Services can move without code changes
- Self-healing in orchestration platforms (Kubernetes)

---

### 8. Resilience Patterns

**What:** How to handle when services fail

**Your Project Should Implement:**

**a) Circuit Breaker Pattern**
```
When calling another service:
├─ Closed (normal): Call service
├─ Open (failing): Don't call, fail fast
└─ Half-open: Try one request to test if recovered

Example:
Booking Service calls Payment Service
- If fails 5 times: Open circuit
- Fail immediately without waiting
- Every 30s: Try one request (half-open)
- If succeeds: Close circuit again
```

**b) Retry Logic**
```
Job fails → Retry after 5 seconds
Job fails → Retry after 30 seconds
Job fails → Retry after 5 minutes
Job fails 3 times → Give up and log error
```

**c) Timeout Protection**
```
Booking Service calls Event Service:
- Set timeout: 5 seconds
- If no response in 5s: Fail and return error
- Don't wait forever for dead service
```

---

## 🔄 The Complete Booking Flow (Explained)

### Step-by-Step What Happens

```
┌─────────────────────────────────────────────────────────────────┐
│ USER makes POST /api/bookings (via API Gateway)                │
└─────────────────────────────────────────────────────────────────┘
          ↓
┌─────────────────────────────────────────────────────────────────┐
│ API Gateway                                                      │
│ 1. Extract JWT token                                            │
│ 2. Validate token (is user logged in?)                          │
│ 3. Route to Booking Service                                     │
│ 4. Return response                                              │
└─────────────────────────────────────────────────────────────────┘
          ↓
┌─────────────────────────────────────────────────────────────────┐
│ Booking Service (SYNCHRONOUS)                                   │
│ 1. Parse request: which user, which event, which seats          │
│ 2. CALL Event Service: Check if seats available                │
│ 3. CALL User Service: Verify user exists                       │
│ 4. Lock seats in database                                       │
│ 5. Create booking record                                        │
│ 6. IMMEDIATELY return booking_id to user (HTTP response)       │
│ 7. Dispatch BookingConfirmedJob to Redis queue                 │
└─────────────────────────────────────────────────────────────────┘
          ↓ (Job queued in Redis, API request COMPLETE)
          
┌─────────────────────────────────────────────────────────────────┐
│ Redis Queue Worker (ASYNCHRONOUS - happens later)              │
│ Picks up BookingConfirmedJob                                    │
└─────────────────────────────────────────────────────────────────┘
          ↓
┌─────────────────────────────────────────────────────────────────┐
│ Payment Service (via Job Handler)                              │
│ 1. Process payment (record payment attempt)                     │
│ 2. Return success/failure                                       │
│ 3. Dispatch PaymentProcessedJob                                │
└─────────────────────────────────────────────────────────────────┘
          ↓
┌─────────────────────────────────────────────────────────────────┐
│ Queue Worker picks up PaymentProcessedJob                      │
│ If payment succeeded:                                           │
│   → Dispatch GenerateTicketJob                                 │
│ If payment failed:                                             │
│   → Release seats back to available                            │
│   → Send failure notification                                  │
└─────────────────────────────────────────────────────────────────┘
          ↓ (if success)
┌─────────────────────────────────────────────────────────────────┐
│ Ticket Service (via Job Handler)                               │
│ 1. Generate unique ticket code                                 │
│ 2. Create ticket record                                        │
│ 3. Dispatch SendNotificationJob                                │
└─────────────────────────────────────────────────────────────────┘
          ↓
┌─────────────────────────────────────────────────────────────────┐
│ Notification Service (via Job Handler)                         │
│ 1. Load email template                                         │
│ 2. Render with ticket data                                     │
│ 3. Send email to user                                          │
│ 4. Record notification sent                                    │
└─────────────────────────────────────────────────────────────────┘
          ↓
┌─────────────────────────────────────────────────────────────────┐
│ COMPLETE! User has:                                            │
│ - Booking confirmation (immediate)                            │
│ - Payment processed (within seconds)                          │
│ - Ticket generated (within seconds)                           │
│ - Email notification (within seconds)                         │
└─────────────────────────────────────────────────────────────────┘
```

### Key Insight: Two-Phase Processing

```
PHASE 1 (User-facing, SYNCHRONOUS):
Book event → Validate → Reserve seats → Return booking_id
Takes: 100-500ms
User: Gets immediate response

PHASE 2 (Background, ASYNCHRONOUS):
Process payment → Generate ticket → Send email
Takes: 1-5 seconds (at own pace)
User: Doesn't wait, already has booking_id
```

This is the POWER of microservices with async queues!

---

## 🏗️ Essential Code Patterns to Learn

### 1. Service-to-Service HTTP Call

```php
// In any service controller
use Illuminate\Support\Facades\Http;

class BookingController
{
    public function store(Request $request)
    {
        // Call another service
        $response = Http::get('http://event-service:8080/api/events/' . $request->event_id);
        
        if ($response->failed()) {
            // Handle: Event Service is down
            return response()->json(['error' => 'Event service unavailable'], 503);
        }
        
        $event = $response->json();
        // Use event data...
    }
}
```

**Key Points:**
- Use service container name (DNS) not localhost
- Always handle failure cases
- Consider adding timeout
- Consider adding retry logic

---

### 2. Dispatching Async Jobs

```php
// In Booking Service
use App\Jobs\BookingConfirmedJob;

class BookingController
{
    public function store(Request $request)
    {
        // Create booking (synchronous)
        $booking = Booking::create([...]);
        
        // Queue job for later (asynchronous)
        dispatch(new BookingConfirmedJob($booking));
        
        // Return immediately - user gets response
        return response()->json(['booking_id' => $booking->id]);
    }
}
```

**Flow:**
1. Booking created
2. Job queued to Redis
3. Response sent to user immediately
4. Job worker picks up job when ready
5. Job executes asynchronously

---

### 3. Job Handler Implementation

```php
// In Payment Service: app/Jobs/PaymentProcessedJob.php
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;

class PaymentProcessedJob implements ShouldQueue
{
    use Queueable;
    
    public $tries = 3;      // Retry 3 times if fails
    public $timeout = 300;  // 5 minute timeout
    
    public function __construct(public Booking $booking)
    {
    }
    
    public function handle()
    {
        // This runs LATER (asynchronously)
        // Process payment
        $payment = Payment::create([
            'booking_id' => $this->booking->id,
            'amount' => $this->booking->total_price,
            'status' => 'success', // or real gateway call
        ]);
        
        // Dispatch next job in workflow
        if ($payment->status === 'success') {
            dispatch(new GenerateTicketJob($this->booking));
        } else {
            // Handle payment failure
        }
    }
    
    public function failed(Throwable $exception)
    {
        // Called if job fails after all retries
        Log::error('Payment processing failed', [
            'booking_id' => $this->booking->id,
            'error' => $exception->getMessage(),
        ]);
    }
}
```

**Key Concepts:**
- `ShouldQueue`: Tells Laravel this should be queued
- `$tries`: How many retry attempts
- `$timeout`: Max execution time
- `handle()`: The actual work
- `failed()`: Error handling

---

### 4. Database Isolation (Each Service Gets Own Tables)

```php
// User Service: app/Models/User.php
namespace UserService\App\Models;
class User extends Model {
    // ONLY queries users table
}

// Booking Service: app/Models/Booking.php
namespace BookingService\App\Models;
class Booking extends Model {
    // ONLY queries bookings table
    // NEVER queries users table directly
    
    public function getUser()
    {
        // Must call User Service API if need user data
        return Http::get('http://user-service:8080/api/users/' . $this->user_id);
    }
}
```

**Benefits:**
- Clear service boundaries
- No accidental tight coupling
- Services can evolve independently

---

## 💡 What NOT To Do (Anti-Patterns)

### ❌ Anti-Pattern 1: Services Sharing Database

```
DON'T:
User Service ──┐
               ├──→ Shared MySQL Database
Booking Service─┘

Problems:
- Tight coupling
- Can't scale independently
- Hard to evolve schema
- Service boundaries unclear
```

### ❌ Anti-Pattern 2: Synchronous Everything

```
DON'T:
User books
  ↓
Call Payment Service (wait 5s)
  ↓
Call Ticket Service (wait 3s)
  ↓
Call Notification Service (wait 2s)
  ↓
Return to user (after 10s total)

Problems:
- Slow API (10 seconds!)
- If any service slow → entire flow slow
- If any service down → entire flow fails
```

### ❌ Anti-Pattern 3: Calling Non-Essential Services

```
DON'T:
When creating booking, call ALL services:
  ├─ Call Payment Service
  ├─ Call Ticket Service
  ├─ Call Notification Service
  ├─ Call Event Service
  ├─ Call User Service
  ├─ Call Something Else Service

Problems:
- Depends on too many services
- Single point of failure multiplies
- Slow (one call is always slowest)
- Hard to test
```

---

## 📊 Scalability & Independent Deployment

### Why Microservices Scale Better

```
Monolith Problem:
Heavy load on payment processing
  ↓ Must scale ENTIRE app
  ↓ Deploy new servers with ALL services
  ↓ Wasteful (booking service doesn't need scaling)
  ↓ Expensive

Microservices Solution:
Heavy load on payment processing
  ↓ Scale ONLY Payment Service
  ↓ Deploy 2x more Payment Service instances
  ↓ Other services untouched
  ↓ Efficient & cheap
```

### Your Project Can Scale Like This

```
Single instances:
user-service (1)
event-service (1)
booking-service (1)
payment-service (1)
ticket-service (1)
notification-service (1)

High load scenario:
user-service (1)        ← Low load, stay at 1
event-service (3)       ← High load, scale to 3
booking-service (2)     ← Medium load, scale to 2
payment-service (4)     ← Very high load, scale to 4
ticket-service (1)      ← Low load, stay at 1
notification-service (2) ← Medium load, scale to 2

Load Balancer:
Distributes requests to multiple instances of same service
user-service:8001 → instance 1
event-service:8002 → instance 1, 2, or 3 (round-robin)
booking-service:8003 → instance 1 or 2
```

---

## 🎓 Learning Path

### Phase 1: Understand Service Separation (Week 1)
- [ ] Study the 7 services and their responsibilities
- [ ] Understand database per service pattern
- [ ] Map out what each service owns

### Phase 2: Understand Communication (Week 2)
- [ ] Learn HTTP/REST calls between services
- [ ] Learn Redis queue basics
- [ ] Study job/worker pattern

### Phase 3: Understand Workflows (Week 2-3)
- [ ] Trace complete booking flow
- [ ] Implement all 4 job handlers
- [ ] Test end-to-end workflow

### Phase 4: Understand Resilience (Week 3)
- [ ] Add error handling
- [ ] Add retry logic
- [ ] Study failure scenarios

### Phase 5: Understand Operations (Week 4)
- [ ] Learn Docker Compose
- [ ] Understand how services discover each other
- [ ] Learn monitoring/logging concepts

---

## 🔧 Minimum Viable Setup to Learn

**To understand microservices, you MUST complete:**

1. ✅ **All 4 Job Handlers** (2-3 days)
   - This shows async communication pattern
   - This shows inter-service workflow
   - Most important for learning

2. ✅ **Error Handling** (1 day)
   - How to handle service failures
   - Retry logic
   - Fallback behavior

3. ✅ **Database Per Service** (Already done)
   - Already separated, good foundation

4. ✅ **Service Discovery** (Already done)
   - Docker Compose handles it

5. ⏭️ **Payment Gateway** (Optional)
   - Not essential to understand architecture
   - Leave as placeholder for now

6. ⏭️ **Kubernetes/Advanced Deployment** (Optional)
   - Docker Compose sufficient for learning
   - Add later when deploying

---

## 📚 References to Study

### Core Concepts
- [Martin Fowler - Microservices](https://martinfowler.com/microservices.html)
- [Chris Richardson - Microservices Patterns](https://microservices.io/patterns/)
- [Sam Newman - Building Microservices](http://samnewman.io/books/building_microservices/)

### Your Project Patterns
- API Gateway Pattern (in your API Gateway service)
- Service Registry / Discovery (Docker networking)
- Database per Service (each service's migrations)
- Async Message Queue (Redis + Laravel Queue)
- Event-Driven Architecture (job dispatching)

---

## ✅ Success Criteria: "You Understand Microservices When You Can..."

- [ ] Explain why each service is separate
- [ ] Trace the complete booking flow
- [ ] Identify where services communicate
- [ ] Understand what happens if a service fails
- [ ] Explain why async jobs matter
- [ ] Describe database isolation benefits
- [ ] Scale individual services independently
- [ ] Add a new service to the architecture
- [ ] Handle errors between services

---

## 📝 Next Steps

1. **Read this guide** - Understand the patterns
2. **Study the code** - See patterns in action
3. **Implement job handlers** - See patterns work together
4. **Add error handling** - See resilience patterns
5. **Test end-to-end** - See complete workflow
6. **Deploy & scale** - See independent deployment

---

**This is your learning roadmap.**  
Focus on understanding patterns, not perfecting implementation.  
The incomplete parts teach valuable lessons about what could go wrong.

**Document Version:** 1.0  
**Purpose:** Learning Resource  
**Created:** May 22, 2026
