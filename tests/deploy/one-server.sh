#!/usr/bin/env bash
# The one-server setup, run end to end: nginx + PHP-FPM + the scheduler as a systemd timer, SQLite, on a fresh
# Ubuntu or Debian machine where the current user can use sudo. The skeleton's deploy-configs workflow runs it on
# GitHub's ubuntu-latest; it changes the machine (packages, users, /srv, /etc), so never run it on your own computer.
#
#   tests/deploy/one-server.sh
#
# Steps 1 to 12 are the guide's steps (docs: Run SightPress on a server → One server), in the same order and with
# the same commands; where CI can't do what a person does, the step says so and does the nearest thing
# (a self-signed certificate instead of certbot, this checkout instead of Packagist, a local mail catcher). The
# checks after step 12 are CI's only.
#
# Settings (environment): DOMAIN (default localhost), PHP_VERSION (default 8.5), SOURCE (the skeleton checkout to
# install, default this one), MAILER_DSN (default a local mail catcher on port 1025).
set -euo pipefail

DOMAIN="${DOMAIN:-localhost}"
PHP_VERSION="${PHP_VERSION:-8.5}"
SOURCE="${SOURCE:-$(cd "$(dirname "$0")/../.." && pwd)}"
MAILER_DSN="${MAILER_DSN:-smtp://127.0.0.1:1025}"

step() { printf '\n== %s\n' "$*"; }
fail() { echo "FAIL: $*" >&2; exit 1; }

step '1. Install nginx, PHP and Composer'
# PHP from the distribution can be older than the latest PHP release, and Composer refuses to install SightPress on
# a PHP version with known security problems. Ondřej Surý's packages follow PHP's releases: on Ubuntu from his PPA,
# on Debian from packages.sury.org.
. /etc/os-release
if [ "$ID" = ubuntu ]; then
    sudo add-apt-repository --yes ppa:ondrej/php
else
    sudo apt-get update
    sudo apt-get install --yes ca-certificates curl
    sudo curl -sSLo /usr/share/keyrings/sury-php.gpg https://packages.sury.org/php/apt.gpg
    echo "deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ $VERSION_CODENAME main" \
        | sudo tee /etc/apt/sources.list.d/sury-php.list >/dev/null
fi
sudo apt-get update
sudo apt-get install --yes nginx sqlite3 unzip \
    "php$PHP_VERSION-fpm" "php$PHP_VERSION-cli" "php$PHP_VERSION-intl" "php$PHP_VERSION-sqlite3" \
    "php$PHP_VERSION-gd" "php$PHP_VERSION-mbstring" "php$PHP_VERSION-xml" "php$PHP_VERSION-curl" \
    "php$PHP_VERSION-zip"
# OPcache is part of PHP from 8.5; older versions have it as a package.
if apt-cache show "php$PHP_VERSION-opcache" >/dev/null 2>&1; then
    sudo apt-get install --yes "php$PHP_VERSION-opcache"
fi
sudo update-alternatives --set php "/usr/bin/php$PHP_VERSION"
if ! command -v composer >/dev/null; then
    curl -sS https://getcomposer.org/installer | php -- --quiet
    sudo install -m 755 composer.phar /usr/local/bin/composer
    rm composer.phar
fi

step '2. Make the sightpress user and its folders'
# SightPress runs as its own user, which can't sign in. The code belongs to you; SightPress can only write where it
# keeps data. Settings (.env) live outside the code, in /srv/sightpress/shared.
id sightpress >/dev/null 2>&1 || sudo useradd --system --user-group --home-dir /srv/sightpress --shell /usr/sbin/nologin sightpress
sudo install -d -m 755 -o "$USER" -g "$(id -gn)" /srv/sightpress
sudo install -d -m 750 -o root -g sightpress /srv/sightpress/shared
sudo install -d -m 750 -o root -g adm /var/log/sightpress

