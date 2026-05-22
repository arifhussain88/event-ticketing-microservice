# Event Ticketing Platform - Microservices Architecture Learning Project

A **learning project** to understand microservices architecture through a practical Laravel-based event ticketing system with 7 independent services, Docker orchestration, and async job workflows.

![Project Status](https://img.shields.io/badge/Status-Learning-blue) ![Completion](https://img.shields.io/badge/Completion-35%25-yellow) ![Purpose](https://img.shields.io/badge/Purpose-Education-brightgreen) ![Laravel](https://img.shields.io/badge/Laravel-10-red) ![PHP](https://img.shields.io/badge/PHP-8.1-blue)

---

## 🎯 Learning Objectives

By building this project, you'll understand:

- ✅ **Service Boundaries** - How to separate concerns into independent services
- ✅ **Async Communication** - How services communicate through message queues
- ✅ **Event-Driven Architecture** - How to chain workflows across services
- ✅ **Database Per Service** - Data isolation and independent scaling
- ✅ **Service Resilience** - How to handle failures and retries
- ✅ **Service Discovery** - How services find each other
- ✅ **Workflow Orchestration** - How to coordinate complex business flows

---

## 📌 Important: This is an Educational Project

**Purpose:** Learn microservices patterns, not production deployment

**What's Intentionally Incomplete:**
- ⏹️ Payment gateway integration (not essential for learning)
- ⏹️ Input validation (not architecture pattern)
- ⏹️ Comprehensive testing (not required to understand architecture)
- ⏹️ Kubernetes/production hardening (use Docker Compose for learning)

**What's Essential to Complete:**
- ✅ 4 Job handlers (async communication)
- ✅ Error handling (resilience)
- ✅ End-to-end workflow (validation)

---

## 📚 Key Learning Resources

### Start Here 👇
- **[MICROSERVICES_ARCHITECTURE_GUIDE.md](../MICROSERVICES_ARCHITECTURE_GUIDE.md)** ⭐ **READ FIRST**
  - Explains all microservices patterns
  - Shows real examples from this project
  - Includes complete booking flow walkthrough
  - Success criteria for understanding

### Then Build 👇
- **[IMPLEMENTATION_PLAN_LEARNING.md](../IMPLEMENTATION_PLAN_LEARNING.md)**
  - Step-by-step implementation guide
  - Code examples for each job handler
  - What to test and how
  - Expected timeline: 5-9 days

### Reference 👇
- **[PROJECT_STATUS.md](../PROJECT_STATUS.md)** - Current status of each service
- **[QUICK_REFERENCE.md](../QUICK_REFERENCE.md)** - Quick lookup guide

---

## 🎓 Learning Path

### Phase 1: Foundation (Day 1)
- Read architecture guide
- Study service responsibilities
- Understand async/sync patterns

### Phase 2: Build (Days 2-3)
- Implement 4 job handlers
- Test job execution
- See workflow in action

### Phase 3: Resilience (Day 4)
- Add error handling
- Test failure scenarios
- Understand retries

### Phase 4: Reflect (Day 5)
- Document learnings
- Test end-to-end workflow
- Plan next project

**Total Time:** 5-9 days for complete understanding

---

## ⚠️ What's NOT Production-Ready

This is intentionally a learning project. The following are deliberately left incomplete:

- ❌ **Payment Processing** - Left as placeholder, shows stub service pattern
- ❌ **Input Validation** - Not an architecture pattern
- ❌ **Unit Tests** - Not required for learning patterns
- ❌ **Security Hardening** - Add after learning complete
- ❌ **API Documentation** - Can generate after understanding
- ❌ **Kubernetes Deployment** - Docker Compose sufficient for learning

**These can all be added later without changing core architecture.**

---

## 📊 Project Status

| Metric | Status |
|--------|--------|
| **Completion** | 35% (essential + optional) |
| **Learning Focus** | Core patterns ✅ |
| **Job Handlers** | 0/4 (ready to implement) |
| **Error Handling** | Partial (ready to complete) |
| **End-to-End Flow** | Partial (ready to verify) |
| **Production Ready** | ❌ No (learning project)

---

## 🏗️ 7 Services Working Together

```
        ┌─────────────────────┐
        │   API Gateway       │
        │   (Port 8000)       │
        └──────────┬──────────┘
                   │
    ┌──────────────┼──────────────┐
    ↓              ↓              ↓
┌──────────┐  ┌──────────┐  ┌──────────┐
│  User    │  │  Event   │  │ Booking  │
│ Service  │  │ Service  │  │ Service  │
│ (8001)   │  │ (8002)   │  │ (8003)   │ ← Orchestrates workflow
└──────────┘  └──────────┘  └────┬─────┘
                                  │
                   ┌──────────────┼──────────────┐
                   ↓              ↓              ↓
             ┌──────────┐   ┌──────────┐  ┌──────────┐
             │ Payment  │   │ Ticket   │  │Notification│
             │ Service  │   │ Service  │  │ Service  │
             │ (8004)   │   │ (8005)   │  │ (8006)   │
             └──────────┘   └──────────┘  └──────────┘

Each service:
✅ Has its own database
✅ Communicates via HTTP or queues
✅ Can be deployed independently
✅ Can be scaled independently
```

### Service Responsibilities

| Service | Handles |
|---------|---------|
| **API Gateway** | Routes all requests, validates JWT |
| **User Service** | User registration, login, authentication |
| **Event Service** | Event catalog, seat inventory |
| **Booking Service** | Orchestrates booking workflow |
| **Payment Service** | Records payment attempts (placeholder) |
| **Ticket Service** | Generates and tracks tickets |
| **Notification Service** | Records user notifications |

---

## 🔄 The Booking Workflow You'll Implement

```
1. USER INITIATES
   POST /api/bookings
   {user_id, event_id, seats}
   
2. BOOKING SERVICE (Sync)
   - Create booking record
   - Reserve seats
   - Dispatch job
   - Return booking_id to user
   ✅ User gets response in 100ms

3. BOOKING CONFIRMED JOB (Async)
   - Call Payment Service
   - Get payment response
   - Dispatch next job

4. PAYMENT PROCESSED JOB (Async)
   - If success: Dispatch TicketJob
   - If fail: Release seats, notify user

5. GENERATE TICKET JOB (Async)
   - Create ticket record
   - Generate unique code
   - Dispatch notification job

6. SEND NOTIFICATION JOB (Async)
   - Record notification
   - Update booking complete
   ✅ User has complete booking with ticket

Total time for user: 100ms (immediate)
Total time for complete flow: 1-5 seconds (background)
```

---

## 💾 Database Per Service

Each service owns its data completely:

```
User Service          Event Service        Booking Service
├─ users table        ├─ events table       ├─ bookings table
└─ MySQL             ├─ seats table        ├─ booking_items
                      └─ MySQL            └─ MySQL

Payment Service      Ticket Service       Notification Service
├─ payments table    ├─ tickets table     ├─ notifications
└─ MySQL            └─ MySQL             └─ MySQL
```

**Benefits:**
- No shared database = no tight coupling
- Each service can choose own database type
- Services can scale independently
- Data isolation prevents accidents

**Tradeoff:**
- No SQL joins across services
- Must call service APIs to get other data
- Eventual consistency instead of immediate

---

## 🧠 Key Learning: Async Communication

The most important pattern to understand:

### Before (Monolith)
```
Request → Process all steps → Return response
Total time: 10+ seconds
User waits the whole time ❌
```

### After (Microservices with Async)
```
Request → Create job → Return response (100ms)
       ↓
   Background: Process all steps (1-5 seconds)
User doesn't wait ✅
```

**This is why microservices scale better!**

---

## 🧪 How to Learn (5-Day Plan)

### Day 1: Foundations
- Read MICROSERVICES_ARCHITECTURE_GUIDE.md
- Understand all the patterns
- Study the booking flow

### Days 2-3: Implementation
- Implement 4 job handlers
- Watch them execute
- See workflow in action

### Day 4: Resilience
- Add error handling
- Test failures
- Understand retries

### Day 5: Reflection
- Document what you learned
- Test full workflow end-to-end
- Plan your next microservices project

---

## 🧪 Testing the Workflow

### Manual Testing Steps

```bash
# Terminal 1: Start queue workers
for service in booking-service payment-service ticket-service notification-service; do
  docker-compose exec $service php artisan queue:work redis &
done

# Terminal 2: Create booking
USER_ID=1
EVENT_ID=1
curl -X POST http://localhost:8003/api/bookings \
  -H "Content-Type: application/json" \
  -d "{\"user_id\": $USER_ID, \"event_id\": $EVENT_ID, \"seats\": [1,2,3]}"

# Terminal 3: Watch workflow
docker-compose logs -f | grep -E "Booking|Payment|Ticket|Notification"

# Expected output:
# booking-service: Creating booking
# booking-service: Dispatching BookingConfirmedJob
# payment-service: Processing payment
# payment-service: Dispatching PaymentProcessedJob
# ticket-service: Generating ticket code
# ticket-service: Dispatching SendNotificationJob
# notification-service: Recording notification
# notification-service: Booking workflow complete!
```

---

## 📖 Service Details (Quick Reference)

---

---

## 🚀 How Microservices Work (In This Project)

### The Async Job Pattern (Core Concept)

```
User Books Event:
┌─────────────────────────────────────────────────┐
│ 1. API Request → Booking Service                │
│    Create booking in DB                         │
│    Dispatch BookingConfirmedJob                 │
│    ✅ Return to user immediately (100ms)         │
└─────────────────────────────────────────────────┘
                       ↓ (User has booking ID)
┌─────────────────────────────────────────────────┐
│ 2. Redis Queue → Payment Processing             │
│    BookingConfirmedJob runs later               │
│    Calls Payment Service                        │
│    Dispatch PaymentProcessedJob                 │
│    ✅ Processing happens in background          │
└─────────────────────────────────────────────────┘
                       ↓ (If successful)
┌─────────────────────────────────────────────────┐
│ 3. Redis Queue → Ticket Generation              │
│    PaymentProcessedJob runs                     │
│    Create ticket record                         │
│    Dispatch SendNotificationJob                 │
│    ✅ Ticket ready when user checks             │
└─────────────────────────────────────────────────┘
                       ↓ (Final step)
┌─────────────────────────────────────────────────┐
│ 4. Redis Queue → Notification                   │
│    SendNotificationJob runs                     │
│    Record user notification                     │
│    ✅ User notification complete                 │
└─────────────────────────────────────────────────┘

KEY INSIGHT: User doesn't wait for the entire flow!
They get immediate response with booking ID.
The rest processes asynchronously in the background.
```

### Why This Matters

```
❌ Synchronous (Blocking):
Book → Wait for payment (5s) → Wait for ticket (3s) → Wait for email (2s)
Total: 10 seconds to return to user

✅ Asynchronous (Our approach):
Book → Return immediately (100ms)
Background: Payment, ticket, email process at own pace
User: Happy! Got response instantly
```

---

## 🛠️ Quick Start to Learn

### 1. Understand the Architecture
```bash
# Read the learning guide
# This explains all the patterns you'll implement
cat ../MICROSERVICES_ARCHITECTURE_GUIDE.md
```

### 2. Start Services
```bash
cd event-ticketing
docker-compose up -d
```

### 3. Setup Services
```bash
# For each service
docker-compose exec [service-name] composer install
docker-compose exec [service-name] php artisan migrate
docker-compose exec [service-name] php artisan key:generate
```

### 4. Implement Job Handlers
```bash
# Follow IMPLEMENTATION_PLAN_LEARNING.md
# Start with BookingConfirmedJob
# Watch it process in queue
```

### 5. Verify Complete Workflow
```bash
# Start queue workers
docker-compose exec booking-service php artisan queue:work redis

# In another terminal, create booking
curl -X POST http://localhost:8003/api/bookings ...

# Watch all jobs execute in sequence
docker-compose logs -f
```

---

## 📚 Complete Documentation

| Document | Purpose | When to Read |
|----------|---------|-------------|
| [MICROSERVICES_ARCHITECTURE_GUIDE.md](../MICROSERVICES_ARCHITECTURE_GUIDE.md) | Learn patterns & concepts | **First** |
| [IMPLEMENTATION_PLAN_LEARNING.md](../IMPLEMENTATION_PLAN_LEARNING.md) | Build the project | **Second** |
| [PROJECT_STATUS.md](../PROJECT_STATUS.md) | Check current status | **During** |
| [QUICK_REFERENCE.md](../QUICK_REFERENCE.md) | Quick lookup | **Anytime** |

---

## 🎓 What You'll Learn

After completing this project, you'll understand:

### Core Concepts
- [ ] Service decomposition and boundaries
- [ ] Database per service pattern
- [ ] Async communication via queues
- [ ] Event-driven workflows
- [ ] Service discovery

### Practical Skills
- [ ] Implement async job handlers
- [ ] Handle service-to-service communication
- [ ] Implement error handling and retries
- [ ] Test microservices workflows
- [ ] Debug distributed systems

### Architectural Decisions
- [ ] When to use synchronous vs async
- [ ] How to scale individual services
- [ ] How to handle failures
- [ ] How to maintain consistency
- [ ] When to split services vs keep together

Each service shows a different aspect of the architecture. Study how they interact.

---

## 🤝 Contributing to Your Learning

As you implement features:
1. **Add comments** explaining why decisions are made
2. **Create diagrams** showing data flow
3. **Document failures** and how they're recovered
4. **Write examples** of patterns in action

---

## 💻 Useful Commands

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f [service-name]

# Start queue worker
docker-compose exec [service-name] php artisan queue:work redis

# Run artisan commands
docker-compose exec [service-name] php artisan [command]

# Stop services
docker-compose down

# Rebuild images
docker-compose up --build
```

---

## 🐛 Troubleshooting

### Queue jobs not processing
```bash
# Start queue worker (it doesn't auto-start)
docker-compose exec [service] php artisan queue:work redis --tries=3
```

### Services can't communicate
```bash
# Check service name in docker network
docker network inspect event-ticketing_app-network

# Services use container name: http://service-name:8080
```

### Database migration errors
```bash
# Check migration status
docker-compose exec [service] php artisan migrate:status

# Rollback and try again
docker-compose exec [service] php artisan migrate:rollback
```

---

## 📊 Success Metrics

You'll know you understand microservices when you can:

- [ ] Explain why we need 7 services instead of 1
- [ ] Trace the complete booking flow
- [ ] Identify where services communicate
- [ ] Understand what happens if Payment Service fails
- [ ] Explain why async jobs matter
- [ ] Describe database isolation benefits
- [ ] Scale individual services independently
- [ ] Add a new service to the architecture
- [ ] Implement error handling patterns

---

## 🎯 Next Steps After This Project

Once you complete this project, you'll be ready for:

1. **Production Deployment**
   - Add real payment gateway
   - Add input validation
   - Deploy to Kubernetes

2. **Advanced Patterns**
   - Saga pattern for distributed transactions
   - CQRS for read/write separation
   - Event sourcing for audit trail

3. **Your Own Project**
   - Apply these patterns to your own ideas
   - Build with confidence
   - Avoid common microservices pitfalls

---

## 📚 Learning Resources

### Within This Project
- Architecture guide with real examples
- Working code patterns
- Hands-on implementation
- Debugging exercises

### External Resources
- [Martin Fowler - Microservices](https://martinfowler.com/microservices.html)
- [Chris Richardson - Microservices Patterns](https://microservices.io/patterns/)
- [Docker Documentation](https://docs.docker.com/)
- [Laravel Documentation](https://laravel.com/docs/)

---

## 📝 Document Structure

```
d:\Projects\microservices\
├── MICROSERVICES_ARCHITECTURE_GUIDE.md    ⭐ Read first
├── IMPLEMENTATION_PLAN_LEARNING.md        ⭐ Then implement
├── PROJECT_STATUS.md                      Reference
├── QUICK_REFERENCE.md                     Quick lookup
└── event-ticketing/
    ├── README.md                          You are here
    ├── docker-compose.yml
    └── [7 service directories]
```

---

## 🎓 Learning Checklist

### Phase 1: Understanding
- [ ] Read architecture guide cover to cover
- [ ] Study each service responsibility
- [ ] Understand async/sync patterns
- [ ] Trace booking workflow manually

### Phase 2: Implementation  
- [ ] Implement BookingConfirmedJob
- [ ] Implement PaymentProcessedJob
- [ ] Implement GenerateTicketJob
- [ ] Implement SendNotificationJob
- [ ] Test each job in isolation

### Phase 3: Resilience
- [ ] Add error handling to all jobs
- [ ] Add retry logic
- [ ] Test failure scenarios
- [ ] Add logging throughout

### Phase 4: Validation
- [ ] Run full booking workflow end-to-end
- [ ] Verify all jobs execute in order
- [ ] Check all data was created correctly
- [ ] Document what you learned

### Phase 5: Reflection
- [ ] What did you learn?
- [ ] What surprised you?
- [ ] What would you do differently?
- [ ] How would you use this pattern?

---

## ❓ Common Questions

**Q: Why 7 services instead of 1?**  
A: To show how to separate concerns and scale independently. Each service is independently deployable.

**Q: Why Redis queue instead of direct calls?**  
A: To show async communication pattern. Allows services to work at different paces and survives service restarts.

**Q: Why is payment processing a placeholder?**  
A: Payment isn't about microservices architecture - it's about external integrations. Focus on architecture first.

**Q: How long does the booking workflow take?**  
A: ~100ms for user response + 1-5 seconds background processing = much faster than synchronous approach.

**Q: What if a job fails?**  
A: It retries automatically. After 3 attempts, it logs the error. This is resilience pattern.

**Q: Can services go down?**  
A: Yes, and the system handles it. Jobs queue up and retry. This is realistic production scenario.

---

## 📞 Questions?

- Check [MICROSERVICES_ARCHITECTURE_GUIDE.md](../MICROSERVICES_ARCHITECTURE_GUIDE.md) for pattern explanations
- Review [IMPLEMENTATION_PLAN_LEARNING.md](../IMPLEMENTATION_PLAN_LEARNING.md) for code examples
- Look at logs: `docker-compose logs -f`
- Study the code: patterns are in the implementation

---

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

---

**Last Updated:** May 22, 2026  
**Purpose:** Learn Microservices Architecture  
**Status:** Learning Project (Ready for implementation)