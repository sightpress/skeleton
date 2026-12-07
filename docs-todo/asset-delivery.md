# Asset delivery (web server)

## What it does

The skeleton's nginx (`docker/nginx/default.conf.template`) sends text compressed and lets browsers and CDNs keep
files that never change. Together with SightPress's own headers on `/assets/…` (core ADR-0100) a repeat visit fetches
no stylesheet, script or font until the next update.

## Who uses it

Operators, and anyone copying the nginx config to a server. No SightPress permissions are involved.

## What the config does

- **gzip** for every text response (HTML from PHP, CSS, JavaScript, JSON, XML, SVG, Markdown, plain text), from
  1 KB up, with `Vary: Accept-Encoding`. Pictures, woff2 fonts and video are compressed already and left alone.
- **Brotli** is a commented block: the official nginx image doesn't include `ngx_brotli`. With an nginx that has it
  (built with it, or a distribution package such as Debian's `libnginx-mod-http-brotli-filter` and
  `libnginx-mod-http-brotli-static`), add the `load_module` lines to `nginx.conf` and uncomment the block. Check with
  `curl -sI -H 'Accept-Encoding: br' http://localhost:8080/ | grep -i content-encoding`.
- **Published theme files** (`/themes/<theme>/<version>/assets-<checksum>/…`, written by `theme:publish-assets`):
  `Cache-Control: public, max-age=31536000, immutable`, and `Access-Control-Allow-Origin: *` on fonts so a CDN can
  serve them.
- **Other files in `public/`**: a year when the address has `?v=`, otherwise five minutes.
- `/assets/…` (theme, admin panel and module files) goes to PHP, which sends the same headers itself.

Checks: `curl -sI -H 'Accept-Encoding: gzip' http://localhost:8080/assets/css/site.css?v=… | grep -i -e cache-control
-e content-encoding`. Core's accessibility workflow runs Lighthouse on a demo site served through this config
(`tests/A11y/asset-delivery.spec.ts` in core).

## Other web servers

Apache: `mod_deflate` (`AddOutputFilterByType DEFLATE text/html text/css text/javascript application/javascript
application/json image/svg+xml …`) and `mod_brotli` the same way; `mod_headers` for the year-long `Cache-Control` on
`/themes/*/assets-*/`. Caddy and FrankenPHP: `encode zstd gzip` (Brotli only through a plugin).
