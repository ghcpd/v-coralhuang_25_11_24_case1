# Province Cache Fix - REG-001

## Overview

This project implements a fix for a critical regression (REG-001) where Province list updates were not appearing immediately after create/update/delete operations due to stale cache.

## Problem Summary

**ID:** REG-001  
**Category:** Regression  
**Severity:** High  
**Component:** Province configuration service

### Previous Behavior
New or updated Province records appeared immediately after backend changes.

### Current Behavior (Before Fix)
New or updated Province records were invisible for up to 1 hour (3600 seconds) due to cache TTL.

### Impact
- Users believed data changes failed
- Business perceived production fault
- Cache invalidation was missing after Province mutations

## Root Cause

The `get_all_provinces()` function was decorated with a caching decorator (`@my_model_cache(key='provinces', timeout=3600)`) that stored query results for 1 hour. However, there was **no cache invalidation mechanism** when Province records were created, updated, or deleted.

### Code Before Fix
```python
@my_model_cache(key='provinces', timeout=3600)
def get_all_provinces():
    return list(Province.objects.all())
```

**Missing:** Signal handlers to invalidate the `provinces` cache key on model changes.

## The Fix

The fix implements **automatic cache invalidation using Django signals**:

### 1. Signal Handlers (`regions/signals.py`)
```python
from django.db.models.signals import post_save, post_delete
from django.dispatch import receiver
from django.core.cache import cache
from .models import Province

CACHE_KEY = 'provinces'

@receiver(post_save, sender=Province)
def invalidate_province_cache_on_save(sender, instance, **kwargs):
    cache.delete(CACHE_KEY)

@receiver(post_delete, sender=Province)
def invalidate_province_cache_on_delete(sender, instance, **kwargs):
    cache.delete(CACHE_KEY)
```

### 2. Signal Registration (`regions/apps.py`)
```python
class RegionsConfig(AppConfig):
    def ready(self):
        import regions.signals  # Register signals when app is ready
```

### 3. Caching Decorator (`regions/cache_utils.py`)
The `my_model_cache` decorator:
- **On cache miss:** Fetches data from DB, serializes to list of dicts `{id, name}`, stores with TTL
- **On cache hit:** Returns cached data immediately
- **No exception swallowing:** Allows errors to propagate naturally

### How It Works
1. First call to `get_all_provinces()` fetches from database and caches result
2. Subsequent calls serve from cache (fast!)
3. When any Province is created/updated/deleted:
   - Signal handler automatically deletes the cache key
   - Next call to `get_all_provinces()` fetches fresh data from DB
   - Fresh data is cached again
4. Cache benefits retained between mutations

## Project Structure

```
.
├── input.json                    # Problem specification (DO NOT MODIFY)
├── manage.py                     # Django management script
├── requirements.txt              # Python dependencies
├── Dockerfile                    # Docker configuration
├── setup.sh / setup.ps1          # Environment setup scripts
├── run.sh / run.ps1              # Server startup scripts
├── test.sh / test.ps1            # Test execution scripts
├── README.md                     # This file
├── province_project/             # Django project configuration
│   ├── __init__.py
│   ├── settings.py               # Django settings (SQLite, local memory cache)
│   ├── urls.py                   # Root URL configuration
│   ├── asgi.py
│   └── wsgi.py
└── regions/                      # Django app for Province management
    ├── __init__.py
    ├── apps.py                   # App configuration (registers signals)
    ├── models.py                 # Province model
    ├── signals.py                # Cache invalidation signals
    ├── cache_utils.py            # Caching decorator
    ├── services.py               # Business logic (get_all_provinces)
    ├── views.py                  # REST API endpoints
    ├── urls.py                   # App URL configuration
    ├── admin.py                  # Django admin configuration
    └── tests.py                  # Unit and integration tests
```

## REST API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/provinces/` | List all provinces (cached) |
| POST | `/provinces/create/` | Create a new province |
| PUT | `/provinces/<id>/` | Update a province |
| DELETE | `/provinces/<id>/delete/` | Delete a province |

### Example Requests

**List provinces:**
```bash
curl http://localhost:8000/provinces/
```

**Create province:**
```bash
curl -X POST http://localhost:8000/provinces/create/ \
  -H "Content-Type: application/json" \
  -d '{"name": "New Province"}'
```

**Update province:**
```bash
curl -X PUT http://localhost:8000/provinces/1/ \
  -H "Content-Type: application/json" \
  -d '{"name": "Updated Name"}'
```

**Delete province:**
```bash
curl -X DELETE http://localhost:8000/provinces/1/delete/
```

## Usage

### Prerequisites
- Python 3.8 or higher
- pip
- (Optional) Docker

### Quick Start

#### On Linux/macOS (Bash)

```bash
# 1. Setup environment
bash setup.sh

# 2. Start the server
export PORT=8000  # Optional, defaults to 8000
bash run.sh

# 3. Run tests
bash test.sh
```

#### On Windows (PowerShell)

```powershell
# 1. Setup environment
.\setup.ps1

# 2. Start the server
$env:PORT = 8000  # Optional, defaults to 8000
.\run.ps1

# 3. Run tests
.\test.ps1
```

