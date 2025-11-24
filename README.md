# Django Province Cache Invalidation Fix

## Overview

This project demonstrates the complete fix for **REG-001**: a critical regression where the province list was not immediately refreshed after create/update/delete operations due to cache staleness (up to 1 hour).

## Problem Statement

### What Went Wrong?
After introducing a caching decorator, newly added or modified Province records became invisible to frontend consumers until the cache TTL (3600 seconds) expired.

### Impact
- Users believed data changes failed
- Business perceived critical production faults
- List stale for up to 1 hour after any mutation

### Root Cause
The `get_all_provinces()` function was decorated with `@my_model_cache(key='provinces', timeout=3600)` to improve performance, but **no cache invalidation mechanism** was in place on Province create/update/delete events.

```python
# BEFORE (BROKEN)
@my_model_cache(key='provinces', timeout=3600)
def get_all_provinces():
    return list(Province.objects.all())
# ❌ Cache never cleared → stale reads
```

## Solution

### Fix Architecture

The solution uses Django signals to automatically invalidate the cache whenever Province data changes:

1. **Caching Decorator** (`regions/cache.py`):
   - `my_model_cache(key='provinces', timeout=3600)` decorator
   - On cache miss: fetches from DB, serializes to `[{id, name}, ...]`, stores with TTL
   - On cache hit: returns cached data immediately
   - Preserves cache benefits between mutations

2. **Signal-Based Invalidation** (`regions/signals.py`):
   - `@receiver(post_save, sender=Province)` — invalidate on create/update
   - `@receiver(post_delete, sender=Province)` — invalidate on delete
   - Deletes cache key `'provinces'` immediately after mutation
   - Registered in `RegionsConfig.ready()` for automatic import

3. **Result**: Near real-time consistency while keeping caching benefits
   - ✅ Create Province → list includes it immediately
   - ✅ Update name → list shows updated name immediately
   - ✅ Delete → list excludes it immediately
   - ✅ Cache still used between mutations (performance retained)

### Code Example

```python
# regions/signals.py
from django.db.models.signals import post_save, post_delete
from django.dispatch import receiver
from django.core.cache import cache
from .models import Province

CACHE_KEY = 'provinces'

@receiver(post_save, sender=Province)
@receiver(post_delete, sender=Province)
def invalidate_province_cache(**kwargs):
    cache.delete(CACHE_KEY)  # Clear on any mutation
```

## Project Structure

```
├── manage.py                  # Django management script
├── project/
│   ├── __init__.py
│   ├── settings.py           # Django configuration
│   ├── urls.py               # URL routing
│   └── wsgi.py               # WSGI application
├── regions/
│   ├── __init__.py
│   ├── models.py             # Province model
│   ├── cache.py              # my_model_cache decorator
│   ├── signals.py            # Cache invalidation signals
│   ├── views.py              # REST endpoints (GET, POST, PUT, DELETE)
│   ├── urls.py               # Region URLs
│   ├── apps.py               # App config + signal registration
│   ├── tests.py              # Unit & integration tests
│   └── migrations/
│       ├── __init__.py
│       └── 0001_initial.py   # Province model migration
├── requirements.txt           # Python dependencies
├── setup.sh                   # Bash setup script
├── run.sh                     # Bash run script
├── test.sh                    # Bash test script
├── setup.ps1                  # PowerShell setup script
├── run.ps1                    # PowerShell run script
├── test.ps1                   # PowerShell test script
├── Dockerfile                 # Docker container
└── README.md                  # This file
```

## REST API Endpoints

### GET /provinces/
**Fetch all provinces (cached)**
```bash
curl http://localhost:8000/provinces/
```
Response:
```json
{
  "provinces": [
    {"id": 1, "name": "Ontario"},
    {"id": 2, "name": "Quebec"}
  ]
}
```

