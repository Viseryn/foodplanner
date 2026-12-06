FROM node:22-bookworm-slim AS client-build
WORKDIR /build/client
COPY client/package*.json ./
RUN npm ci
COPY client/ ./
ARG VITE_API_BASE_URL=""
ARG VITE_APP_LANGUAGE="de"
RUN npm run build

FROM composer:2 AS composer

FROM php:8.6-apache-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends \
        libfreetype6-dev libjpeg62-turbo-dev libpng-dev libwebp-dev libzip-dev unzip \
    && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install -j"$(nproc)" gd pdo_mysql zip \
    && php -r 'exit(function_exists("imagewebp") && gd_info()["WebP Support"] ? 0 : 1);' \
    && a2enmod rewrite \
    && rm -rf /var/lib/apt/lists/*
COPY --from=composer /usr/bin/composer /usr/local/bin/composer
WORKDIR /var/www/api
COPY api/ ./
RUN COMPOSER_ALLOW_SUPERUSER=1 APP_ENV=prod composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader --no-scripts \
    && test -f vendor/autoload_runtime.php \
    && mkdir -p var public/img data \
    && ln -s /storage/recipes public/img/recipes \
    && ln -s /storage/private data/upload \
    && chown -R www-data:www-data var
COPY --from=client-build /build/client/dist/ /var/www/client/
RUN mkdir -p /var/www/client/img \
    && ln -sf /storage/default.jpg /var/www/client/img/default.jpg
COPY docker/apache.conf /etc/apache2/sites-available/000-default.conf
COPY docker/start.sh /usr/local/bin/foodplanner-start
ENV APP_ENV=prod APP_DEBUG=0
CMD ["sh", "/usr/local/bin/foodplanner-start"]