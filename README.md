# Province Configuration Service — REG-001 Fix

**Goal:** Restore near real-time freshness for the Province list while retaining caching benefits.

## Regression Summary
- **ID:** REG-001
- **Component:** Province configuration service (Django)
- **Impact:** Newly created/updated/deleted provinces were invisible for up to 1 hour due to cached `get_all_provinces()` with no invalidation.
- **Root Cause:** Cache decorator populated key `provinces` (TTL 3600s) but never invalidated on Province mutations.
- **Fix:** Add signals to delete cache key on `post_save`/`post_delete`; keep caching decorator for reads.

## Architecture
- **Framework:** Django 4.2 (SQLite)
- **Caching:** Django `LocMemCache`
- **Decorator:** `regions.decorators.my_model_cache(key='provinces', timeout=3600)`
  - On miss: query DB, serialize to list of `{id, name}`, store with TTL.
  - On hit: return cached data.
- **Invalidation:** `regions/signals.py` listens to `Province` `post_save` & `post_delete` → `cache.delete('provinces')`.
- **API:** Plain Django JSON endpoints
  - `GET /provinces/` — list (cached)
  - `POST /provinces/` — create `{name}`
  - `PUT /provinces/<id>/` — update `{name}`
  - `DELETE /provinces/<id>/` — delete

## Quickstart (Bash)
```bash
bash setup.sh      # install deps, run migrations
bash run.sh        # starts server on PORT (default 8000)
bash test.sh       # unit + integration (create/update/delete flow)
```

## Quickstart (PowerShell)
```powershell
./setup.ps1        # install deps, run migrations
$env:PORT=8000; ./run.ps1
./test.ps1         # unit + integration
```

> **Port:** Override with `export PORT=9000` (Bash) or `$env:PORT=9000` (PowerShell).

## Docker
```bash
docker build -t provinces .
docker run --rm provinces   # runs unit + integration tests
```

## Integration Flow (what `test.sh` / `test.ps1` verify)
1. `GET /provinces/` — empty list
2. `POST /provinces/ {"name": "Testland"}` — returns `201` with `id`
3. `GET /provinces/` — contains `Testland`
4. `PUT /provinces/<id>/ {"name": "Testlandia"}` — returns updated name
5. `GET /provinces/` — contains `Testlandia`, not `Testland`
6. `DELETE /provinces/<id>/`
7. `GET /provinces/` — no `Testlandia`

Freshness is guaranteed because signals clear the cache after each mutation; the next read repopulates it immediately.

## Files of Interest
- `provinces_project/regions/decorators.py` — `my_model_cache`
- `provinces_project/regions/services.py` — `get_all_provinces`
- `provinces_project/regions/signals.py` — cache invalidation
- `provinces_project/regions/views.py` — REST endpoints
- `provinces_project/regions/tests.py` — unit tests for cache & invalidation

## Notes
- Uses SQLite for simplicity; no external services required.
- Scripts are idempotent; safe to re-run.
- `setup.sh` / `setup.ps1` upgrade `pip` and install requirements.
- `test` scripts rely on `requests` if available; otherwise fall back to Python stdlib HTTP.

## Acceptance Checklist
- [x] Django project runnable
- [x] Province model
- [x] Caching decorator
- [x] Invalidation on create/update/delete
- [x] Unit + integration tests
- [x] Bash/PowerShell scripts
- [x] Dockerfile
- [x] README
