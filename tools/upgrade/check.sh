#!/usr/bin/env bash
# The upgrade check (H-4.3), run by .github/workflows/upgrade.yml and by hand:
#
#   tools/upgrade/check.sh <from> <engine>      e.g. tools/upgrade/check.sh 0.7 postgres
#
# 1. installs the latest <from>.x skeleton from Packagist (with the core it requires) and makes a website with the
#    demo content on <engine> (sqlite, mysql, mariadb or postgres);
# 2. notes the title of every page in its sitemaps;
# 3. moves it to this checkout of the skeleton the way an update does (new files, `composer update`; Composer's
#    global repositories decide where core comes from, the workflow points them at core's main branch), runs
#    `upgrade --dry-run`, `upgrade --yes`, and `upgrade --yes` again, which must do nothing;
# 4. checks every page noted before still answers with the same title, and runs the journey (tools/upgrade/journey.spec.ts:
#    the first admin sets their password with the code site:create printed, signs in, changes a page and publishes it);
# 5. backs the website up and puts it back as docs/how-to/back-up-your-websites.md says for <engine> (dump, drop,
#    restore, site:privacy:reapply-erasures), and checks every page answers as it did before the restore.
#
# Needs PHP with the extensions SightPress needs, Composer, curl, Node.js with Playwright's Chromium, and for a
# database server its command-line tools and the server at DB_HOST (default 127.0.0.1) with the CI passwords below.
# Leaves everything in WORK (default: a new temporary folder).
set -euo pipefail

FROM=${1:?from which minor, for example 0.7}
ENGINE=${2:?sqlite, mysql, mariadb or postgres}
NEW=$(cd "$(dirname "$0")/../.." && pwd)
WORK=${WORK:-$(mktemp -d)}
PORT=${PORT:-8090}
DB_HOST=${DB_HOST:-127.0.0.1}
SITE="$WORK/site"
URL="http://127.0.0.1:$PORT"
export APP_ENV=production MAILER_DSN=null://null SESSION_STORE=database
export APP_SECRET=upgrade-check-secret-0123456789abcdef0123456789abcdef
export PRIVACY_ERASURE_KEY=upgrade-check-erasure-key-0123456789abcdef
SERVER=

say() { printf '\n== %s\n' "$*"; }
fail() { printf 'FAILED: %s\n' "$*" >&2; exit 1; }
stop() { if [ -n "$SERVER" ]; then kill "$SERVER" 2>/dev/null || true; wait "$SERVER" 2>/dev/null || true; SERVER=; fi; }
trap stop EXIT
serve() {
  (cd "$SITE" && exec php -S "127.0.0.1:$PORT" -t public public/index.php >"$WORK/server.log" 2>&1) &
  SERVER=$!
  for _ in $(seq 1 60); do curl -fs -o /dev/null "$URL/robots.txt" && return 0; sleep 1; done
  fail "the website didn't start: $(tail -5 "$WORK/server.log")"
}
sp() { (cd "$SITE" && php bin/sightpress "$@"); }

# The address of every page in the sitemaps, and its status and title: one line each.
pages() {
  local maps urls
  maps=$(curl -fs "$URL/sitemap.xml" | grep -o '<loc>[^<]*</loc>' | sed 's#</\?loc>##g')
  urls=$(for map in $maps; do
    if [[ $map == *.xml ]]; then curl -fs "${map/#https:\/\/127.0.0.1/$URL}" | grep -o '<loc>[^<]*</loc>' | sed 's#</\?loc>##g'; else echo "$map"; fi
  done | sed "s#^https\?://127.0.0.1\(:[0-9]*\)\?#$URL#" | sort -u)
  [ -n "$urls" ] || fail 'the sitemap lists no page'
  for url in $urls; do
    local body status
    body=$(curl -s -w '\n%{http_code}' "$url")
    status=${body##*$'\n'}
    printf '%s %s %s\n' "${url#"$URL"}" "$status" "$(printf '%s' "$body" | grep -o '<title>[^<]*</title>' | head -1)"
  done
}

case $ENGINE in
  sqlite) DB_OPTIONS=(--db-engine=sqlite --db-path=demo.sqlite) ;;
  mysql) DB_OPTIONS=(--db="mysql://root:sightpress-root@$DB_HOST:3306/demo?serverVersion=8.4.0&charset=utf8mb4" --create-db) ;;
  mariadb) DB_OPTIONS=(--db="mariadb://root:sightpress-root@$DB_HOST:3306/demo?serverVersion=11.8.0-MariaDB&charset=utf8mb4" --create-db) ;;
  postgres) DB_OPTIONS=(--db="postgresql://sightpress:sightpress@$DB_HOST:5432/demo?serverVersion=18&charset=utf8" --create-db) ;;
  *) fail "unknown engine $ENGINE" ;;
esac

say "Install the latest $FROM.x from Packagist"
# Its own Composer home: the global repositories that point at core's main branch are for the update only.
COMPOSER_HOME="$WORK/composer-old" composer create-project "sightpress/skeleton:~$FROM.0" "$SITE" --no-interaction --no-progress --no-dev
printf 'APP_ENV=%s\nAPP_SECRET=%s\nPRIVACY_ERASURE_KEY=%s\nMAILER_DSN=%s\nSESSION_STORE=%s\n' \
  "$APP_ENV" "$APP_SECRET" "$PRIVACY_ERASURE_KEY" "$MAILER_DSN" "$SESSION_STORE" >"$SITE/.env"
