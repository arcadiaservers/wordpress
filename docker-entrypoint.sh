#!/bin/bash
set -e

# WordPress Docker Entrypoint
# Configures PHP-FPM and OPCache based on hosting tier

# Default tier if not specified
TIER="${TIER:-standard}"

# Tier configurations
case "$TIER" in
    standard)
        # Standard tier: Low traffic, small sites
        PHP_PM_MAX_CHILDREN=5
        PHP_PM_START_SERVERS=2
        PHP_PM_MIN_SPARE_SERVERS=1
        PHP_PM_MAX_SPARE_SERVERS=3
        PHP_PM_MAX_REQUESTS=500
        PHP_MEMORY_LIMIT="256M"
        OPCACHE_MEMORY_CONSUMPTION="128"
        OPCACHE_MAX_ACCELERATED_FILES="4000"
        ;;
    premium)
        # Premium tier: High traffic, multiple plugins, WooCommerce
        PHP_PM_MAX_CHILDREN=15
        PHP_PM_START_SERVERS=6
        PHP_PM_MIN_SPARE_SERVERS=3
        PHP_PM_MAX_SPARE_SERVERS=9
        PHP_PM_MAX_REQUESTS=1500
        PHP_MEMORY_LIMIT="512M"
        OPCACHE_MEMORY_CONSUMPTION="256"
        OPCACHE_MAX_ACCELERATED_FILES="10000"
        ;;
    custom)
        # Custom tier: Use individual environment variables
        PHP_PM_MAX_CHILDREN="${PHP_PM_MAX_CHILDREN:-10}"
        PHP_PM_START_SERVERS="${PHP_PM_START_SERVERS:-4}"
        PHP_PM_MIN_SPARE_SERVERS="${PHP_PM_MIN_SPARE_SERVERS:-2}"
        PHP_PM_MAX_SPARE_SERVERS="${PHP_PM_MAX_SPARE_SERVERS:-6}"
        PHP_PM_MAX_REQUESTS="${PHP_PM_MAX_REQUESTS:-1000}"
        PHP_MEMORY_LIMIT="${PHP_MEMORY_LIMIT:-512M}"
        OPCACHE_MEMORY_CONSUMPTION="${OPCACHE_MEMORY_CONSUMPTION:-128}"
        OPCACHE_MAX_ACCELERATED_FILES="${OPCACHE_MAX_ACCELERATED_FILES:-8000}"
        ;;
    *)
        echo "Unknown tier: $TIER. Using standard tier."
        PHP_PM_MAX_CHILDREN=5
        PHP_PM_START_SERVERS=2
        PHP_PM_MIN_SPARE_SERVERS=1
        PHP_PM_MAX_SPARE_SERVERS=3
        PHP_PM_MAX_REQUESTS=500
        PHP_MEMORY_LIMIT="256M"
        OPCACHE_MEMORY_CONSUMPTION="128"
        OPCACHE_MAX_ACCELERATED_FILES="4000"
        ;;
esac

# Override with individual environment variables if set
PHP_PM_MAX_CHILDREN="${PHP_PM_MAX_CHILDREN_OVERRIDE:-$PHP_PM_MAX_CHILDREN}"
PHP_PM_START_SERVERS="${PHP_PM_START_SERVERS_OVERRIDE:-$PHP_PM_START_SERVERS}"
PHP_PM_MIN_SPARE_SERVERS="${PHP_PM_MIN_SPARE_SERVERS_OVERRIDE:-$PHP_PM_MIN_SPARE_SERVERS}"
PHP_PM_MAX_SPARE_SERVERS="${PHP_PM_MAX_SPARE_SERVERS_OVERRIDE:-$PHP_PM_MAX_SPARE_SERVERS}"
PHP_PM_MAX_REQUESTS="${PHP_PM_MAX_REQUESTS_OVERRIDE:-$PHP_PM_MAX_REQUESTS}"
PHP_MEMORY_LIMIT="${PHP_MEMORY_LIMIT_OVERRIDE:-$PHP_MEMORY_LIMIT}"
OPCACHE_MEMORY_CONSUMPTION="${OPCACHE_MEMORY_CONSUMPTION_OVERRIDE:-$OPCACHE_MEMORY_CONSUMPTION}"
OPCACHE_MAX_ACCELERATED_FILES="${OPCACHE_MAX_ACCELERATED_FILES_OVERRIDE:-$OPCACHE_MAX_ACCELERATED_FILES}"

