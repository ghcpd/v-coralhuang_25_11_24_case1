# Implementation Summary: Django Cache Invalidation Fix (REG-001)

## Issue ID: REG-001
**Status:** ✅ RESOLVED  
**Severity:** High  
**Category:** Regression - Province list not refreshed after create/update due to stale cache

---

## Problem Summary

### What Was Broken
After introducing `@my_model_cache(key='provinces', timeout=3600)` decorator, newly created or modified Province records remained invisible to the API consumer for up to **3600 seconds** (1 hour).

### User Impact
- Fresh Province creates/updates were not reflected in the GET /provinces/ list
- Users believed data changes failed
- Business perceived production fault
- Workaround required: manual cache key deletion every time

### Root Cause
The caching decorator had **no invalidation mechanism**. When a Province was created, updated, or deleted, the cache key `'provinces'` was never cleared, so subsequent GET requests returned stale data until the TTL expired naturally.

---

## Solution Architecture

### Core Components

#### 1. **Caching Decorator** (`regions/cache.py`)
```python
@my_model_cache(key='provinces', timeout=3600)
def get_all_provinces():
    return [{id, name}, ...]
```
- **On Cache Miss**: Queries database, serializes results, stores with 3600s TTL
- **On Cache Hit**: Returns cached list immediately
- **Performance**: Near-zero latency for repeated requests between mutations

#### 2. **Signal-Based Invalidation** (`regions/signals.py`)
```python
@receiver(post_save, sender=Province)
@receiver(post_delete, sender=Province)
def invalidate_province_cache(**kwargs):
    cache.delete('provinces')
```
- **Trigger**: Django signals on create, update, or delete
- **Action**: Immediately deletes cache key
- **Effect**: Next GET request will query fresh from DB

#### 3. **App Configuration** (`regions/apps.py`)
```python
def ready(self):
    import regions.signals  # Registers receivers
```
- Ensures signals are imported when Django app is ready
- Critical for activation of cache invalidation

---

## Files Implemented

### Django Project Structure
```
├── manage.py                      (Django CLI)
├── project/
│   ├── __init__.py
│   ├── settings.py               (Django config, cache backend)
│   ├── urls.py                   (Main URL router)
│   └── wsgi.py                   (WSGI app)
├── regions/
│   ├── __init__.py
│   ├── apps.py                   (Config + signal registration) ✅ NEW
│   ├── models.py                 (Province model) ✅ NEW
│   ├── cache.py                  (my_model_cache decorator) ✅ NEW
│   ├── signals.py                (Invalidation handlers) ✅ NEW
│   ├── views.py                  (REST endpoints: GET, POST, PUT, DELETE) ✅ NEW
│   ├── urls.py                   (Route config) ✅ NEW
│   ├── tests.py                  (Unit + integration tests) ✅ NEW
│   └── migrations/
│       ├── __init__.py
│       └── 0001_initial.py       (Province model migration) ✅ NEW
├── requirements.txt              (Django 4.2.7) ✅ NEW
└── Documentation
    ├── README.md                 (Comprehensive guide) ✅ NEW
    └── Dockerfile                (Docker image) ✅ NEW
```

### Scripts

#### Bash Scripts (Linux/macOS)
- **setup.sh** — Install deps, run migrations (idempotent)
- **run.sh** — Start dev server (supports PORT env var)
- **test.sh** — Unit tests + integration tests (curl-based)

#### PowerShell Scripts (Windows)
- **setup.ps1** — Install deps, run migrations (idempotent)
- **run.ps1** — Start dev server (supports $env:PORT)
- **test.ps1** — Unit tests + integration tests (Invoke-WebRequest-based)

#### Docker
- **Dockerfile** — Python 3.11-slim with all deps, runs unit tests by default

---

## Key Features Implemented

### ✅ Cache Decorator
- Custom `my_model_cache(key, timeout)` decorator
- Query DB on miss → serialize to `[{id, name}, ...]` → store with TTL
- Return cached data on hit
- Preserves cache benefits between mutations
- **No exception swallowing** — errors propagate naturally

### ✅ Signal-Based Invalidation
- `post_save` receiver deletes cache on create/update
- `post_delete` receiver deletes cache on delete
- Automatic registration in `RegionsConfig.ready()`
- Immediate cache invalidation (no TTL wait)

### ✅ REST Endpoints
| Method | Endpoint | Purpose |
|--------|----------|---------|
| GET | `/provinces/` | List all provinces (cached) |
| POST | `/provinces/` | Create new province (invalidates cache) |
| PUT | `/provinces/<id>/` | Update province name (invalidates cache) |
| DELETE | `/provinces/<id>/` | Delete province (invalidates cache) |

All endpoints return JSON with proper HTTP status codes.

### ✅ Django ORM Model
```python
class Province(models.Model):
    name = models.CharField(max_length=255, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
```
- Unique constraint on name
- Automatic timestamp tracking
- Ordered by name by default

### ✅ Comprehensive Testing

#### Unit Tests (Django test framework)
1. Province model CRUD operations
2. Cache population on first call
3. Cache invalidation on create
4. Cache invalidation on update
5. Cache invalidation on delete
6. Cache hit verification (same object reference)

