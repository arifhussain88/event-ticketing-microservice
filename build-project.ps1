# ============================================================
#  build-project.ps1
#  Place this file in D:\Projects\ alongside run-ollama-chunks.ps1
#  Usage: Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#         .\build-project.ps1
# ============================================================

$outputDir  = Join-Path $PSScriptRoot "ollama-output"
$projectDir = Join-Path $PSScriptRoot "event-ticketing"

Write-Host "Script root : $PSScriptRoot"  -ForegroundColor Gray
Write-Host "Output dir  : $outputDir"     -ForegroundColor Gray
Write-Host "Project dir : $projectDir"    -ForegroundColor Gray

function Write-ProjectFile {
    param([string]$relativePath, [string]$content)
    $fullPath = Join-Path $projectDir $relativePath
    $dir = Split-Path $fullPath -Parent
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    try {
        [System.IO.File]::WriteAllText($fullPath, $content, [System.Text.Encoding]::UTF8)
        Write-Host "  [CREATE] $relativePath" -ForegroundColor Green
    } catch {
        Write-Host "  [WARN] Could not write $relativePath : $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

function Initialize-LaravelService {
    param([string]$serviceName)

    $servicePath = Join-Path $projectDir $serviceName
    $artisanPath = Join-Path $servicePath "artisan"
    $composerJsonPath = Join-Path $servicePath "composer.json"

    if ((Test-Path $artisanPath) -and (Test-Path $composerJsonPath)) {
        Write-Host "  [SKIP] $serviceName Laravel skeleton already exists" -ForegroundColor DarkGray
        return
    }

    $composerCmd = Get-Command composer -ErrorAction SilentlyContinue
    if (-not $composerCmd) {
        Write-Host "  [WARN] Composer not found. $serviceName was not bootstrapped." -ForegroundColor Yellow
        Write-Host "         Install Composer, then run: composer create-project laravel/laravel . in $servicePath" -ForegroundColor Yellow
        return
    }

    Write-Host "  [INIT] Bootstrapping Laravel skeleton for $serviceName..." -ForegroundColor Cyan
    if (-not (Test-Path $servicePath)) {
        New-Item -ItemType Directory -Force -Path $servicePath | Out-Null
    }

    $isDirectoryEmpty = -not (Get-ChildItem -Path $servicePath -Force -ErrorAction SilentlyContinue)
    $targetPath = $servicePath
    $tempPath = $null

    if (-not $isDirectoryEmpty) {
        $tempPath = Join-Path $projectDir "$serviceName-bootstrap-temp"
        if (Test-Path $tempPath) {
            Remove-Item -Path $tempPath -Recurse -Force
        }
        $targetPath = $tempPath
    }

    Push-Location $projectDir
    try {
        & composer create-project laravel/laravel $targetPath --no-interaction | Out-Host
        if ($LASTEXITCODE -ne 0) {
            Write-Host "  [WARN] Composer bootstrap failed for $serviceName" -ForegroundColor Yellow
            return
        }

        if ($tempPath -and (Test-Path $tempPath)) {
            Copy-Item -Path (Join-Path $tempPath '*') -Destination $servicePath -Recurse -Force
            Remove-Item -Path $tempPath -Recurse -Force
        }
    } finally {
        Pop-Location
    }
}

function Parse-ChunkFile {
    param([string]$chunkFile)

    if (-not (Test-Path $chunkFile)) {
        Write-Host "  [SKIP] Not found: $chunkFile" -ForegroundColor Yellow
        return @{}
    }

    $lines      = [System.IO.File]::ReadAllLines($chunkFile, [System.Text.Encoding]::UTF8)
    $files      = @{}
    $currentKey = $null
    $inBlock    = $false
    $sawFence   = $false
    $buffer     = [System.Collections.Generic.List[string]]::new()

    foreach ($line in $lines) {

        if ($line -match '^\s*(//|#)\s*FILE:\s*(.+)$') {
            if ($null -ne $currentKey -and $buffer.Count -gt 0) {
                $files[$currentKey] = ($buffer -join "`n").Trim()
            }
            $currentKey = $Matches[2] -replace '[\u001b\p{C}]', ''
            $currentKey = $currentKey -replace '\[[0-9;]*[A-Za-z]', ''
            $currentKey = $currentKey.Trim()
            $currentKey = $currentKey -replace '[<>:"|?*]', ''
            if ($currentKey -match '^.+/database/migrations/.+$' -and $currentKey -notmatch '\.php$') {
                $currentKey = "$currentKey.php"
            }
            $inBlock    = $false
            $sawFence   = $false
            $buffer     = [System.Collections.Generic.List[string]]::new()
            continue
        }

        if ($line -match '^\s*```') {
            $sawFence = $true
            $inBlock = -not $inBlock
            continue
        }

        if ($null -ne $currentKey) {
            if (-not $sawFence -or $inBlock) {
                $buffer.Add($line)
            }
        }
    }

    if ($null -ne $currentKey -and $buffer.Count -gt 0) {
        $files[$currentKey] = ($buffer -join "`n").Trim()
    }

    return $files
}

function Parse-SingleFile {
    param([string]$chunkFile)
    if (-not (Test-Path $chunkFile)) {
        return $null
    }
    $raw = [System.IO.File]::ReadAllText($chunkFile, [System.Text.Encoding]::UTF8)
    if ($raw -match '(?s)```[a-zA-Z]*\r?\n(.*?)\r?\n```') {
        return $Matches[1].Trim()
    }
    return $raw.Trim()
}

function Normalize-DockerComposeContent {
    param([string]$content)

    if (-not $content) { return $content }

    # Compose v2 no longer needs version key.
    $content = $content -replace '(?m)^version:\s*[''"][^''"]+[''"]\s*\r?\n', ''
    $content = $content -replace '\./mysql/init\.sql', './docker/mysql/init.sql'
    $content = $content -replace '(?m)^(\s*-\s*")800([1-6])("\s*)$', '${1}800${2}:8080${3}'

    if ($content -notmatch '(?m)^\s+notification-service:\s*$[\s\S]*^\s+command:\s+php artisan queue:work --queue=payments --tries=3\s*$') {
        $content = $content -replace '(?s)(\s+notification-service:\s*\r?\n\s+build:\s*\r?\n\s+context:\s*\./notification-service\s*\r?\n)(\s+ports:)', "`$1    command: php artisan queue:work --queue=payments --tries=3`r`n`$2"
    }
    if ($content -notmatch '(?m)^\s+ticket-service:\s*$[\s\S]*^\s+command:\s+php artisan queue:work --queue=bookings --tries=3\s*$') {
        $content = $content -replace '(?s)(\s+ticket-service:\s*\r?\n\s+build:\s*\r?\n\s+context:\s*\./ticket-service\s*\r?\n)(\s+ports:)', "`$1    command: php artisan queue:work --queue=bookings --tries=3`r`n`$2"
    }

    return $content
}

function Normalize-DockerfileContent {
    param([string]$content)

    if (-not $content) { return $content }

    $content = $content -replace '(?m)^FROM php:8\.2-fpm-alpine\r?$', 'FROM php:8.3-fpm-alpine'

    $content = [regex]::Replace(
        $content,
        '(?ms)RUN\s+apk\s+add\s+--no-cache\s+pdo_mysql\s+redis\s+zip\s+unzip\s+git\s+curl\s+&&\s*\\?\s*\r?\n\s*docker-php-ext-install\s+pdo_mysql\s+redis\s+&&\s*\\?\s*\r?\n\s*pecl\s+install\s+redis\s+&&\s*docker-php-ext-enable\s+redis',
        "RUN apk add --no-cache `$PHPIZE_DEPS linux-headers libzip-dev zip unzip git curl && \`n    docker-php-ext-install pdo_mysql && \`n    pecl install redis && docker-php-ext-enable redis"
    )
    $content = $content -replace '(?m)^RUN composer install --no-dev --optimize-autoloader\r?$', 'RUN composer install --no-dev --optimize-autoloader --no-scripts'

    return $content
}

function Normalize-EnvContent {
    param([string]$relPath, [string]$content)

    if (-not $content) { return $content }

    # Keep Docker network resolution consistent for all services.
    $content = $content -replace '(?m)^DB_HOST=.*$', 'DB_HOST=mysql'
    $content = $content -replace '(?m)^DB_PASSWORD=.*$', 'DB_PASSWORD=root'
    if ($content -notmatch '(?m)^DB_HOST=') {
        $content = $content.TrimEnd() + "`nDB_HOST=mysql"
    }
    if ($content -notmatch '(?m)^DB_PASSWORD=') {
        $content = $content.TrimEnd() + "`nDB_PASSWORD=root"
    }
    if ($content -notmatch '(?m)^DB_CONNECTION=') {
        $content = "DB_CONNECTION=mysql`n" + $content.TrimStart()
    }
    if ($content -notmatch '(?m)^DB_PORT=') {
        $content = $content.TrimEnd() + "`nDB_PORT=3306"
    }
    if ($content -notmatch '(?m)^DB_USERNAME=') {
        $content = $content.TrimEnd() + "`nDB_USERNAME=root"
    }

    $dbMap = @{
        'user-service/.env'         = 'user_db'
        'event-service/.env'        = 'event_db'
        'booking-service/.env'      = 'booking_db'
        'payment-service/.env'      = 'payment_db'
        'ticket-service/.env'       = 'ticket_db'
        'notification-service/.env' = 'notification_db'
        'api-gateway/.env'          = 'gateway_db'
    }
    if ($dbMap.ContainsKey($relPath)) {
        $dbName = $dbMap[$relPath]
        if ($content -match '(?m)^DB_DATABASE=') {
            $content = $content -replace '(?m)^DB_DATABASE=.*$', "DB_DATABASE=$dbName"
        } else {
            $content = $content.TrimEnd() + "`nDB_DATABASE=$dbName"
        }
    }

    if ($relPath -eq 'api-gateway/.env') {
        $content = $content -replace '(?m)^USER_SERVICE_URL=.*$', 'USER_SERVICE_URL=http://user-service:8080'
        $content = $content -replace '(?m)^EVENT_SERVICE_URL=.*$', 'EVENT_SERVICE_URL=http://event-service:8080'
        $content = $content -replace '(?m)^BOOKING_SERVICE_URL=.*$', 'BOOKING_SERVICE_URL=http://booking-service:8080'
        $content = $content -replace '(?m)^TICKET_SERVICE_URL=.*$', 'TICKET_SERVICE_URL=http://ticket-service:8080'
    }

    if ($relPath -in @('notification-service/.env', 'ticket-service/.env')) {
        if ($content -notmatch '(?m)^CACHE_STORE=') {
            $content = $content.TrimEnd() + "`nCACHE_STORE=file"
        }
    }

    return $content
}

function Get-ApiGatewayBootstrapContent {
    return @'
<?php

use App\Http\Middleware\JwtMiddleware;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'jwt' => JwtMiddleware::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        //
    })->create();
'@
}

