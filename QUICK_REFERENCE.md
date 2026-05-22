# Quick Reference - Microservices Learning Project

**Last Updated:** May 22, 2026  
**Status:** Learning Project (Ready to Implement)  
**Goal:** Understand microservices architecture in 5-9 days

---

## 📍 Service Locations

```
event-ticketing/
├── api-gateway/           (8000) - Request routing & auth
├── user-service/          (8001) - User management
├── event-service/         (8002) - Events & seats
├── booking-service/       (8003) - Order orchestration
├── payment-service/       (8004) - Payment processing
├── ticket-service/        (8005) - Ticket generation
├── notification-service/  (8006) - Notifications
├── docker/                      - MySQL configs
└── docker-compose.yml           - Orchestration
```

---

## 🚀 Quick Start

```bash
# Start all services
cd event-ticketing
docker-compose up -d

# Setup services (run for each service)
docker-compose exec user-service composer install
docker-compose exec user-service php artisan migrate
docker-compose exec user-service php artisan key:generate

# Check logs
docker-compose logs -f [service-name]
```

---

## � Where to Start

**NEW TO MICROSERVICES?**
1. Read: [MICROSERVICES_ARCHITECTURE_GUIDE.md](./MICROSERVICES_ARCHITECTURE_GUIDE.md)
2. Then: [IMPLEMENTATION_PLAN_LEARNING.md](./IMPLEMENTATION_PLAN_LEARNING.md)
3. Build: Follow the 4-step job handler implementation

**READY TO CODE?**
→ [IMPLEMENTATION_PLAN_LEARNING.md](./IMPLEMENTATION_PLAN_LEARNING.md) has full code examples

**NEED TO REFERENCE?**
→ [PROJECT_STATUS.md](./PROJECT_STATUS.md) for service details

---

## 🎯 What You Need to Implement

### Essential (For Learning)
1. **BookingConfirmedJob** - Learn async communication (4-6 hours)
2. **PaymentProcessedJob** - Learn conditional logic (4-6 hours)
3. **GenerateTicketJob** - Learn data generation (3-4 hours)
4. **SendNotificationJob** - Learn event chaining (2-3 hours)
5. **Error Handling** - Learn resilience (4-6 hours)

**Total: 5-9 days to understand everything**

### Optional (After Learning)
- Input validation (not architecture)
- Unit tests (not architecture)
- Real payment gateway (not essential)

---

## 🔗 The Pattern to Understand

```
User books event
    ↓
Booking Service creates record (SYNC - immediate)
    ↓
Dispatch BookingConfirmedJob (ASYNC - later)
    ↓ (queued in Redis)
BookingConfirmedJob runs → calls Payment
    ↓
Dispatch PaymentProcessedJob
    ↓
PaymentProcessedJob runs → calls Ticket
    ↓
Dispatch GenerateTicketJob
    ↓
GenerateTicketJob runs → creates ticket
    ↓
Dispatch SendNotificationJob
    ↓
SendNotificationJob runs → records notification
    ↓
✅ Complete workflow finished!

User got response in 100ms (step 1)
Rest happened in background (steps 2-8)
```

---

## 🛠️ Common Tasks

### Add New Endpoint to User Service
1. Create migration: `docker-compose exec user-service php artisan make:migration`
2. Create model: `docker-compose exec user-service php artisan make:model`
3. Create controller: `docker-compose exec user-service php artisan make:controller`
4. Add route in `routes/api.php`
5. Test with curl or Postman

### Run Database Migrations
```bash
docker-compose exec [service-name] php artisan migrate
docker-compose exec [service-name] php artisan migrate:rollback
```

### Debug Service Logs
```bash
docker-compose logs [service-name]
docker-compose logs -f --tail=50 [service-name]
```

### Restart Service
```bash
docker-compose restart [service-name]
```

---

## 🧪 Testing

```bash
# Run all tests in service
docker-compose exec user-service php artisan test

# Run specific test
docker-compose exec user-service php artisan test tests/Feature/AuthTest.php

# Run with coverage
docker-compose exec user-service php artisan test --coverage
```

---

## 📝 Key Files to Know

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Service orchestration |
| `app/Http/Controllers/*` | Endpoint handlers |
| `app/Models/*` | Database models |
| `app/Jobs/*` | Async job handlers |
| `app/Services/*` | Business logic |
| `routes/api.php` | API endpoints |
| `database/migrations/*` | Schema definitions |
| `config/` | Configuration |