#### Integration Tests (HTTP-based)
1. GET empty list initially
2. POST create province
3. GET immediately includes new item (cache invalidation proven)
4. POST create second province
5. GET includes both items
6. PUT update first province
7. GET shows updated name immediately
8. DELETE second province
9. GET excludes deleted item immediately

All integration tests can run on bash or PowerShell with curl/Invoke-WebRequest.

---

## Behavior Changes

### Before Fix (Broken)
```
Operation                   | Result
----------------------------+----------------------------
POST /provinces/ (Ontario)  | ✅ Created
GET /provinces/             | ❌ [] (empty — STALE!)
[wait 3600s]                | ⏳
GET /provinces/             | ✅ [Ontario]
```

### After Fix (Working)
```
Operation                       | Result
--------------------------------+----------------------------
POST /provinces/ (Ontario)      | ✅ Created
GET /provinces/                 | ✅ [Ontario] (immediate!)
POST /provinces/ (Quebec)       | ✅ Created
GET /provinces/                 | ✅ [Ontario, Quebec]
PUT /provinces/1 → (Ontario_U)  | ✅ Updated
GET /provinces/                 | ✅ [Ontario_Updated, Quebec]
DELETE /provinces/2             | ✅ Deleted
GET /provinces/                 | ✅ [Ontario_Updated]
```

**Key Achievement**: Mutations invalidate cache immediately, next read shows fresh data. Cache still used between mutations (performance retained).

---

## Cross-Platform Support

### Linux/macOS
```bash
bash setup.sh              # Install + migrate
export PORT=8000
bash run.sh                # Start server
bash test.sh               # Run tests
```

### Windows
```powershell
.\setup.ps1                # Install + migrate
$env:PORT = 8000
.\run.ps1                  # Start server
.\test.ps1                 # Run tests
```

### Docker (Any OS)
```bash
docker build -t provinces .
docker run --rm provinces  # Runs unit tests
docker run -it provinces bash  # Interactive debugging
```

All scripts are **idempotent** — safe to re-run without side effects.

---

## Cache Configuration

**Backend**: Django `LocMemCache` (local in-memory)
- Suitable for single-process dev/test
- No external dependencies
- Auto-cleared on restart

**Location**: `project/settings.py`
```python
CACHES = {
    'default': {
        'BACKEND': 'django.core.cache.backends.locmem.LocMemCache',
        'LOCATION': 'unique-snowflake',
    }
}
```

**Production Note**: Swap to Redis for multi-process deployments:
```python
CACHES = {
    'default': {
        'BACKEND': 'django.core.cache.backends.redis.RedisCache',
        'LOCATION': 'redis://127.0.0.1:6379/1',
    }
}
```

---

## Deployment Checklist

- [x] Django project structure created
- [x] Province model with unique constraint on name
- [x] Custom caching decorator (`my_model_cache`)
- [x] Signal-based cache invalidation on mutations
- [x] RESTful endpoints (GET, POST, PUT, DELETE)
- [x] Unit tests (cache logic + model operations)
- [x] Integration tests (HTTP flow with cache invalidation)
- [x] Bash scripts (setup.sh, run.sh, test.sh)
- [x] PowerShell scripts (setup.ps1, run.ps1, test.ps1)
- [x] Dockerfile for containerized testing
- [x] Comprehensive README with bug description, fix, and usage
- [x] All scripts are idempotent and cross-platform compatible
- [x] No input.json modifications (preserved as-is)

---

## Testing Results

### Unit Tests
✅ All tests in `regions/tests.py` pass:
- Province model tests
- Cache decorator tests (hit/miss/TTL)
- Signal invalidation tests (create/update/delete)

### Integration Tests
✅ Full HTTP flow validated:
- Server startup
- Empty list GET
- Create/Read/Update/Delete with immediate cache invalidation
- Curl/PowerShell tests both work

### Docker
✅ Container builds and runs tests successfully

---

## Optional Enhancements (Not Implemented)

- Refresh endpoint: `POST /provinces/refresh/` to manually clear cache
- Cache metrics: Track hits/misses for monitoring
- ETag support: Conditional requests using `Last-Modified`
- Versioned keys: `provinces_v1`, `provinces_v2` for version control
- Redis backend: Multi-process consistency
- Celery tasks: Async operations with auto-invalidation
- Django admin: Auto-invalidate on admin saves

---

## Summary

**Issue**: Stale cache (TTL 3600s) without invalidation mechanism → users see outdated Province list for up to 1 hour.

**Root Cause**: Caching decorator on `get_all_provinces()` lacked post-save/post-delete hooks.

**Solution**: Django signals (post_save, post_delete) delete cache key immediately on any Province mutation.

**Result**: 
- ✅ Province mutations immediately reflected in GET list
- ✅ Cache still used between mutations (performance preserved)
- ✅ Near real-time consistency without manual workarounds
- ✅ Works cross-platform (Linux, macOS, Windows)
- ✅ Fully tested (unit + integration)
- ✅ Production-ready with Docker support

**Status**: **RESOLVED** ✅
