# Province caching regression demo

This repository demonstrates a fix for REG-001: provinces list being stale because a cache decorator stored results but did not invalidate when Provinces were created/updated/deleted. The solution keeps caching for performance, and uses signals to invalidate the `provinces` cache key when mutations occur.

## Root cause
Introducing `@my_model_cache(key='provinces', timeout=3600)` caused the list to be cached for up to 1 hour — but there was no invalidation on create/update/delete so the frontend saw stale data.

## Fix summary
- A cache decorator `regions.utils.my_model_cache` caches DB results under key `provinces`.
- Signal handlers (`regions.signals`) listen to `post_save` and `post_delete` on `Province` and call `cache.delete('provinces')` so the next read fetches fresh data.
- `get_all_provinces()` in `regions.services` uses the decorator and returns list of dicts `[{id, name}]`.
- Minimal REST endpoints are available under `/provinces/` for GET/POST and `/provinces/<id>/` for GET/PUT/DELETE.

## Quick start (bash)

1. Setup (idempotent):
```
bash setup.sh
```
2. Start server (default port 8000):
```
export PORT=8000
bash run.sh
```
3. Run tests (unit + integration):
```
bash test.sh
```

## Quick start (PowerShell)

1. Setup:
```
.\setup.ps1
```
2. Run server (foreground):
```
$env:PORT = 8000
.\run.ps1
```
3. Tests:
```
.\test.ps1
```

## Docker

Build and run:
```
docker build -t provinces .
docker run --rm -e PORT=8000 -p 8000:8000 provinces
```

## How the decorator behaves
- On cache miss: it invokes the wrapped function (e.g. DB query), and stores a serializable list of dicts under `provinces` with TTL.
- On cache hit: returns the cached data immediately.
- Exceptions are propagated, not swallowed.

## Tests included
- Unit tests (`regions.tests.ProvinceCacheTests`) validate cache population and invalidation on create/update/delete.
- Shell/PowerShell integration scripts `test.sh` and `test.ps1` perform end-to-end HTTP checks (create, update, delete) and will fail (non-zero exit) upon mismatch.

## Notes
- Storage is SQLite and cache uses Django's `LocMemCache` for simplicity. This mirrors the production issue while keeping the project runnable.
- The `provinces` cache key is deleted on any Province mutation, ensuring near real-time consistency while keeping cached reads when there are no changes.
