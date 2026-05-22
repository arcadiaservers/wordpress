# Arcadia WordPress

Production-ready WordPress image with **Nginx**, **PHP-FPM**, and **OPCache** bundled in a single, lightweight container. Optimized for shared hosting environments and designed for performance out of the box.

## Features

- **Nginx** — high-performance web server with hardened security headers
- **PHP-FPM** — FastCGI Process Manager with tier-based pool configuration
- **OPCache** — bytecode caching enabled for faster PHP execution
- **Supervisor** — manages Nginx and PHP-FPM processes
- **WP-CLI** — pre-installed for easy WordPress management
- **Tier-based resources** — `standard` and `premium` presets, plus fully custom tuning
- **Security hardening** — non-root user, rate limiting, restricted file access, disabled dangerous functions
- **Health checks** — built-in container health monitoring

## Quick Start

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

## Environment Variables

### Required

| Variable | Description |
|----------|-------------|
| `WORDPRESS_DB_HOST` | MySQL host (e.g., `mysql:3306`) |
| `WORDPRESS_DB_NAME` | Database name |
| `WORDPRESS_DB_USER` | Database username |
| `WORDPRESS_DB_PASSWORD` | Database password |

### Tier Configuration

| Variable | Description | Default |
|----------|-------------|---------|
| `TIER` | Hosting tier: `standard`, `premium`, or `custom` | `standard` |

### Custom Configuration (when `TIER=custom`)

| Variable | Description |
|----------|-------------|
| `PHP_PM_MAX_CHILDREN` | Maximum number of PHP-FPM worker processes |
| `PHP_PM_START_SERVERS` | Number of PHP-FPM servers to start |
| `PHP_PM_MIN_SPARE_SERVERS` | Minimum number of spare servers |
| `PHP_PM_MAX_SPARE_SERVERS` | Maximum number of spare servers |
| `PHP_PM_MAX_REQUESTS` | Maximum requests before process respawn |
| `PHP_MEMORY_LIMIT` | PHP memory limit (e.g., `512M`) |
| `OPCACHE_MEMORY_CONSUMPTION` | OPCache memory in MB |
| `OPCACHE_MAX_ACCELERATED_FILES` | Maximum number of cached files |

Append `_OVERRIDE` to any variable above to override tier defaults.

## Tiers

| Tier | Docker RAM | Docker CPU | PHP-FPM Workers | PHP Memory Limit | OPCache Memory |
|------|------------|------------|-----------------|------------------|----------------|
| **standard** (default) | 1 GB | 1 vCPU | 5 | 256 MB | 128 MB |
| **premium** | 2 GB | 2 vCPUs | 15 | 512 MB | 256 MB |
| **custom** | user-defined | user-defined | user-defined | user-defined | user-defined |

### Standard
For standard WordPress sites and blogs.

### Premium
For high-traffic sites, WooCommerce stores, and demanding applications.

### Custom
Fully configurable resource limits for specialized deployments.

## Tags

| Tag | Description |
|-----|-------------|
| `latest` | Current stable release |
| `0.0.4` | Versioned release |

## Security Features

- Non-root user for Nginx
- Restricted file access
- Security headers (X-Frame-Options, X-XSS-Protection, etc.)
- Rate limiting for `wp-login.php`
- Blocked access to sensitive files (`.htaccess`, `wp-config.php`, etc.)
- Disabled dangerous PHP functions

## Health Check

The container includes a health check that monitors WordPress availability:

```bash
docker ps
# STATUS column shows health: starting, healthy, or unhealthy
```

## Logs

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