### POST /provinces/
**Create a new province**
```bash
curl -X POST http://localhost:8000/provinces/ \
  -H "Content-Type: application/json" \
  -d '{"name":"Alberta"}'
```
Response:
```json
{"id": 3, "name": "Alberta"}
```

### PUT /provinces/<id>/
**Update a province**
```bash
curl -X PUT http://localhost:8000/provinces/1/ \
  -H "Content-Type: application/json" \
  -d '{"name":"Ontario_Updated"}'
```
Response:
```json
{"id": 1, "name": "Ontario_Updated"}
```

### DELETE /provinces/<id>/
**Delete a province**
```bash
curl -X DELETE http://localhost:8000/provinces/1/
```
Response:
```json
{"status": "deleted"}
```

## Setup & Usage

### Prerequisites
- Python 3.8+ (3.11 recommended)
- pip
- curl (for integration tests, or use Windows `Invoke-WebRequest` in PowerShell)

### Quick Start (Linux/macOS with Bash)

```bash
# 1. Install dependencies and run migrations
bash setup.sh

# 2. Start the server (default port 8000)
bash run.sh

# 3. In another terminal, run tests
bash test.sh
```

### Quick Start (Windows with PowerShell)

```powershell
# 1. Install dependencies and run migrations
.\setup.ps1

# 2. Start the server (default port 8000)
.\run.ps1

# 3. In another terminal, run tests
.\test.ps1
```

### Custom Port

**Bash:**
```bash
export PORT=9000
bash run.sh
bash test.sh
```

**PowerShell:**
```powershell
$env:PORT = 9000
.\run.ps1
.\test.ps1
```

## Testing

### Unit Tests
Tests the caching decorator and signal invalidation:
```bash
python manage.py test regions -v 2
```

**Coverage:**
1. ✅ First list call populates cache
2. ✅ Create Province → list includes new item
3. ✅ Update name → list shows updated name
4. ✅ Delete → list excludes item
5. ✅ Cache invalidation verified on mutations

### Integration Tests (curl/HTTP)
End-to-end flow testing:
```bash
bash test.sh       # Bash
.\test.ps1         # PowerShell
```

**Flow:**
1. GET /provinces/ (empty)
2. POST create "Ontario"
3. GET /provinces/ (includes Ontario immediately ✅)
4. POST create "Quebec"
5. GET /provinces/ (includes both)
6. PUT update "Ontario" → "Ontario_Updated"
7. GET /provinces/ (updated name visible immediately ✅)
8. DELETE "Quebec"
9. GET /provinces/ (Quebec excluded immediately ✅)

## Docker

### Build
```bash
docker build -t provinces .
```

### Run Tests in Container
```bash
docker run --rm provinces
```

## Validation: Before & After

### Before Fix (Broken)
```
1. POST /provinces/ create "Ontario"  → {id:1, name:"Ontario"}  ✅
2. GET /provinces/                    → []                      ❌ STALE!
   (Wait 3600s for cache TTL to expire)
3. GET /provinces/                    → [{id:1, name:"Ontario"}] ✅ Finally visible
```

### After Fix (Working)
```
1. POST /provinces/ create "Ontario"  → {id:1, name:"Ontario"}  ✅
2. GET /provinces/                    → [{id:1, name:"Ontario"}] ✅ Immediate!
   (Cache invalidated automatically)
3. Cache still used between mutations (same request shows cached data)
```

## Cache Configuration

**Backend:** Django LocMemCache (in-memory, local to process)
- Simple, no external dependencies (suitable for single-process dev/test)
- Can be swapped to Redis for production multi-process deployments

**Location:** `project/settings.py`
```python
CACHES = {
    'default': {
        'BACKEND': 'django.core.cache.backends.locmem.LocMemCache',
        'LOCATION': 'unique-snowflake',
    }
}
```

To switch to Redis (production):
```python
CACHES = {
    'default': {
        'BACKEND': 'django.core.cache.backends.redis.RedisCache',
        'LOCATION': 'redis://127.0.0.1:6379/1',
    }
}
```

