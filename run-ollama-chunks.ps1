# ============================================================
#  run-ollama-chunks.ps1
#  Sends focused prompts to ollama one at a time,
#  saves each response as a .txt file in .\ollama-output\
#  Run from PowerShell: .\run-ollama-chunks.ps1
# ============================================================

$model   = "qwen2.5-coder:7b"
$outDir  = ".\ollama-output"
$null    = New-Item -ItemType Directory -Force -Path $outDir

function Invoke-Ollama {
    param([string]$chunkName, [string]$prompt)
    $outFile = "$outDir\$chunkName.txt"
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  Generating: $chunkName" -ForegroundColor Cyan
    Write-Host "  Output  -> $outFile" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    $prompt | ollama run $model | Tee-Object -FilePath $outFile
    Write-Host ""
    Write-Host "  DONE: $chunkName saved." -ForegroundColor Green
    Start-Sleep -Seconds 3
}

# ─────────────────────────────────────────────
#  CHUNK 1 — docker-compose.yml
# ─────────────────────────────────────────────
Invoke-Ollama "01-docker-compose" @"
You are a senior PHP backend architect. Output ONLY raw file contents with no explanation and no markdown prose outside code blocks.

Generate a complete docker-compose.yml for an Event Ticketing Platform with these services:
- api-gateway (port 8000, Laravel app, PHP 8.2, runs: php artisan serve --host=0.0.0.0 --port=8080)
- user-service (port 8001)
- event-service (port 8002)
- booking-service (port 8003)
- payment-service (port 8004)
- notification-service (port 8005, runs: php artisan queue:work --queue=payments --tries=3)
- ticket-service (port 8006, runs: php artisan queue:work --queue=bookings --tries=3)
- mysql (image: mysql:8.0, creates 7 databases: user_db, event_db, booking_db, payment_db, notification_db, ticket_db, gateway_db via MYSQL_ROOT_PASSWORD=root and an init SQL)
- redis (image: redis:7-alpine)

Rules:
- Each Laravel service uses build context pointing to its folder (e.g. ./api-gateway)
- All services depend_on mysql and redis with condition: service_healthy
- MySQL healthcheck: mysqladmin ping -h localhost -u root -proot
- Redis healthcheck: redis-cli ping
- All services share an app-network bridge network
- Use explicit host:container ports for all services (8000:8080 ... 8006:8080)
- notification-service command must be: php artisan queue:work --queue=payments --tries=3
- ticket-service command must be: php artisan queue:work --queue=bookings --tries=3
- mysql must mount init SQL from ./docker/mysql/init.sql to /docker-entrypoint-initdb.d/init.sql
- Each service has env vars: DB_HOST=mysql, DB_PORT=3306, DB_USERNAME=root, DB_PASSWORD=root, REDIS_HOST=redis, REDIS_PORT=6379, QUEUE_CONNECTION=redis, JWT_SECRET=superSecret123
- Each service has its own DB_DATABASE matching its database name

Output only raw docker-compose.yml content with no markdown fences.
"@

# ─────────────────────────────────────────────
#  CHUNK 2 — Shared Dockerfile
# ─────────────────────────────────────────────
Invoke-Ollama "02-dockerfile" @"
You are a senior PHP backend architect. Output ONLY raw file contents with no explanation.

Generate a single Dockerfile (PHP 8.3 + Laravel) that will be used by all services.
This same Dockerfile goes inside each service folder.

Requirements:
- Base image: php:8.3-fpm-alpine
- Install: pdo_mysql, redis PHP extension (via pecl), zip, unzip, git, curl
- Install composer from composer:latest
- Set WORKDIR /var/www
- Copy composer.json and composer.lock first, run composer install --no-dev --optimize-autoloader
- Copy remaining app files
- RUN php artisan config:cache and php artisan route:cache (these will fail at build time without .env so wrap in || true)
- Expose port 8080
- CMD ["php", "artisan", "serve", "--host=0.0.0.0", "--port=8080"]

Output only raw Dockerfile content with no markdown fences.
"@

