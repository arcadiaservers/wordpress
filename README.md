# Arcadia WordPress Docker Image

Custom WordPress Docker image optimized for shared hosting with Nginx, PHP-FPM, and OPCache in a single container.

## Features

- **Nginx** - High-performance web server
- **PHP-FPM** - FastCGI Process Manager with tier-based pool configuration
- **OPCache** - Bytecode caching for improved PHP performance
- **Supervisor** - Process management for Nginx and PHP-FPM
- **Tier-based Resources** - Configurable resource limits based on hosting tier
- **WordPress CLI** - WP-CLI pre-installed for management
- **Security** - Hardened configuration with security headers and restricted file access

## Usage

### Basic Usage

```bash
docker run -d \
  -e TIER=standard \
  -e WORDPRESS_DB_HOST=mysql:3306 \
  -e WORDPRESS_DB_NAME=wordpress \
  -e WORDPRESS_DB_USER=wpuser \
  -e WORDPRESS_DB_PASSWORD=secret \
  -p 80:80 \
  arcadia/wordpress:latest
```

### With Docker Compose

```yaml
services:
  wordpress:
    image: arcadia/wordpress:latest
    environment:
      TIER: standard
      WORDPRESS_DB_HOST: mysql:3306
      WORDPRESS_DB_NAME: wordpress
      WORDPRESS_DB_USER: wpuser
      WORDPRESS_DB_PASSWORD: secret
    volumes:
      - wp_content:/var/www/html/wp-content
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.wordpress.rule=Host(`example.com`)"

volumes:
  wp_content:
```

## Environment Variables

### Required

- `WORDPRESS_DB_HOST` - MySQL host (e.g., `mysql:3306`)
- `WORDPRESS_DB_NAME` - Database name
- `WORDPRESS_DB_USER` - Database username
- `WORDPRESS_DB_PASSWORD` - Database password

### Tier Configuration

- `TIER` - Hosting tier: `standard`, `premium`, or `custom` (default: `standard`)

### Custom Configuration (when TIER=custom)

- `PHP_PM_MAX_CHILDREN` - Maximum number of PHP-FPM worker processes
- `PHP_PM_START_SERVERS` - Number of PHP-FPM servers to start
- `PHP_PM_MIN_SPARE_SERVERS` - Minimum number of spare servers
- `PHP_PM_MAX_SPARE_SERVERS` - Maximum number of spare servers
- `PHP_PM_MAX_REQUESTS` - Maximum requests before process respawn
- `PHP_MEMORY_LIMIT` - PHP memory limit (e.g., `512M`)
- `OPCACHE_MEMORY_CONSUMPTION` - OPCache memory in MB
- `OPCACHE_MAX_ACCELERATED_FILES` - Maximum number of cached files

### Override any tier setting

- `*_OVERRIDE` - Append `_OVERRIDE` to any variable above to override tier defaults

## Tiers

### Standard (default)
For standard WordPress sites and blogs.

| Resource | Value |
|----------|-------|
| **Docker RAM** | 1GB |
| **Docker CPU** | 1 vCPU |
| **PHP-FPM Workers** | 5 (pm.max_children) |
| **PHP Memory Limit** | 256MB |
| **OPCache Memory** | 128MB |

### Premium
For high-traffic sites, WooCommerce stores, and demanding applications.

| Resource | Value |
|----------|-------|
| **Docker RAM** | 2GB |
| **Docker CPU** | 2 vCPUs |
| **PHP-FPM Workers** | 15 (pm.max_children) |
| **PHP Memory Limit** | 512MB |
| **OPCache Memory** | 256MB |

## Building

```bash
# Build the image
docker build -t arcadia/wordpress:latest .

# Tag with version
docker tag arcadia/wordpress:latest arcadia/wordpress:1.0.0

# Push to registry
docker push arcadia/wordpress:latest
docker push arcadia/wordpress:1.0.0
```

## File Structure

```
wordpress/
├── Dockerfile
├── docker-entrypoint.sh
├── config/
│   ├── nginx.conf          # Nginx configuration
│   ├── php-fpm.conf        # PHP-FPM main config
│   ├── www.conf.template   # PHP-FPM pool template
│   ├── opcache.ini.template # OPCache template
│   ├── php.ini             # PHP configuration
│   └── supervisord.conf    # Supervisor configuration
└── README.md
```

## Security Features

- Non-root user for Nginx
- Restricted file access
- Security headers (X-Frame-Options, X-XSS-Protection, etc.)
- Rate limiting for wp-login.php
- Blocked access to sensitive files (.htaccess, wp-config.php, etc.)
- Disabled dangerous PHP functions

## Health Check

The container includes a health check that monitors WordPress availability:

```bash
docker ps
# STATUS column shows health: starting, healthy, or unhealthy
```

## Logs

View logs using Docker:

```bash
# All logs
docker logs <container>

# Nginx logs
docker exec <container> tail -f /var/log/nginx/access.log

# PHP-FPM logs
docker exec <container> tail -f /var/log/php-fpm/error.log
```

## WP-CLI

WP-CLI is pre-installed and available:

```bash
docker exec <container> wp plugin list
docker exec <container> wp core update
docker exec <container> wp db export
```