---

## 🔗 API Examples

### Register User
```bash
curl -X POST http://localhost:8001/api/register \
  -H "Content-Type: application/json" \
  -d '{
    "name": "John Doe",
    "email": "john@example.com",
    "password": "password123"
  }'
```

### Login
```bash
curl -X POST http://localhost:8001/api/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "john@example.com",
    "password": "password123"
  }'
# Response includes: {"token": "eyJ..."}
```

### Create Event
```bash
curl -X POST http://localhost:8002/api/events \
  -H "Authorization: Bearer eyJ..." \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Summer Concert",
    "description": "Amazing live concert",
    "date": "2024-07-20",
    "location": "Central Park",
    "price": 99.99
  }'
```

---

## ✅ Implementation Checklist

### Phase 1: Job Handlers (Most Important!)
- [ ] Implement BookingConfirmedJob
- [ ] Implement PaymentProcessedJob
- [ ] Implement GenerateTicketJob
- [ ] Implement SendNotificationJob
- [ ] Test each job in isolation

### Phase 2: Error Handling
- [ ] Add try-catch to all jobs
- [ ] Add logging for debugging
- [ ] Test failure scenarios
- [ ] Verify retry logic works

### Phase 3: End-to-End Workflow
- [ ] Register user
- [ ] Create event
- [ ] Book event
- [ ] Watch all jobs execute
- [ ] Verify workflow completes

### Phase 4: Documentation
- [ ] Add architecture diagrams
- [ ] Document what you learned
- [ ] Write workflow examples
- [ ] Create troubleshooting notes

---

## 🔍 Debugging Tips

### Service won't connect to MySQL
```bash
# Check MySQL logs
docker-compose logs mysql

# Verify connection string in .env
# DB_HOST=mysql (not localhost)
```

### Redis connection error
```bash
# Test Redis connection
docker-compose exec redis redis-cli ping
# Should return PONG
```

### Migrations won't run
```bash
# Check migration status
docker-compose exec [service] php artisan migrate:status

# Run single migration
docker-compose exec [service] php artisan migrate --path=database/migrations/xxxx.php
```

### Job won't execute
```bash
# Check Redis
docker-compose exec redis redis-cli
> KEYS * (to see queued jobs)

# Start queue worker in service
docker-compose exec [service] php artisan queue:work redis
```

---

## 📚 Documentation Structure

```
ROOT: d:\Projects\microservices\
├── PROJECT_STATUS.md        ← Detailed status for each service
├── IMPLEMENTATION_PLAN.md   ← Phase-by-phase implementation tasks
└── event-ticketing/
    └── README.md            ← Main project README (updated)
```

---

## � Your Learning Journey

1. **TODAY:** Read architecture guide (2-3 hours)
2. **THIS WEEK:** Implement 4 job handlers (2-3 days)
3. **THIS WEEK:** Add error handling (1 day)
4. **NEXT WEEK:** Test complete workflow (1 day)
5. **DONE:** Understand microservices! 🎉

---

## 💡 Key Concepts

### Async Communication
```
Sync (Blocking):     Async (Non-blocking):
Request             Request
  ↓                   ↓
Wait 10s            Return immediately ✅
  ↓                   ↓
Response            Background processes
                    Return when ready
```

### Service Independence
```
If one service fails:  If one service fails:
Whole system down ❌   Others still work ✅
```

### Job Handlers (Core Pattern)
```
dispatch(new JobName($data))  ← Queue job
                ↓
Queue stores job in Redis
                ↓
Worker picks up later
                ↓
handle() method executes
                ↓
$tries automatic retries
                ↓
failed() handles errors
```

---

## 💡 Architecture Notes

```
Booking Flow (Current):
1. User books seats → Booking created ✅
2. Booking → Payment processing → BROKEN ❌
3. Payment → Ticket generation → BROKEN ❌
4. Ticket → Send notification → BROKEN ❌

Root Cause: Job handlers not implemented
```

---

## 📞 Documentation Links

- **Status Report:** [PROJECT_STATUS.md](../PROJECT_STATUS.md)
- **Implementation Plan:** [IMPLEMENTATION_PLAN.md](../IMPLEMENTATION_PLAN.md)
- **Main README:** [event-ticketing/README.md](./README.md)

---

**Version:** 1.0  
**Last Updated:** May 22, 2026  
**Owner:** Development Team