# ─────────────────────────────────────────────
#  CHUNK 3 — user-service
# ─────────────────────────────────────────────
Invoke-Ollama "03-user-service" @"
You are a senior PHP backend architect. Output ONLY raw file contents. No explanations. No truncation.

Generate ALL files for user-service in a Laravel 11 microservice.
Responsibility: User registration, login, JWT issuance.
Database: user_db. Table: users (id, name, email, password, timestamps).
JWT: manually generate using base64 encoding of header.payload.signature using JWT_SECRET env var. No external JWT package.

Output these files in order, each preceded by a comment line: // FILE: path/to/file

Files to generate:
1. .env
2. routes/api.php
3. database/migrations/2024_01_01_000001_create_users_table.php
4. app/Models/User.php
5. app/Services/JwtService.php  (encode + decode methods using JWT_SECRET)
6. app/Http/Controllers/AuthController.php  (register + login methods, returns JWT on login)

JSON response format for ALL responses: {"success": true|false, "data": {}|null, "message": "string"}

Rules:
- No placeholder comments, no TODOs
- Complete files only
- Passwords hashed with bcrypt
- Login returns: {"success":true,"data":{"token":"...","user":{...}},"message":"Login successful"}
"@

# ─────────────────────────────────────────────
#  CHUNK 4 — event-service
# ─────────────────────────────────────────────
Invoke-Ollama "04-event-service" @"
You are a senior PHP backend architect. Output ONLY raw file contents. No explanations. No truncation.

Generate ALL files for event-service in a Laravel 11 microservice.
Responsibility: CRUD for events, seat management via internal endpoints.
Database: event_db.
Table: events (id, name, venue, date, total_seats, available_seats, price, status [active|cancelled], timestamps).

Output each file preceded by: // FILE: path/to/file

Files to generate:
1. .env
2. routes/api.php  (public: GET /api/events, GET /api/events/{id} — internal: GET/POST /internal/events/{id}/availability, /internal/events/{id}/decrement-seats, /internal/events/{id}/restore-seats)
3. database/migrations/2024_01_01_000001_create_events_table.php
4. app/Models/Event.php
5. app/Http/Controllers/EventController.php  (index, show, store)
6. app/Http/Controllers/InternalEventController.php  (availability, decrementSeats, restoreSeats)

JSON response format: {"success": true|false, "data": {}|null, "message": "string"}

