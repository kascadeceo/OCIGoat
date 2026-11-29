#!/bin/bash
set -euo pipefail
: "${DB_HOST:?Set DB_HOST to the isolated lab database}"
: "${DB_USER:=root}"
export MYSQL_PWD="${DB_PASSWORD:-}"
mysql_args=(--protocol=TCP --host="$DB_HOST" --user="$DB_USER" --connect-timeout=3 --skip-ssl)
ready=false
for attempt in $(seq 1 90); do
    if mysql "${mysql_args[@]}" --execute='SELECT 1' >/dev/null 2>&1; then
        ready=true
        break
    fi
    sleep 2
done
if [[ "$ready" != true ]]; then
    echo "Lab database did not become available; refusing to start an unseeded app." >&2
    exit 1
fi
seeded=$(mysql "${mysql_args[@]}" --batch --skip-column-names --execute='SELECT version FROM hr_payroll.ocigoat_seed WHERE version=1' 2>/dev/null || true)
if [[ "$seeded" != 1 ]]; then
    mysql "${mysql_args[@]}" < /var/www/html/dump.sql
fi
unset MYSQL_PWD
mkdir -p /var/www/html/admin/uploads
chown www-data:www-data /var/www/html/admin/uploads
chmod 0777 /var/www/html/admin/uploads
exec apache2-foreground
