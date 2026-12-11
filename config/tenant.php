<?php

declare(strict_types=1);

/*
 * Tenant configuration: where the site registry lives and where site files are stored.
 *
 * Core's kernel reads it on every start. The site registry is a config file (config/sites.php, see ADR-0002), so no
 * database server is needed. Only `bin/sightpress site:*` commands write it.
 *
 * Every key is optional. Others: `cache_dir` (default var/cache/<APP_ENV>), `log.path` (default
 * var/log/<APP_ENV>.log; a stream such as php://stderr also works) and `log.level` (default notice).
 */

$projectDir = dirname(__DIR__);

// The web server's request body limit, which PHP can't read. In the docker compose setup nginx gets it from the same
// .env values as PHP (docker/limits.sh): the larger of UPLOAD_MAX_SIZE + 1M and INPUT_MAX_SIZE. Elsewhere, write
// your web server's limit instead, for example '65M' (nginx client_max_body_size, Apache LimitRequestBody).
$megabytes = static function (string $name, int $default): int {
    $value = getenv($name);
    if (!is_string($value) || preg_match('/^(\d+)([MmGg])$/', $value, $size) !== 1) {
        return $default;
    }

    return strtoupper($size[2]) === 'G' ? (int) $size[1] * 1024 : (int) $size[1];
};
$bodyLimit = max($megabytes('UPLOAD_MAX_SIZE', 64) + 1, $megabytes('INPUT_MAX_SIZE', 8)) . 'M';