(cd "$SITE" && composer show sightpress/core | grep '^versions')
sp site:create demo -n --name='Riverside Library' --domain=127.0.0.1 --url="$URL" --owner-type=organization \
  --locale=en-GB,pt-PT --timezone=Europe/London "${DB_OPTIONS[@]}" \
  --admin-email=ada@example.org --admin-first-name=Ada --admin-last-name=Lovelace --with-demo-content | tee "$WORK/create.log"
CODE=$(grep -o 'setup code [0-9 ]* to ada@example.org' "$WORK/create.log" | grep -o '[0-9]\{3\} [0-9]\{3\}' | head -1)
[ -n "$CODE" ] || fail 'site:create printed no setup code for Ada'
sp site:search:reindex demo

say 'Note every page'
serve
pages >"$WORK/before.txt"
stop
grep -v ' 200 ' "$WORK/before.txt" && fail 'a page of the old version does not answer 200'
wc -l <"$WORK/before.txt"

say 'Update to this checkout, as git pull and composer update would'
tar -C "$NEW" --exclude=./.git --exclude=./vendor --exclude=./sites --exclude=./.env --exclude=./config/sites.php \
  --exclude=./composer.lock --exclude=./var -cf - . | tar -C "$SITE" -xf -
rm -f "$SITE/composer.lock"
(cd "$SITE" && composer update --no-interaction --no-progress --no-dev && composer show sightpress/core | grep '^versions')

say 'upgrade'
sp upgrade --dry-run | tee "$WORK/dry-run.txt"
grep -q '^demo: maintenance mode on; ' "$WORK/dry-run.txt" || fail 'the dry run lists nothing to do for demo'
sp upgrade --yes ${UPGRADE_OPTIONS:-}
sp upgrade --yes ${UPGRADE_OPTIONS:-} | tee "$WORK/again.txt"
grep -q '^Everything is up to date with SightPress .*Nothing to do\.$' "$WORK/again.txt" || fail 'a second upgrade did something'

say 'Every page noted before answers with the same title'
serve
while read -r path _; do
  printf '%s %s\n' "$path" "$(curl -s -w '%{http_code}' -o "$WORK/page.html" "$URL$path") $(grep -o '<title>[^<]*</title>' "$WORK/page.html" | head -1)"
done <"$WORK/before.txt" >"$WORK/after.txt"
diff -u "$WORK/before.txt" "$WORK/after.txt" || fail 'a page changed or stopped answering after the upgrade'

say 'Journey: set a password, sign in, change a page and publish it'
export SITE_URL=$URL SETUP_CODE=$CODE
# JOURNEY replaces the command, for example to run the browser on another machine than PHP.
eval "${JOURNEY:-npx playwright test --config "$NEW/tools/upgrade/playwright.config.ts"}"
pages >"$WORK/journeyed.txt"
grep -q '^/about 200 <title>About Riverside Library' "$WORK/journeyed.txt" || fail 'the published change is not on the public page'
stop

say "Back up and restore ($ENGINE), as docs/how-to/back-up-your-websites.md says"
mkdir -p "$WORK/backups"
case $ENGINE in
  sqlite)
    cp "$SITE/sites/demo.sqlite" "$WORK/backups/demo.sqlite"
    rm "$SITE/sites/demo.sqlite"
    cp "$WORK/backups/demo.sqlite" "$SITE/sites/demo.sqlite" ;;
  mysql)
    mysqldump -h "$DB_HOST" -u root -psightpress-root --single-transaction --default-character-set=utf8mb4 demo >"$WORK/backups/demo.sql"
    mysql -h "$DB_HOST" -u root -psightpress-root -e 'DROP DATABASE IF EXISTS demo; CREATE DATABASE demo CHARACTER SET utf8mb4'
    mysql -h "$DB_HOST" -u root -psightpress-root demo <"$WORK/backups/demo.sql" ;;
  mariadb)
    mariadb-dump -h "$DB_HOST" -u root -psightpress-root --single-transaction --default-character-set=utf8mb4 demo >"$WORK/backups/demo.sql"
    mariadb -h "$DB_HOST" -u root -psightpress-root -e 'DROP DATABASE IF EXISTS demo; CREATE DATABASE demo CHARACTER SET utf8mb4'
    mariadb -h "$DB_HOST" -u root -psightpress-root demo <"$WORK/backups/demo.sql" ;;
  postgres)
    export PGPASSWORD=sightpress
    pg_dump -h "$DB_HOST" -U sightpress -Fc -d demo -f "$WORK/backups/demo.dump"
    dropdb -h "$DB_HOST" -U sightpress --if-exists demo
    createdb -h "$DB_HOST" -U sightpress demo
    pg_restore -h "$DB_HOST" -U sightpress -d demo --no-owner "$WORK/backups/demo.dump" ;;
esac
sp site:privacy:reapply-erasures demo
sp site:cache:clear demo
serve
pages >"$WORK/restored.txt"
diff -u "$WORK/journeyed.txt" "$WORK/restored.txt" || fail 'the website answers differently after the restore'

say "The upgrade from $FROM on $ENGINE passed"
