# Stage 4 ordinary API response times

On 10 December 2026 the local API workload met the NFR-01 two-second p95 target on two runs with PHP OPcache enabled. The initial uncached run missed it.

| PHP worker configuration | Measured HTTP 200 responses | Median | p95 | Maximum |
|---|---:|---:|---:|---:|
| [Default local CLI configuration](api-load-results.json) | 400/400 | 1,622.0 ms | 3,020.3 ms | 3,664.0 ms |
| [OPcache enabled, first run](api-load-opcache-1.json) | 400/400 | 315.5 ms | 574.4 ms | 676.7 ms |
| [OPcache enabled, repeat](api-load-opcache-2.json) | 400/400 | 315.3 ms | 586.4 ms | 788.4 ms |

**Conditions.** Windows workstation, PHP 8.4.28, MySQL 8.4.13 on loopback port 33319, and four independent PHP development-server processes. The disposable schema contained 200 accounts, 1,000 active listings and 10,000 expenses. Each run used 25 Farmer and 25 Service Provider sessions, one warm-up request per client and eight measured rounds of 50 concurrent requests. Timing was client-observed HTTP duration including queueing. The JSON files report nearest-rank percentiles and per-route timings. The workload covered profile, discovery, detail, favourites, own listings, available stock, expenses, harvests, offers and notifications. All requests were authenticated reads.

**Reproduction.** From the backend directory, use the [standalone PHP harness](../../../backend/tests/Performance/marketplace_load.php). Set `AV_LOAD_SCHEMA` to a fresh name matching `agrivision360_perf_YYYYMMDDHHMMSS` and run `php tests/Performance/marketplace_load.php seed` once. It copies table definitions from the disposable Stage 3 test schema. Start four servers with that new schema as their explicit database, testing environment, array cache/session drivers, and debug off. Use `php -S 127.0.0.1:PORT -t public public/index.php` for ports 18340–18343. Run the harness with `run` instead of `seed`. For the cached comparison add `-d zend_extension=php_opcache.dll -d opcache.enable_cli=1` before `-S` on each worker. Each invocation creates and revokes its own test tokens.

Only the temporary benchmark workers received the OPcache settings. The Pixel 8 dashboard-load check, low-end Android release pass, and final owner visual acceptance are still open. This benchmark does not measure write throughput or deployment-network latency.