function Normalize-PhpFileContent {
    param([string]$relPath, [string]$content)

    if (-not $content) { return $content }
    if ($relPath -notlike '*.php') { return $content }

    $phpTagIndex = $content.IndexOf('<?php')
    if ($phpTagIndex -gt 0) {
        $content = $content.Substring($phpTagIndex)
    }
    if ($phpTagIndex -lt 0) {
        $content = "<?php`n`n" + $content.TrimStart()
    }

    return $content
}

# ─────────────────────────────────────────────
#  STEP 0 - Create base monorepo skeleton
# ─────────────────────────────────────────────
Write-Host ""
Write-Host "=== Step 0: Creating project skeleton ===" -ForegroundColor Cyan

$services = @(
    "api-gateway",
    "user-service",
    "event-service",
    "booking-service",
    "payment-service",
    "notification-service",
    "ticket-service"
)

foreach ($svc in $services) {
    Initialize-LaravelService -serviceName $svc

    $dirs = @(
        "$svc/app/Http/Controllers",
        "$svc/app/Http/Middleware",
        "$svc/app/Models",
        "$svc/app/Services",
        "$svc/app/Jobs",
        "$svc/database/migrations",
        "$svc/routes",
        "$svc/bootstrap"
    )
    foreach ($d in $dirs) {
        $fullDir = Join-Path $projectDir $d
        if (-not (Test-Path $fullDir)) {
            New-Item -ItemType Directory -Force -Path $fullDir | Out-Null
        }
    }
}