Rules:
- /internal/* routes must NOT have auth middleware
- decrementSeats must check available_seats >= requested seats before decrementing, return success:false if not enough
- No TODOs, complete files only
"@

# ─────────────────────────────────────────────
#  CHUNK 5 — booking-service
# ─────────────────────────────────────────────
Invoke-Ollama "05-booking-service" @"
You are a senior PHP backend architect. Output ONLY raw file contents. No explanations. No truncation.

Generate ALL files for booking-service in a Laravel 11 microservice.
Responsibility: Orchestrates a booking. Calls event-service and payment-service synchronously. Publishes to Redis queue asynchronously.
Database: booking_db.
Table: bookings (id, user_id, event_id, seats_booked, status [pending|confirmed|failed], total_amount, timestamps).

Output each file preceded by: // FILE: path/to/file

Files to generate:
1. .env
2. routes/api.php  (POST /api/bookings, GET /api/bookings/{id})
3. database/migrations/2024_01_01_000001_create_bookings_table.php
4. app/Models/Booking.php
5. app/Services/EventServiceClient.php
   Methods:
   - checkAvailability(int $eventId): int  (GET http://event-service:8080/internal/events/{id}/availability)
   - decrementSeats(int $eventId, int $seats): bool  (POST)
   - restoreSeats(int $eventId, int $seats): bool  (POST)
   Every Http::facade call must use ->timeout(5) and be wrapped in try/catch for ConnectionException and non-2xx responses.
6. app/Services/PaymentServiceClient.php
   Methods:
   - processPayment(array $data): array  (POST http://payment-service:8080/internal/payments/process)
   Same timeout and try/catch rules.
7. app/Jobs/BookingConfirmedJob.php
   Implements ShouldQueue, queue name: bookings
   Payload: booking_id, user_id, event_id, seats_booked, total_amount
8. app/Http/Controllers/BookingController.php
   store() method full flow:
   a. checkAvailability — fail if not enough seats
   b. decrementSeats — fail with restore if error
   c. Create booking record with status=pending
   d. processPayment — if fails: restoreSeats + update booking status=failed + return error
   e. Update booking status=confirmed
   f. Dispatch BookingConfirmedJob
   g. Return booking data

JSON response format: {"success": true|false, "data": {}|null, "message": "string"}
No TODOs. Complete files only.
"@

# ─────────────────────────────────────────────
#  CHUNK 6 — payment-service
# ─────────────────────────────────────────────
Invoke-Ollama "06-payment-service" @"
You are a senior PHP backend architect. Output ONLY raw file contents. No explanations. No truncation.

Generate ALL files for payment-service in a Laravel 11 microservice.
Responsibility: Receives internal payment requests, simulates payment (always success in Phase 1), publishes async event.
Database: payment_db.
Table: payments (id, booking_id, user_id, event_id, amount, status [success|failed], transaction_ref, timestamps).

Output each file preceded by: // FILE: path/to/file

Files to generate:
1. .env
2. routes/api.php  (only: POST /internal/payments/process — no auth middleware)
3. database/migrations/2024_01_01_000001_create_payments_table.php
4. app/Models/Payment.php
5. app/Jobs/PaymentProcessedJob.php
   Implements ShouldQueue, queue name: payments
   Payload: booking_id, user_id, event_id, event_name, user_email, amount, transaction_ref
   Note: event_name and user_email are passed in from the caller for now (Phase 1 simplification)
6. app/Http/Controllers/InternalPaymentController.php
   process() method:
   - Generates transaction_ref as uniqid('TXN_', true)
   - Creates payment record with status=success
   - Dispatches PaymentProcessedJob with full payload
   - Returns: {"success":true,"data":{"transaction_ref":"..."},"message":"Payment processed"}

No TODOs. Complete files only. /internal/* routes have no auth middleware.
"@

# ─────────────────────────────────────────────
#  CHUNK 7 — notification-service + ticket-service
# ─────────────────────────────────────────────
Invoke-Ollama "07-notification-and-ticket-service" @"
You are a senior PHP backend architect. Output ONLY raw file contents. No explanations. No truncation.

Generate ALL files for TWO services:

=== SERVICE 1: notification-service ===
Responsibility: Queue worker only. Consumes PaymentProcessedJob from payments queue.
No database needed. No HTTP routes needed.

Output files preceded by: // FILE: notification-service/path/to/file

Files:
1. notification-service/.env  (QUEUE_CONNECTION=redis, REDIS_HOST=redis, no DB vars needed)
2. notification-service/routes/api.php  (empty, just the return Router::apiResource stub with no routes)
3. notification-service/app/Jobs/PaymentProcessedJob.php
   Implements ShouldQueue, queue name: payments
   handle() method must:
   - Log::info() a formatted mock email with all these fields clearly labeled:
     TO: {user_email}
     EVENT: {event_name}
     BOOKING REF: {booking_id}
     AMOUNT PAID: {amount}
     TRANSACTION: {transaction_ref}
   This is a CONSUMER — it receives the job dispatched by payment-service.

=== SERVICE 2: ticket-service ===
Responsibility: Queue worker + HTTP endpoint. Consumes BookingConfirmedJob from bookings queue. Generates tickets.
Database: ticket_db.
Table: tickets (id, booking_id, user_id, event_id, ticket_code, qr_string, status [active], timestamps).

Output files preceded by: // FILE: ticket-service/path/to/file

Files:
4. ticket-service/.env
5. ticket-service/routes/api.php  (GET /api/tickets/{booking_id} — no auth on this route for simplicity)
6. ticket-service/database/migrations/2024_01_01_000001_create_tickets_table.php
7. ticket-service/app/Models/Ticket.php
8. ticket-service/app/Jobs/BookingConfirmedJob.php
   Implements ShouldQueue, queue name: bookings
   handle() method:
   - ticket_code = Str::uuid()
   - qr_string = base64_encode(json_encode(['booking_id'=>..., 'user_id'=>..., 'event_id'=>..., 'ticket_code'=>...]))
   - Create ticket record
   - Log::info("Ticket generated: {ticket_code} for booking {booking_id}")
9. ticket-service/app/Http/Controllers/TicketController.php
   show(int $bookingId): returns ticket by booking_id or 404

No TODOs. Complete files only.
"@

# ─────────────────────────────────────────────
#  CHUNK 8 — api-gateway
# ─────────────────────────────────────────────
Invoke-Ollama "08-api-gateway" @"
You are a senior PHP backend architect. Output ONLY raw file contents. No explanations. No truncation.

Generate ALL files for api-gateway in a Laravel 11 microservice.
Responsibility: Single entry point. Validates JWT. Proxies requests to downstream services using Http facade.
No database. No business logic.

Output each file preceded by: // FILE: path/to/file

Files to generate:
1. .env  (no DB vars, just APP_KEY, JWT_SECRET=superSecret123, service URLs as env vars)
2. routes/api.php
   Routes:
   POST /api/auth/register    → no JWT check → proxy to USER_SERVICE_URL/api/register
   POST /api/auth/login       → no JWT check → proxy to USER_SERVICE_URL/api/login
   GET  /api/events           → no JWT check → proxy to EVENT_SERVICE_URL/api/events
   GET  /api/events/{id}      → no JWT check → proxy to EVENT_SERVICE_URL/api/events/{id}
   POST /api/bookings         → JWT required → proxy to BOOKING_SERVICE_URL/api/bookings
   GET  /api/bookings/{id}    → JWT required → proxy to BOOKING_SERVICE_URL/api/bookings/{id}
   GET  /api/tickets/{id}     → JWT required → proxy to TICKET_SERVICE_URL/api/tickets/{id}
3. app/Http/Middleware/JwtMiddleware.php
   - Reads Authorization: Bearer {token} header
   - Validates JWT using JWT_SECRET env var (same manual base64 method, no packages)
   - On invalid/missing token: return 401 {"success":false,"data":null,"message":"Unauthorized"}
   - On valid: attach decoded payload to request and call next
4. app/Http/Controllers/GatewayController.php
   - One method: proxy(Request $request, string $targetUrl)
   - Forwards method, headers (excluding Host), body, query params to $targetUrl using Http facade
   - Returns downstream response as-is (status code + body)
   - Wraps in try/catch for ConnectionException: returns 503 {"success":false,"data":null,"message":"Service unavailable"}
   - Timeout: 10 seconds
5. bootstrap/app.php  (register JwtMiddleware as 'jwt' alias)

No TODOs. Complete files only.
"@

# ─────────────────────────────────────────────
#  CHUNK 9 — README
# ─────────────────────────────────────────────
Invoke-Ollama "09-readme" @"
You are a senior technical writer. Generate a complete README.md for the Event Ticketing Platform microservices project.

Include these sections:
1. Project Overview (2-3 sentences)
2. Architecture diagram (ASCII art showing: Client → API Gateway → Services → MySQL/Redis)
3. Services & Ports table (service name, port, responsibility, database)
4. Prerequisites (Docker Desktop, Git)
5. Setup & Run
   - git clone (placeholder URL)
   - cd event-ticketing
   - docker compose up --build
   - How to run migrations: docker compose exec {service} php artisan migrate
   - Show the migrate command for ALL 5 database services
6. Complete curl flow (copy-paste ready):
   Step 1: Register
   Step 2: Login (save the token)
   Step 3: Create an event (POST /api/events via gateway)
   Step 4: Book tickets (POST /api/bookings with JWT header)
   Step 5: Check booking status
   Step 6: Check ticket
7. Scaling section: explain how to scale booking-service horizontally:
   docker compose up --scale booking-service=3 -d
   Explain WHY this works (Redis queue, stateless service)
8. Troubleshooting (3-4 common issues with fix)

Output as a single markdown file.
"@

Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "  All chunks complete!" -ForegroundColor Green
Write-Host "  Files saved in: $outDir" -ForegroundColor Green
Write-Host "  Now run: .\build-project.ps1" -ForegroundColor Yellow
Write-Host "============================================" -ForegroundColor Green