step '3. Get SightPress'
# A person runs: composer create-project --no-dev sightpress/skeleton /srv/sightpress/current
# CI installs this checkout instead (with core and the other packages from their own checkouts, set up by the
# workflow as Composer path repositories).
rm -rf /srv/sightpress/current
cp -a "$SOURCE" /srv/sightpress/current
rm -rf /srv/sightpress/current/vendor /srv/sightpress/current/composer.lock /srv/sightpress/current/.git
(cd /srv/sightpress/current && composer install --no-dev --classmap-authoritative --no-interaction --no-progress)

step '4. Let SightPress write its data'
cd /srv/sightpress/current
mkdir -p sites var/log var/maintenance public/themes
sudo chown -R sightpress:sightpress config sites var public/themes
sudo chmod 750 config sites
# nginx (www-data) only needs to see whether var/maintenance/drain exists, for the health check.
sudo chmod 711 var
sudo chmod 755 var/maintenance

step '5. Write the settings'
# APP_SECRET: a long random key. Keep a copy somewhere safe: without it the sites can't reach their databases.
# MAILER_DSN: your mail provider's SMTP address, for example smtp://user:password@smtp.example.org:587.
secret=$(openssl rand -hex 32)
sudo tee /srv/sightpress/shared/.env >/dev/null <<ENV
APP_ENV=production
APP_SECRET=$secret
MAILER_DSN=$MAILER_DSN
SESSION_STORE=database
ENV
sudo chown root:sightpress /srv/sightpress/shared/.env
sudo chmod 640 /srv/sightpress/shared/.env

step '6. Set up PHP'
sudo cp deploy/php-fpm/sightpress.ini "/etc/php/$PHP_VERSION/mods-available/sightpress.ini"
sudo phpenmod -v "$PHP_VERSION" sightpress
sudo cp deploy/php-fpm/sightpress.conf "/etc/php/$PHP_VERSION/fpm/pool.d/sightpress.conf"
sudo install -d "/etc/systemd/system/php$PHP_VERSION-fpm.service.d"
sudo cp deploy/systemd/php-fpm-sightpress.conf "/etc/systemd/system/php$PHP_VERSION-fpm.service.d/sightpress.conf"
sudo systemctl daemon-reload
sudo systemctl restart "php$PHP_VERSION-fpm"

step '7. Get a certificate'
# A person runs certbot for their domain (after step 8 has nginx answering on port 80):
#   sudo apt-get install --yes certbot && sudo certbot certonly --webroot -w /var/www/html -d <your domain>
# CI makes a self-signed certificate in the same place, and trusts it, so PHP and curl accept it.
sudo install -d "/etc/letsencrypt/live/$DOMAIN"
sudo openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=$DOMAIN" -addext "subjectAltName=DNS:$DOMAIN" \
    -keyout "/etc/letsencrypt/live/$DOMAIN/privkey.pem" -out "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" 2>/dev/null
sudo cp "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" /usr/local/share/ca-certificates/sightpress-ci.crt
sudo update-ca-certificates >/dev/null

step '8. Set up nginx'
sudo sed "s/example\.org/$DOMAIN/g" deploy/nginx/sightpress.conf | sudo tee /etc/nginx/sites-available/sightpress >/dev/null
sudo ln -sf /etc/nginx/sites-available/sightpress /etc/nginx/sites-enabled/sightpress
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx

step '9. Install the sightpress command'
sudo install -m 755 deploy/bin/sightpress /usr/local/bin/sightpress

step '10. Start the scheduler'
sudo cp deploy/systemd/sightpress-scheduler.service deploy/systemd/sightpress-scheduler.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now sightpress-scheduler.timer

step '11. Keep the logs 14 days'
sudo cp deploy/logrotate/sightpress /etc/logrotate.d/sightpress
sudo logrotate --debug /etc/logrotate.d/sightpress

step '12. Create the first website and check the server'
sudo sightpress site:create demo --no-interaction --name="Riverside Library" --domain="$DOMAIN" \
    --url="https://$DOMAIN" --db=sqlite:////srv/sightpress/current/sites/demo.sqlite \
    --owner-type=organization --locale=en-GB --timezone=Europe/London \
    --admin-email=ada@example.org --admin-first-name=Ada --admin-last-name=Lovelace --with-demo-content
