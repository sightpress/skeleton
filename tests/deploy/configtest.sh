#!/usr/bin/env bash
# Checks the syntax of the web server files in deploy/ with each server's own test, in its official container image:
# nginx -t, apachectl configtest (httpd -t) and caddy validate. Needs Docker. Run from the project folder:
#
#   tests/deploy/configtest.sh            (or: nginx, apache, caddy)
#
# The certificate paths in the files get a throwaway self-signed certificate, as on a server before certbot.
set -euo pipefail

cd "$(dirname "$0")/../.."
servers=("${@:-nginx apache caddy}")
# shellcheck disable=SC2206
servers=(${servers[*]})

certificate='mkdir -p /etc/letsencrypt/live/example.org /var/log/sightpress /var/www/html /srv/sightpress/current/public
openssl req -x509 -newkey rsa:2048 -nodes -subj /CN=example.org -days 1 \
    -keyout /etc/letsencrypt/live/example.org/privkey.pem -out /etc/letsencrypt/live/example.org/fullchain.pem 2>/dev/null'

for server in "${servers[@]}"; do
    echo "== $server"
    case "$server" in
        nginx)
            docker run --rm -v "$PWD/deploy/nginx/sightpress.conf:/sightpress.conf:ro" nginx:1.29-alpine sh -ec "
                apk add --quiet openssl >/dev/null
                $certificate
                cp /sightpress.conf /etc/nginx/conf.d/default.conf
                nginx -t"
            ;;
        apache)
            docker run --rm -v "$PWD/deploy/apache/sightpress.conf:/sightpress.conf:ro" httpd:2.4 sh -ec "
                apt-get -qq update >/dev/null && apt-get -qq install -y openssl >/dev/null
                $certificate
                conf=/usr/local/apache2/conf/httpd.conf
                for module in ssl http2 proxy proxy_fcgi rewrite headers deflate filter socache_shmcb; do
                    sed -i \"s/^#\\(LoadModule \${module}_module\\)/\\1/\" \$conf
                done
                echo 'ServerName localhost' >> \$conf
                echo 'Listen 443' >> \$conf
                echo 'Include /sightpress.conf' >> \$conf
                httpd -t"
            ;;
        caddy)
            docker run --rm -v "$PWD/deploy/caddy/Caddyfile:/etc/caddy/Caddyfile:ro" caddy:2 \
                caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
            ;;
        *)
            echo "Unknown server $server: use nginx, apache or caddy." >&2
            exit 2
            ;;
    esac
done