New-Item -ItemType Directory -Force -Path (Join-Path $projectDir "docker\mysql") | Out-Null
Write-Host "  Skeleton created at: $projectDir" -ForegroundColor Green

# ─────────────────────────────────────────────
#  STEP 1 - docker-compose.yml
# ─────────────────────────────────────────────
Write-Host ""
Write-Host "=== Step 1: docker-compose.yml ===" -ForegroundColor Cyan
$content = Parse-SingleFile (Join-Path $outputDir "01-docker-compose.txt")
if ($content) {
    $content = Normalize-DockerComposeContent -content $content
    Write-ProjectFile "docker-compose.yml" $content
} else {
    Write-Host "  [WARN] Could not parse 01-docker-compose.txt" -ForegroundColor Yellow
}

# ─────────────────────────────────────────────
#  STEP 2 - Dockerfile (copied to all services)
# ─────────────────────────────────────────────
Write-Host ""
Write-Host "=== Step 2: Dockerfile (all services) ===" -ForegroundColor Cyan
$content = Parse-SingleFile (Join-Path $outputDir "02-dockerfile.txt")
if ($content) {
    $content = Normalize-DockerfileContent -content $content
    foreach ($svc in $services) {
        Write-ProjectFile "$svc/Dockerfile" $content
    }
} else {
    Write-Host "  [WARN] Could not parse 02-dockerfile.txt" -ForegroundColor Yellow
}

