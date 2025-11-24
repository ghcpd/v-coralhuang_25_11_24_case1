# Province Cache Fix

This minimal Django project reproduces and fixes a stale cache issue for the Province list.

Root cause: a caching decorator stored results under key `provinces` without invalidation on create/update/delete. Fix: signals invalidate that key.

Quickstart (bash):
1. bash setup.sh
2. bash run.sh (or set PORT=8000 and run)
3. bash test.sh

PowerShell examples:
1. .\setup.ps1
2. .\run.ps1 -Port 8000
3. .\test.ps1 -Port 8000

Docker:
docker build -t provinces .
docker run --rm -p 8000:8000 provinces

Endpoints:
- GET /provinces/
- POST /provinces/create/
- PUT /provinces/<id>/
- DELETE /provinces/<id>/

The caching decorator stores serialized list in the Django cache and signals invalidate it on post_save and post_delete for Province.