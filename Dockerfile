# WordPress + Nginx + PHP-FPM + OPCache
# Optimized for shared hosting with tier-based resource management
FROM php:8.2-fpm-alpine

# Install dependencies
RUN apk add --no-cache \
    nginx \
    supervisor \
    curl \
    bash \
    jq \
    gettext \
    mariadb-client \
    autoconf \
    gcc \
    g++ \
    make \
    pkgconfig \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    libzip-dev \
    icu-dev \
    oniguruma-dev \
    libxml2-dev \
    imagemagick-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
        gd \
        mysqli \
        pdo_mysql \
        opcache \
        intl \
        mbstring \
        xml \
        zip \
        exif \
    && pecl install imagick \
    && docker-php-ext-enable imagick \
    && apk del --no-cache autoconf gcc g++ make pkgconfig \
    && rm -rf /var/cache/apk/* /tmp/* /var/tmp/*

# Install WP-CLI
RUN curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x wp-cli.phar \
    && mv wp-cli.phar /usr/local/bin/wp

# Create nginx user
RUN adduser -D -H -u 101 -s /sbin/nologin nginx-user || true

# Create directories
RUN mkdir -p /var/www/html /run/nginx /var/log/nginx /var/log/php-fpm /etc/nginx/conf.d /usr/local/etc/php-fpm.d

# Copy configurations
COPY config/nginx.conf /etc/nginx/nginx.conf
COPY config/php-fpm.conf /usr/local/etc/php-fpm.conf
COPY config/www.conf.template /usr/local/etc/php-fpm.d/www.conf.template
COPY config/opcache.ini.template /usr/local/etc/php/conf.d/opcache.ini.template
COPY config/php.ini /usr/local/etc/php/php.ini
COPY config/supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Copy entrypoint
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Download WordPress
RUN curl -o /tmp/wordpress.tar.gz https://wordpress.org/latest.tar.gz \
    && tar -xzf /tmp/wordpress.tar.gz -C /tmp \
    && mv /tmp/wordpress/* /var/www/html/ \
    && rm -rf /tmp/wordpress* \
    && chown -R www-data:www-data /var/www/html

# Set permissions
RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 755 /var/www/html

WORKDIR /var/www/html

# Expose port
EXPOSE 80

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
    CMD curl -f http://localhost/wp-admin/install.php || exit 1

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
