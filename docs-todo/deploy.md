# Running SightPress on a server

Notes for the deployment section of the docs (*Run SightPress on a server*). Who it's for: operators, the people who
install and run SightPress. Decisions: core ADR-0110. Files: `deploy/`, `docker/`, `docker-compose.prod.yml`
(placeholders until the guides below are written).

Pages to write, each ending with `bin/sightpress system:check` green, and each naming which session store to use:

- *Choose where to run SightPress*: laptop, one server, Docker Compose, several servers; what each costs and who it
  suits. Windows through Docker Desktop or WSL. Non-dev how-to: `choose-where-to-run-sightpress.md`.
- *Try it on your computer*: `bin/sightpress serve` and SQLite, not for production.
- *One server*: nginx + PHP-FPM + the systemd timer (Apache and Caddy files mentioned). Non-dev how-to:
  `put-sightpress-on-a-server.md`, copy-paste only.
- *Docker Compose*: `docker-compose.prod.yml`, building and updating the image.
- *Several servers*: shared store, cloud storage, trusted proxies, the health check behind the load balancer, one
  scheduler.
- *Set upload and input limits*: `.env`, then `system:check --recommend --format=…` and `--probe-url`.
- *Use a managed database*, *Move a website*, *Deploy with GitHub Actions* (an example), *Server logs and privacy*
  (access log 14 days, IP masking), *Security duties*.

The commands in these pages are the ones CI runs: keep them in fenced blocks marked for extraction, and change the
guide and its CI job together.