# Export variables for envsubst
export PHP_PM_MAX_CHILDREN
export PHP_PM_START_SERVERS
export PHP_PM_MIN_SPARE_SERVERS
export PHP_PM_MAX_SPARE_SERVERS
export PHP_PM_MAX_REQUESTS
export PHP_MEMORY_LIMIT
export OPCACHE_MEMORY_CONSUMPTION
export OPCACHE_MAX_ACCELERATED_FILES

echo "======================================"
echo "WordPress Configuration"
echo "======================================"
echo "Tier: $TIER"
echo "PHP-FPM Max Children: $PHP_PM_MAX_CHILDREN"
echo "PHP Memory Limit: $PHP_MEMORY_LIMIT"
echo "OPCache Memory: ${OPCACHE_MEMORY_CONSUMPTION}MB"
echo "======================================"

# Generate PHP-FPM pool configuration
envsubst < /usr/local/etc/php-fpm.d/www.conf.template > /usr/local/etc/php-fpm.d/www.conf

# Generate OPCache configuration
envsubst < /usr/local/etc/php/conf.d/opcache.ini.template > /usr/local/etc/php/conf.d/opcache.ini

# Set up WordPress wp-config.php if it doesn't exist
if [ ! -f /var/www/html/wp-config.php ]; then
    echo "Setting up WordPress..."
    
    # Database should be ready via docker-compose depends_on
    # Just a brief pause to ensure network is ready
    if [ -n "$WORDPRESS_DB_HOST" ]; then
        echo "Database configured at: $WORDPRESS_DB_HOST"
        sleep 2
    fi
    
    # Create wp-config.php from environment variables
    if [ -n "$WORDPRESS_DB_NAME" ] && [ -n "$WORDPRESS_DB_USER" ] && [ -n "$WORDPRESS_DB_PASSWORD" ]; then
        cp /var/www/html/wp-config-sample.php /var/www/html/wp-config.php
        
        # Update database credentials
        sed -i "s/database_name_here/$WORDPRESS_DB_NAME/" /var/www/html/wp-config.php
        sed -i "s/username_here/$WORDPRESS_DB_USER/" /var/www/html/wp-config.php
        sed -i "s/password_here/$WORDPRESS_DB_PASSWORD/" /var/www/html/wp-config.php
        sed -i "s/localhost/${WORDPRESS_DB_HOST:-mysql}/" /var/www/html/wp-config.php
        
        # Generate unique salts if not provided
        if [ -z "$WORDPRESS_AUTH_KEY" ]; then
            SALTS=$(curl -s https://api.wordpress.org/secret-key/1.1/salt/ 2>/dev/null || true)
            if [ -n "$SALTS" ]; then
                echo "$SALTS" >> /var/www/html/wp-config.php
            fi
        fi
        
        # Add custom WordPress config
        cat >> /var/www/html/wp-config.php << 'EOF'

/** Custom WordPress Configuration */
define('WP_MEMORY_LIMIT', '256M');
define('WP_MAX_MEMORY_LIMIT', '512M');
define('FS_METHOD', 'direct');
define('DISALLOW_FILE_EDIT', true);
define('FORCE_SSL_ADMIN', true);
if (isset($_SERVER['HTTP_X_FORWARDED_PROTO']) && $_SERVER['HTTP_X_FORWARDED_PROTO'] === 'https') {
    $_SERVER['HTTPS'] = 'on';
}
EOF
        
        echo "wp-config.php created successfully"
    fi
fi

# Ensure proper permissions
chown -R www-data:www-data /var/www/html
chmod -R 755 /var/www/html

# Create log directories
mkdir -p /var/log/php-fpm /var/log/nginx /var/log/supervisor
chown -R www-data:www-data /var/log/php-fpm

# Execute the CMD
exec "$@"
