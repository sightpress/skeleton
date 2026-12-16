# Files for running SightPress on a server

> **Not usable yet.** Every file in this folder is an empty placeholder with a header comment. They are filled in,
> tested in CI and explained step by step in the deployment guides for SightPress 0.8. Until then, don't copy them.

These are the files you copy to a server to run a SightPress project in production. They are part of SightPress:
they are reviewed and tested like the code, are in scope for security reports, and contain no secrets or real host
names, only placeholders you fill in. The upload and input limits in them will come from your `.env`:
`bin/sightpress system:check --recommend --format=nginx` (or `apache`, `caddy`, `php-ini`, from 0.8) prints the lines
for your install. SightPress never writes these files for you.

The files assume the project lives in `/srv/sightpress/current` and runs as its own system user.

| File | What it is for | Used by the guide |
|---|---|---|
| `nginx/sightpress.conf` | The nginx site | One server; several servers |
| `apache/sightpress.conf` | The same for Apache (syntax-checked only) | One server, if you use Apache |
| `caddy/Caddyfile` | The same for Caddy (syntax-checked only) | One server, if you use Caddy |
| `php-fpm/sightpress.conf` | The PHP-FPM pool, with the health check | One server; several servers |
| `systemd/sightpress-scheduler.service` | Runs the scheduler once | One server; several servers (one server only) |
| `systemd/sightpress-scheduler.timer` | Starts it every minute | One server; several servers (one server only) |
| `logrotate/sightpress` | Keeps the access log 14 days | One server; server logs and privacy |
| `github-actions/deploy.yml` | An **example** deploy workflow, over SSH | Deploy with GitHub Actions |

Docker Compose in production uses `docker-compose.prod.yml` at the top of the project and the files in `docker/`.
Trying SightPress on your own computer needs no file from here: from 0.8, run `bin/sightpress serve`.

Windows: use Docker Desktop or WSL.

The decisions behind this folder are in the core repo, `docs/adr/0110-deployment-setups-and-layout.md`.
