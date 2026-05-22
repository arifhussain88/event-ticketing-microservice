FROM php:8.3-fpm-alpine

# Install required PHP extensions and tools
RUN apk add --no-cache $PHPIZE_DEPS linux-headers libzip-dev zip unzip git curl && \
    docker-php-ext-install pdo_mysql && \
    pecl install redis && docker-php-ext-enable redis

# Set working directory
WORKDIR /var/www

# Install Composer
COPY --from=composer:latest /usr/bin/composer /usr/local/bin/composer

# Copy composer files and run install
COPY composer.json composer.lock ./
RUN composer install --no-dev --optimize-autoloader --no-scripts

# Copy remaining app files
COPY . .

# Cache configuration and routes (ignore errors if .env is not present)
RUN php artisan config:cache || true && \
    php artisan route:cache || true

# Expose port 8080
EXPOSE 8080

# Run Laravel server
CMD ["php", "artisan", "serve", "--host=0.0.0.0", "--port=8080"]