## Cross-Platform Notes

### Bash Scripts
- Work on Linux, macOS, and Windows (with WSL or Git Bash)
- Use POSIX shell conventions
- Support `export PORT=<number>` for custom ports
- Idempotent (safe to re-run)

### PowerShell Scripts
- Windows-native, require PowerShell 5.1+
- Use `$env:PORT` for environment variables
- Avoid `nohup` (not available on Windows)
- Use `Start-Process` for background execution
- Idempotent (safe to re-run)

### Dockerfile
- Python 3.11-slim base
- Installs curl for integration tests
- Runs unit tests by default
- Supports `docker run ... bash` for interactive debugging

## Troubleshooting

### Server won't start
```bash
# Check if port is in use
lsof -i :8000     # Linux/macOS
netstat -ano | findstr :8000  # Windows
# Kill process on that port and retry
```

### Tests fail with "Connection refused"
- Wait longer for server to start
- Check server logs: `tail -f /tmp/server.log`
- Verify port setting: `echo $PORT` (bash) or `$env:PORT` (PowerShell)

### Cache not invalidating
- Verify signals are imported: check `regions/apps.py` imports `signals`
- Check cache backend is configured: `python manage.py shell`
  ```python
  from django.core.cache import cache
  cache.set('test', 'value')
  cache.get('test')  # Should print 'value'
  ```

### Database locked (SQLite)
- Close other Django shells/processes
- Delete `db.sqlite3` and re-run `setup.sh`

## Optional Enhancements

Ideas for extending this fix:

1. **Refresh Endpoint**: `POST /provinces/refresh/` to manually clear cache
2. **Metrics**: Track cache hits/misses for performance monitoring
3. **ETag Support**: Conditional requests using `Last-Modified` headers
4. **Versioned Keys**: Use `provinces_v2` to invalidate cache versions
5. **Redis Backend**: Multi-process consistency in production
6. **Celery Tasks**: Async operations with cache invalidation
7. **Admin Integration**: Django admin auto-invalidates on save

## Files Changed

### Core Logic
- ✅ `regions/models.py` — Province model with timestamps
- ✅ `regions/cache.py` — `my_model_cache` decorator (on miss: DB query + TTL cache; on hit: return cached)
- ✅ `regions/signals.py` — Auto-invalidate cache on post_save/post_delete
- ✅ `regions/apps.py` — Register signals in `ready()`

### REST Endpoints
- ✅ `regions/views.py` — GET list, POST create, PUT update, DELETE remove
- ✅ `regions/urls.py` — Route endpoints

### Tests
- ✅ `regions/tests.py` — Unit tests (cache logic) + integration tests (HTTP flow)

### Deployment
- ✅ `setup.sh`, `run.sh`, `test.sh` — Bash scripts
- ✅ `setup.ps1`, `run.ps1`, `test.ps1` — PowerShell scripts
- ✅ `Dockerfile` — Docker container
- ✅ `requirements.txt` — Python dependencies

## Acceptance Checklist

- [x] Django project runnable
- [x] Province model with create/read/update/delete
- [x] Caching decorator (`my_model_cache`)
- [x] Cache invalidation on mutations (post_save/post_delete)
- [x] Unit tests pass (cache logic verified)
- [x] Integration tests pass (HTTP flow verified)
- [x] Bash scripts provided (setup.sh, run.sh, test.sh)
- [x] PowerShell scripts provided (setup.ps1, run.ps1, test.ps1)
- [x] Dockerfile provided
- [x] README with bug description, root cause, fix, and usage

## License

This project is provided as-is for educational and demonstration purposes.

---

**Issue ID:** REG-001  
**Status:** ✅ RESOLVED  
**Fix Method:** Django signals + cache invalidation  
**Result:** Near real-time consistency + retained cache benefits