# ─────────────────────────────────────────────
#  STEP 3-8 - Service files
# ─────────────────────────────────────────────
$serviceChunks = @(
    @{ chunk = "03-user-service.txt";                    prefix = "user-service" },
    @{ chunk = "04-event-service.txt";                   prefix = "event-service" },
    @{ chunk = "05-booking-service.txt";                 prefix = "booking-service" },
    @{ chunk = "06-payment-service.txt";                 prefix = "payment-service" },
    @{ chunk = "07-notification-and-ticket-service.txt"; prefix = "" },
    @{ chunk = "08-api-gateway.txt";                     prefix = "api-gateway" }
)

foreach ($item in $serviceChunks) {
    $chunkPath = Join-Path $outputDir $item.chunk
    Write-Host ""
    Write-Host "=== Parsing: $($item.chunk) ===" -ForegroundColor Cyan

    $files = Parse-ChunkFile $chunkPath

    if ($files.Count -eq 0) {
        Write-Host "  [WARN] No files parsed from $($item.chunk)" -ForegroundColor Yellow
        continue
    }

    foreach ($filePath in $files.Keys) {
        $fileContent = $files[$filePath]
        $relPath = $filePath.Trim()
        $relPath = $relPath -replace '^(\./|\.\\)+', ''
        $relPath = $relPath -replace '\\', '/'

        if ($item.prefix -and -not $relPath.StartsWith($item.prefix)) {
            $relPath = "$($item.prefix)/$relPath"
        }

        if ($relPath -like '*.env') {
            $fileContent = Normalize-EnvContent -relPath $relPath -content $fileContent
        }

        if ($relPath -eq 'api-gateway/bootstrap/app.php') {
            $fileContent = Get-ApiGatewayBootstrapContent
        }

        $fileContent = Normalize-PhpFileContent -relPath $relPath -content $fileContent

        Write-ProjectFile $relPath $fileContent
    }
}

# ─────────────────────────────────────────────
#  STEP 9 - README.md
# ─────────────────────────────────────────────
Write-Host ""
Write-Host "=== Step 9: README.md ===" -ForegroundColor Cyan
$content = Parse-SingleFile (Join-Path $outputDir "09-readme.txt")
if ($content) {
    Write-ProjectFile "README.md" $content
} else {
    Write-Host "  [WARN] Could not parse 09-readme.txt" -ForegroundColor Yellow
}

# ─────────────────────────────────────────────
#  STEP 10 - MySQL init script
# ─────────────────────────────────────────────
Write-Host ""
Write-Host "=== Step 10: MySQL init script ===" -ForegroundColor Cyan

$initSql = "CREATE DATABASE IF NOT EXISTS user_db;`n" +
           "CREATE DATABASE IF NOT EXISTS event_db;`n" +
           "CREATE DATABASE IF NOT EXISTS booking_db;`n" +
           "CREATE DATABASE IF NOT EXISTS payment_db;`n" +
           "CREATE DATABASE IF NOT EXISTS notification_db;`n" +
           "CREATE DATABASE IF NOT EXISTS ticket_db;`n" +
           "CREATE DATABASE IF NOT EXISTS gateway_db;`n`n" +
           "GRANT ALL PRIVILEGES ON user_db.* TO 'root'@'%';`n" +
           "GRANT ALL PRIVILEGES ON event_db.* TO 'root'@'%';`n" +
           "GRANT ALL PRIVILEGES ON booking_db.* TO 'root'@'%';`n" +
           "GRANT ALL PRIVILEGES ON payment_db.* TO 'root'@'%';`n" +
           "GRANT ALL PRIVILEGES ON notification_db.* TO 'root'@'%';`n" +
           "GRANT ALL PRIVILEGES ON ticket_db.* TO 'root'@'%';`n" +
           "GRANT ALL PRIVILEGES ON gateway_db.* TO 'root'@'%';`n" +
           "FLUSH PRIVILEGES;"

Write-ProjectFile "docker/mysql/init.sql" $initSql

# ─────────────────────────────────────────────
#  STEP 11 - .gitignore
# ─────────────────────────────────────────────
$gitignore = "vendor/`nnode_modules/`n.env`n*.log`n.DS_Store`n" +
             "storage/logs/`nstorage/framework/cache/`n" +
             "storage/framework/sessions/`nstorage/framework/views/`n" +
             "bootstrap/cache/"

Write-ProjectFile ".gitignore" $gitignore

# ─────────────────────────────────────────────
#  SUMMARY
# ─────────────────────────────────────────────
Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "  Project built at:"                        -ForegroundColor Green
Write-Host "  $projectDir"                              -ForegroundColor White
Write-Host ""
Write-Host "  Next steps:"                              -ForegroundColor Yellow
Write-Host "  cd event-ticketing"                      -ForegroundColor White
Write-Host "  docker compose up --build"               -ForegroundColor White
Write-Host "============================================" -ForegroundColor Green