#### Using Docker

```bash
# Build the image
docker build -t provinces .

# Run tests in container
docker run --rm provinces

# Run server in container (optional)
docker run -p 8000:8000 --rm provinces python manage.py runserver 0.0.0.0:8000
```

## Testing

The project includes comprehensive tests:

### Unit Tests
Located in `regions/tests.py`, covering:
- Cache population on first call
- Cache invalidation on create
- Cache invalidation on update
- Cache invalidation on delete
- Cache serving between mutations
- API endpoint functionality
- Error handling (duplicates, not found, etc.)

Run unit tests:
```bash
python manage.py test regions
```

### Integration Tests
The test scripts (`test.sh` / `test.ps1`) perform end-to-end HTTP testing:
1. GET initial province list
2. POST create new province → verify immediate appearance
3. PUT update province name → verify immediate update
4. DELETE province → verify immediate removal

## Reproducing the Bug (Pre-Fix)

To see the original problem behavior:

1. **Comment out the signal imports** in `regions/apps.py`:
   ```python
   def ready(self):
       # import regions.signals  # Commented out - no cache invalidation!
       pass
   ```

2. Start the server and run these commands:
   ```bash
   # Call 1: Get initial list (populates cache)
   curl http://localhost:8000/provinces/
   
   # Create a new province
   curl -X POST http://localhost:8000/provinces/create/ \
     -H "Content-Type: application/json" \
     -d '{"name": "Testland"}'
   
   # Call 2: Get list again (within 3600s)
   curl http://localhost:8000/provinces/
   # BUG: Testland does NOT appear! Cache is stale.
   ```

3. **Re-enable signals** to restore the fix:
   ```python
   def ready(self):
       import regions.signals  # Cache invalidation active!
   ```

## Multi-OS Notes

### Cross-Platform Compatibility
- **Database:** SQLite (no external dependencies)
- **Cache:** Django local memory cache (no Redis required)
- **Scripts:** Both Bash and PowerShell versions provided
- **Port configuration:** Both environments support `PORT` environment variable

### Bash vs PowerShell
| Feature | Bash | PowerShell |
|---------|------|------------|
| Background server | `nohup` with PID tracking | `Start-Job` |
| Port check | `lsof` | `Get-NetTCPConnection` |
| HTTP requests | `curl` | `Invoke-WebRequest` |
| Exit codes | `$?` | `$LASTEXITCODE` |

### Windows-Specific Notes
- PowerShell scripts use native cmdlets (no curl dependency required)
- Color output uses `-ForegroundColor`
- JSON parsing uses `ConvertFrom-Json` / `ConvertTo-Json`
- Server runs as background job (can be stopped with `Stop-Job`)

## Acceptance Checklist

- [x] Django project runnable
- [x] Province model implemented
- [x] Caching decorator implemented
- [x] Cache invalidation on mutations (signals)
- [x] Unit tests pass
- [x] Integration tests pass (curl/HTTP)
- [x] Bash scripts present (`setup.sh`, `run.sh`, `test.sh`)
- [x] PowerShell scripts present (`setup.ps1`, `run.ps1`, `test.ps1`)
- [x] Dockerfile present
- [x] README updated with comprehensive documentation

## Technical Details

### Cache Configuration
```python
# settings.py
CACHES = {
    'default': {
        'BACKEND': 'django.core.cache.backends.locmem.LocMemCache',
        'LOCATION': 'province-cache',
    }
}
```

### Decorator Implementation
The `my_model_cache` decorator:
- Uses `functools.wraps` to preserve function metadata
- Checks cache first using `cache.get(key)`
- On miss: executes function, stores result with `cache.set(key, result, timeout)`
- On hit: returns cached data immediately
- Thread-safe (Django's cache backend handles concurrency)

### Signal Flow
```
Province.objects.create(...) 
    → post_save signal fires 
    → invalidate_province_cache_on_save() 
    → cache.delete('provinces')
    → Next get_all_provinces() call fetches fresh data
```

## Optional Enhancements (Not Implemented)

The following were suggested but not required:
- Manual cache refresh endpoint
- Prometheus metrics for cache hit/miss rates
- ETag/Last-Modified headers for HTTP caching
- Cache versioning strategy
- Redis or Memcached instead of local memory

These can be added as future improvements.

## Troubleshooting

### Server won't start
- Ensure port is not already in use: `lsof -i :8000` (Linux/Mac) or `Get-NetTCPConnection -LocalPort 8000` (Windows)
- Check Python version: `python --version` (should be 3.8+)
- Verify migrations: `python manage.py migrate`

### Tests failing
- Ensure server is running: `./run.sh` or `.\run.ps1`
- Clear cache: `python manage.py shell` → `from django.core.cache import cache; cache.clear()`
- Check database: `rm db.sqlite3` and re-run `python manage.py migrate`

### Cache not invalidating
- Verify signals are registered: Check `regions/apps.py` imports signals in `ready()`
- Check signal receivers: `python manage.py shell` → `from django.db.models.signals import post_save; print(post_save.receivers)`

## License

This project is for demonstration and bug fix purposes.

## Contact

For questions about REG-001 or this implementation, refer to the issue tracker.