sudo sightpress system:check

# --- CI's checks -------------------------------------------------------------------------------------------------

step 'Check: the home page answers over HTTPS'
status=$(curl -sS -o /tmp/sightpress-home.html -w '%{http_code}' "https://$DOMAIN/")
[ "$status" = 200 ] || fail "the home page answered $status"
grep -q 'Riverside Library' /tmp/sightpress-home.html || fail 'the home page lacks the site name'
[ "$(curl -sS -o /dev/null -w '%{http_code} %{redirect_url}' "http://$DOMAIN/")" = "301 https://$DOMAIN/" ] \
    || fail 'plain HTTP does not send visitors to HTTPS'

step 'Check: private files are not served'
for path in /.env /.git/config /index.php.bak /vendor/autoload.php /sites/demo.sqlite /config/sites.php /var/log/production.log /bin/sightpress; do
    status=$(curl -sS -o /dev/null -w '%{http_code}' "https://$DOMAIN$path")
    case "$status" in 200 | 5*) fail "$path answered $status" ;; esac
done
# Only index.php runs: another PHP file in public/ is never executed.
echo '<?php echo "ran";' | sudo tee public/other.php >/dev/null
[ "$(curl -sS -o /dev/null -w '%{http_code}' "https://$DOMAIN/other.php")" = 404 ] || fail 'another PHP file was run'
sudo rm public/other.php

step 'Check: the web server applies the upload limit'
sudo sightpress system:check --probe-url="https://$DOMAIN" | tee /tmp/sightpress-probe.txt
grep -q 'Probe: the web server accepts' /tmp/sightpress-probe.txt || fail 'the probe found no limit'

step 'Check: the health address'
[ "$(curl -sS "https://$DOMAIN/.well-known/sightpress-health")" = pong ] || fail 'the health check did not answer pong'
# maintenance:on --drain comes with core's maintenance mode (H-4.2); skipped while the installed core lacks it.
if sudo sightpress list 2>/dev/null | grep -q 'maintenance:on'; then
    sudo sightpress maintenance:on --drain --yes || sudo sightpress maintenance:on --drain
    [ "$(curl -sS -o /dev/null -w '%{http_code}' "https://$DOMAIN/.well-known/sightpress-health")" = 503 ] \
        || fail 'a drained server still passes its health check'
    sudo sightpress maintenance:off --yes || sudo sightpress maintenance:off
    [ "$(curl -sS "https://$DOMAIN/.well-known/sightpress-health")" = pong ] || fail 'the health check did not come back'
else
    echo 'Skipped draining: this core has no maintenance:on yet.'
fi

step 'Check: the timer publishes a scheduled page'
# The test's own shortcut: one published page is set back to approved, due now, as the editor's Schedule button
# would leave it. The timer must publish it again within two minutes.
db=/srv/sightpress/current/sites/demo.sqlite
page=$(sudo -u sightpress sqlite3 "$db" "SELECT id FROM pages WHERE state = 'published' AND parent_id IS NOT NULL ORDER BY id LIMIT 1;")
[ -n "$page" ] || fail 'the demo site has no published page below the home page'
sudo -u sightpress sqlite3 "$db" "UPDATE pages SET state = 'approved', publish_at = datetime('now') WHERE id = $page;"
for _ in $(seq 1 24); do
    sleep 5
    [ "$(sudo -u sightpress sqlite3 "$db" "SELECT state FROM pages WHERE id = $page;")" = published ] && break
done
[ "$(sudo -u sightpress sqlite3 "$db" "SELECT state FROM pages WHERE id = $page;")" = published ] \
    || { sudo journalctl -u sightpress-scheduler --no-pager | tail -n 30; fail 'the scheduler did not publish the page'; }
sudo journalctl -u sightpress-scheduler --no-pager | grep -q 'Ran the schedule' || fail 'the scheduler logged no run'
[ "$(systemctl show sightpress-scheduler.service -p Result --value)" = success ] || fail 'the last scheduler run failed'

step 'Check: the server check is still green'
sudo sightpress system:check

echo
echo 'The one-server setup works.'
