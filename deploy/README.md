# Files for running SightPress on a server

> The example deploy workflow (`github-actions/deploy.yml`) is still a placeholder: it is written for SightPress 0.8.
> Every other file here is ready to use, and tested on every change.

These are the files you copy to a server to run a SightPress project in production. They are part of SightPress:
they are reviewed and tested like the code, are in scope for security reports, and contain no secrets or real host
names, only placeholders you fill in. The upload and input limits in them are the defaults (a 64M file):
`bin/sightpress system:check --recommend --format=nginx` (or `apache`, `caddy`, `php-ini`) prints the lines for your
install. SightPress never writes these files for you.

The files assume the project lives in `/srv/sightpress/current`, runs as its own system user `sightpress`, and
reads its settings (`APP_ENV`, `APP_SECRET`, `MAILER_DSN` …) from `/srv/sightpress/shared/.env`, outside the code.

| File | What it is for | Used by the guide |
|---|---|---|
| `nginx/sightpress.conf` | The nginx site: HTTPS, upload limits, compression, the health address | One server; several servers |
| `apache/sightpress.conf` | The same for Apache (syntax-checked only) | One server, if you use Apache |
| `caddy/Caddyfile` | The same for Caddy (syntax-checked only) | One server, if you use Caddy |
| `php-fpm/sightpress.conf` | The PHP-FPM pool: the user, workers, the health check | One server; several servers |
| `php-fpm/sightpress.ini` | PHP's upload and input limits and OPcache, for PHP-FPM and the command line | One server; several servers |
| `systemd/php-fpm-sightpress.conf` | Gives PHP-FPM the settings in `shared/.env` | One server; several servers |
| `systemd/sightpress-scheduler.service` | Runs the scheduler once | One server; several servers (one server only) |
| `systemd/sightpress-scheduler.timer` | Starts it every minute | One server; several servers (one server only) |
| `bin/sightpress` | `sudo sightpress …`: the command line as the `sightpress` user, with the settings | One server; several servers |
| `logrotate/sightpress` | Keeps the access log 14 days | One server; server logs and privacy |
| `github-actions/deploy.yml` | An **example** deploy workflow, over SSH | Deploy with GitHub Actions |

The skeleton's `deploy-configs` workflow checks the nginx, Apache and Caddy files with their own tests and runs the
one-server setup end to end (`tests/deploy/one-server.sh`) on every change.

Docker Compose in production uses `docker-compose.prod.yml` at the top of the project and the files in `docker/`.
Trying SightPress on your own computer needs no file from here: from 0.8, run `bin/sightpress serve`.

Windows: use Docker Desktop or WSL.

The decisions behind this folder are in the core repo, `docs/adr/0110-deployment-setups-and-layout.md`.
