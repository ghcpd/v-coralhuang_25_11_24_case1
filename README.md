# Province List Cache Fix Demo

This small Django project demonstrates a fix for a caching regression where
`get_all_provinces()` was cached without invalidation, leading to stale results
for up to 3600 seconds (1 hour).

Root cause
## Root cause
- The decorated `get_all_provinces()` was cached with the key `provinces`, but
  no invalidation was performed on Province create/update/delete events.
Fix implemented
## Fix implemented
- Implemented `my_model_cache(key, timeout)` in `regions/cache_utils.py`.
- Applied the decorator to `get_all_provinces` in `regions/services.py`.
- Added `post_save` and `post_delete` signals in `regions/signals.py` to delete
  the `provinces` key when a Province is created/updated/deleted.
Files added
## Files of interest
- `provinces_project/` – Django project settings and bootstrapping
- `regions/` – Django app containing models, views, cache utilities, and tests
  - `models.py` – `Province` model
  - `cache_utils.py` – `my_model_cache` decorator
  - `services.py` – `get_all_provinces()` decorated by cache
  - `signals.py` – cache invalidation on model changes
  - `views.py`, `urls.py` – REST endpoints
  - `tests.py` – unit tests for caching + invalidation
- `requirements.txt` – dependencies
- `setup.sh` / `setup.ps1` – install deps and run migrations
- `run.sh` / `run.ps1` – run the Django development server
- `test.sh` / `test.ps1` – integration tests that exercise REST CRUD flow
- `Dockerfile` – simple container definition for running the app
Usage
## How to run (Linux/macOS)
```bash
bash setup.sh
export PORT=8000
bash run.sh
bash test.sh
```
```bash
## How to run (Windows PowerShell)
```powershell
.
$env:PORT = 8000
.
\setup.ps1
.
.\run.ps1
.
.\test.ps1
```
bash run.sh
## Notes & Next steps
- LocMemCache is used by default for simplicity; in production, use a shared
  cache (Redis) so invalidation works across processes.
- The decorator caches serialized lists of provinces (list of dicts with
  `id` and `name`) so the frontend can use them directly.
- For advanced cache strategies consider versioned keys, per-entity keys,
  or expiration policies for partial invalidation.
```
## Docker
Build image:
```bash
docker build -t provinces .
```
Run:
```bash
docker run --rm -e PORT=8000 -p 8000:8000 provinces
```

## Summary
This repository demonstrates adding cache invalidation to `get_all_provinces()`
so that created/updated/deleted provinces are visible immediately while still
benefitting from caching between mutations.

Enjoy! If you'd like, I can add Redis + docker-compose for a more production-like
setup.
.\























Enjoy!  view/consumer to use the cached list safely.- The decorator returns raw serializable objects (list/dict), enabling any  per-province keys or versioned keys can be used.- The cache key used is a single key `provinces`. For more advanced invalidation,Design notes- Integration tests perform HTTP calls to ensure the list reflects changes immediately.- Unit tests make sure the decorator works and that cache is invalidated on create/update/delete.Testing (what's covered)```docker run --rm -e PORT=8000 -p 8000:8000 provincesdocker build -t provinces .```bashDocker```.\	est.ps1.\
un.ps1equirements.txt: pip install -r requirements.txt