return [
    'registry' => [
        'path' => $projectDir . '/config/sites.php',
    ],
    'sites_dir' => $projectDir . '/sites',
    'admin' => [
        'default_locale' => 'en-GB',
    ],
    'timezone' => 'UTC',
    // Sign-ins (sessions): where they are kept. 'database' (each site's own database, so any number of web servers
    // share them), 'redis' (needs PHP's redis extension and SESSION_REDIS_DSN, for example redis://redis:6379),
    // 'files' (in `path`, one web server only) or a class of yours implementing SightPress\Core\Http\Session\SessionStore.
    // Changing it signs everyone out once. `idle_timeout`: seconds without a request before someone is signed out.
    // `bin/sightpress system:check` says where they are kept and whether Redis answers.
    'session' => [
        'store' => is_string(getenv('SESSION_STORE')) && getenv('SESSION_STORE') !== '' ? getenv('SESSION_STORE') : 'database',
        'idle_timeout' => 7200,
    ],
    // Page and read caches (SightPress 0.7): public pages are kept ready after their first visit and update by
    // themselves the moment anything they show changes. `store` follows `session.store` unless given: 'files' (this
    // web server only), 'database' (pages in files on each server, what changed in each site's database, so every
    // server sees it) or 'redis' (CACHE_REDIS_DSN, else SESSION_REDIS_DSN). `ttl`: seconds a page is kept at most
    // (60 to 45000, default 3600). `shared_max_age`: seconds a CDN in front of your sites may keep a page (0 to 3600,
    // default 0 = none). `bin/sightpress site:cache:clear <site>` clears one site's caches. For example:
    // 'cache' => ['enabled' => true, 'store' => 'redis', 'ttl' => 3600, 'shared_max_age' => 60],
    // Personal data. `erasure_grace_days`: days before a deleted account is erased, cancelled by signing in (default
    // 7). `retention`: for each kind, how long it is kept by default and the shortest and longest a site's admins may
    // choose under Site settings → Privacy; you can only narrow what SightPress allows. Kinds: audit_months,
    // unverified_days, invitation_days, code_days, sms_days, assistant_months. For example:
    // 'privacy' => ['erasure_grace_days' => 14, 'retention' => ['audit_months' => ['default' => 24, 'min' => 12, 'max' => 84]]],
    'privacy' => [],
    // Optional modules ("features"). Each site's admins turn them on or off on the Features screen, or with
    // `bin/sightpress site:module:enable|disable`. `defaults` replaces a module's own default for new sites (existing
    // sites keep their choice); `locked` turns a module on (true) or off (false) for every site, and the sites' admins
    // see "Set by your organisation". Unknown module ids stop SightPress from starting. For example:
    // 'modules' => ['defaults' => ['analytics' => false], 'locked' => ['assistant' => false]],
    'modules' => [
        'defaults' => [],
        'locked' => [],
    ],
    // Themes installed with Composer (`composer require vendor/some-theme`, then `bin/sightpress cache:clear`).
    // `allowed` lists the theme ids sites may use (null = every installed theme); `default` is the theme of new sites
    // and must be allowed. `bin/sightpress theme:list` shows them and the sites that use each; a site's admins choose
    // its theme, or `bin/sightpress site:theme:apply <site> <theme>`. For example:
    // 'themes' => ['allowed' => ['default', 'acme-harbour'], 'default' => 'acme-harbour'],
    'themes' => [
        'allowed' => null,
        'default' => 'default',
    ],
    // Uploads: `bin/sightpress system:check` compares this with PHP's limits and the site's (see .env.example).
    // Large files wait in `temp_path` while their parts arrive (never under public/; several web servers must share
    // it), up to `max_chunked_bytes`. Uncomment to change them:
    'uploads' => [
        'proxy_body_limit' => $bodyLimit,
        // 'temp_path' => 'var/uploads',
        // 'max_chunked_bytes' => '5G',
    ],
    // The largest file of each kind for every site, and under `max` the most a site's own limit can be
    // (`bin/sightpress site:media:limits <site> --audio=500M`). Without `max`, a site can only go lower. For example:
    // 'media' => ['limits' => ['image' => '20M', 'document' => '50M', 'max' => ['audio' => '500M', 'video' => '2G']]],
    'media' => [
        'limits' => [],
    ],
    // Keep every site on your organisation's domain and every account on its email addresses ('any' = no limit).
    // `domain_policy`: sites must use example.org or a name under it. `email_policy`: only addresses at exactly these
    // domains can be invited, sign up or change to a new address. `domain_registration`: on members-only sites,
    // people at these domains ('on' = those of email_policy, or ['domains' => [...]] among them) may make their own
    // account even when the site's sign-up is off; each site can turn it off. Making a policy stricter removes
    // nothing: `bin/sightpress system:check` lists what is outside it. For example:
    // 'domain_policy' => ['subdomain_of' => 'example.org'],
    // 'email_policy' => ['domains' => ['example.org']],
    // 'domain_registration' => 'on',
    'domain_policy' => 'any',
    'email_policy' => 'any',
    'domain_registration' => 'off',
    // Text messages (SMS): off on every site until you set up a provider (`bin/sightpress site:sms:set <site> …`, key
    // from standard input) and turn them on (`site:sms:enable <site>`). Or give every site a default provider here,
    // with its key in the SMS_API_KEY environment variable. The budget is message parts per site and month (0 = no
    // limit), of which `reserved_for_codes` are kept for security codes; `countries` null = the country of each
    // site's main language. `daily_cap` (SightPress 0.7): message parts a site may send each day (default 200, 0 = no
    // cap); once reached, nothing more is sent until midnight UTC and the site's admins get an email (a site can have
    // its own: `site:sms:set <site> --daily-cap=500`). For example:
    // 'sms' => ['provider' => 'twilio', 'account' => 'AC…', 'sender' => 'Riverside', 'monthly_budget' => 1000, 'countries' => ['GB', 'IE']],
    'sms' => [
        'site_providers' => false,
        'require_for_existing' => false,
    ],
    // The load balancers, reverse proxies or CDNs in front of SightPress, by address or range (SightPress 0.7). Only
    // from these are the Forwarded, X-Forwarded-For, -Proto and -Host headers believed, so each visitor's own address
    // counts for rate limits and analytics, and HTTPS ended at the proxy still gives https:// links. Empty: none (the
    // docker compose setup needs none: nginx gives PHP the visitor's address). `bin/sightpress system:check` warns
    // when requests come through a proxy that isn't listed. For example:
    // 'trusted_proxies' => ['10.0.0.0/8', '2001:db8::/32'],
    // Two-step confirmation: a code by text before important changes. 'optional' (each site's admins choose, on
    // Site settings → Security), 'required' (every site with text messages) or 'off' (no site).
    'two_step' => 'optional',
];
