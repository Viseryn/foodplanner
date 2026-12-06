#!/bin/sh
set -eu

: "${PORT:=8080}"
export PORT
case "$PORT" in
    *[!0-9]*|'') echo "PORT must be numeric" >&2; exit 1 ;;
esac

a2dismod mpm_event mpm_worker
a2enmod mpm_prefork
mkdir -p /storage/recipes /storage/private /var/www/api/var
chown www-data:www-data /storage/recipes /storage/private /var/www/api/var
printf 'Listen %s\n' "$PORT" > /etc/apache2/ports.conf
printf 'memory_limit=512M\n' > /usr/local/etc/php/conf.d/99-memory-limit.ini

exec apache2-foreground