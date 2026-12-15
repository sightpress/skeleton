# Changelog

## [0.7.1](https://github.com/sightpress/skeleton/compare/0.7.0...0.7.1) (2026-12-13)


### Bug fixes

* published theme files get the same headers and file types as core (H-1.2) ([#51](https://github.com/sightpress/skeleton/issues/51)) ([631ed8f](https://github.com/sightpress/skeleton/commit/631ed8f5655eb35806bcfa70a2899912ad21ce8c))

## [0.7.0](https://github.com/sightpress/skeleton/compare/0.6.0...0.7.0) (2026-12-12)


### Performance

* gzip, Brotli block and long cache in nginx (H-2.8) ([#44](https://github.com/sightpress/skeleton/issues/44)) ([0e7aea1](https://github.com/sightpress/skeleton/commit/0e7aea17eef48f8d66584af5f24fe5a924cd4eff))


### Documentation

* name the page cache settings in config/tenant.php and .env.example (H-2.10) ([#46](https://github.com/sightpress/skeleton/issues/46)) ([263ab5f](https://github.com/sightpress/skeleton/commit/263ab5fbaf40afcd8a1f8f1501f2d490fcf647d5))


### Miscellaneous

* require core 0.7 (Q-5) ([#50](https://github.com/sightpress/skeleton/issues/50)) ([7ea9e04](https://github.com/sightpress/skeleton/commit/7ea9e04eff6a8c8f416b1a27dfd955bfc1482c1f))

## [0.6.0](https://github.com/sightpress/skeleton/compare/0.5.0...0.6.0) (2026-12-05)


### Features

* sign-ins in each site's database, optional Redis profile and a two-server check (H-9) ([#39](https://github.com/sightpress/skeleton/issues/39)) ([9cacc67](https://github.com/sightpress/skeleton/commit/9cacc67543fe732f072e63c2a443518e0ecb98ce))


### Miscellaneous

* require core 0.6 ([#43](https://github.com/sightpress/skeleton/issues/43)) ([576efc6](https://github.com/sightpress/skeleton/commit/576efc6002622f1c0b5aa4bca176924c4a06c2f2))

## [0.5.0](https://github.com/sightpress/skeleton/compare/0.4.0...0.5.0) (2026-11-27)


### Documentation

* document the sms and two_step tenant settings and SMS_API_KEY (N-2, N-6) ([#36](https://github.com/sightpress/skeleton/issues/36)) ([9e7988f](https://github.com/sightpress/skeleton/commit/9e7988fd73c5bf9919dbc00b6eb615d57f6850ec))
* show the tenant domain policy, email policy and domain registration settings in config/tenant.php (X-5, X-7) ([#34](https://github.com/sightpress/skeleton/issues/34)) ([4e8301e](https://github.com/sightpress/skeleton/commit/4e8301e5509da1974e46bf7fcbba022c4590e04c))


### Miscellaneous

* require core 0.5 ([#38](https://github.com/sightpress/skeleton/issues/38)) ([a733529](https://github.com/sightpress/skeleton/commit/a7335295434ee5d858976f1e0de41171f792d2b8))

## [0.4.0](https://github.com/sightpress/skeleton/compare/0.3.0...0.4.0) (2026-11-24)


### Features

* add the settings for large uploads sent in parts, and keep waiting files out of git (M-7) ([#31](https://github.com/sightpress/skeleton/issues/31)) ([7dcbdad](https://github.com/sightpress/skeleton/commit/7dcbdad30de6427e7cf787e99d025d068f0cfc89))
* add the themes section to config/tenant.php (T-1) ([#26](https://github.com/sightpress/skeleton/issues/26)) ([fd7b962](https://github.com/sightpress/skeleton/commit/fd7b962b2856d387048cba61159aac5717ef7db7))
* count uploads the web server refuses, and document per-site upload limits (M-5b) ([#29](https://github.com/sightpress/skeleton/issues/29)) ([7cc937a](https://github.com/sightpress/skeleton/commit/7cc937aebed77384cd7d76b01d3347b29bf8d7d4))
* include the S3 storage packages and let a CDN serve published theme fonts (M-1, M-2) ([#30](https://github.com/sightpress/skeleton/issues/30)) ([08b91a7](https://github.com/sightpress/skeleton/commit/08b91a73bb11b41f10f8322d977863eb75b43bd2))
* publish the installed themes' preview pages after composer install and update, for the admin theme picker (T-2) ([#28](https://github.com/sightpress/skeleton/issues/28)) ([e79fab8](https://github.com/sightpress/skeleton/commit/e79fab83204de2dcdd3bb37937fb095fde1e4bf2))


### Bug fixes

* install core 0.4, so a new project gets every M3 feature (Q-5) ([#33](https://github.com/sightpress/skeleton/issues/33)) ([627a4aa](https://github.com/sightpress/skeleton/commit/627a4aa3953a01de8ae647dfda6f90e321f4569f))

## [0.3.0](https://github.com/sightpress/skeleton/compare/0.2.0...0.3.0) (2026-11-19)


### Bug fixes

* install core 0.3, so a new project gets every M2 feature (Q-5) ([#24](https://github.com/sightpress/skeleton/issues/24)) ([d6e44d7](https://github.com/sightpress/skeleton/commit/d6e44d784476777e0d93baa66a320ce91ec7d785))
* set PHP's and nginx's upload limits together from .env, and show SightPress's own page when a request is too large (M-5) ([#21](https://github.com/sightpress/skeleton/issues/21)) ([866c783](https://github.com/sightpress/skeleton/commit/866c78363367797b50e2a46f84c6173939203f0a))

## [0.2.0](https://github.com/sightpress/skeleton/compare/0.1.0...0.2.0) (2026-11-19)


### Features

* run the scheduled jobs once a minute with a scheduler service, and document the crontab line for servers (P-3) ([#15](https://github.com/sightpress/skeleton/issues/15)) ([ba2b8ee](https://github.com/sightpress/skeleton/commit/ba2b8ee35ed81d06afe138ef6f8730fe15929f82))


### Documentation

* add a code of conduct and a contributing guide ([#20](https://github.com/sightpress/skeleton/issues/20)) ([738c014](https://github.com/sightpress/skeleton/commit/738c014cc3014deae3b0d7ad6957bb4b440e460b))
* show the modules defaults and locks in config/tenant.php (F-2) ([#18](https://github.com/sightpress/skeleton/issues/18)) ([57003ea](https://github.com/sightpress/skeleton/commit/57003ea0624fb247b4e16acf2ec1ef79c7a4e17d))

## 0.1.0 (2026-11-17)


### Features

* add the project skeleton and local environment (S-6) ([#3](https://github.com/sightpress/skeleton/issues/3)) ([82b8400](https://github.com/sightpress/skeleton/commit/82b8400742c7c1e01908aecee5db1b4054f0fee3))
* boot core's kernel from public/index.php (C-1.1) ([#9](https://github.com/sightpress/skeleton/issues/9)) ([efbe67b](https://github.com/sightpress/skeleton/commit/efbe67bcc66b4d5934ea368ee0553600f04c24ff))
* install core from Packagist, with the sibling checkouts as an opt-in for SightPress development (C-8.5) ([#14](https://github.com/sightpress/skeleton/issues/14)) ([4a5a84b](https://github.com/sightpress/skeleton/commit/4a5a84b6dbccf37a9fc666536cb628c3975e2383))
* keep the site registry in config/sites.php (ADR-0002) ([#8](https://github.com/sightpress/skeleton/issues/8)) ([32bdba6](https://github.com/sightpress/skeleton/commit/32bdba646a10951757de6edd398d9afce75040b2))
* run core's console from bin/sightpress (C-2.3) ([#11](https://github.com/sightpress/skeleton/issues/11)) ([1c3fdda](https://github.com/sightpress/skeleton/commit/1c3fddac19a8d64a9f6e949eace5355fb102e8e6))


### Documentation

* say what a new site starts with: starter pages, menus and icons (C-6 wiring) ([#13](https://github.com/sightpress/skeleton/issues/13)) ([a3f1228](https://github.com/sightpress/skeleton/commit/a3f1228ff61ebe45397465cd761990e7b054db1e))
