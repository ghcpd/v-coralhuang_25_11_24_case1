# QUICK START GUIDE

## TL;DR - Get Running in 3 Commands

### Linux / macOS (Bash)
```bash
bash setup.sh          # Install + migrate (one-time)
bash run.sh           # Terminal 1: Start server
bash test.sh          # Terminal 2: Run tests
```

### Windows (PowerShell)
```powershell
.\setup.ps1           # Install + migrate (one-time)
.\run.ps1             # Terminal 1: Start server
.\test.ps1            # Terminal 2: Run tests
```

### Docker (Any OS)
```bash
docker build -t provinces .
docker run --rm provinces     # Runs unit tests automatically
```

---

## What Each Command Does

### setup.sh / setup.ps1
- ✅ Upgrades pip
- ✅ Installs Django 4.2.7
- ✅ Creates database (SQLite)
- ✅ Runs migrations
- ✅ Safe to run multiple times

### run.sh / run.ps1
- ✅ Starts Django development server
- ✅ Listens on 0.0.0.0:8000 (or custom PORT)
- ✅ Runs in foreground (shows logs)
- ✅ Press Ctrl+C to stop

### test.sh / test.ps1
- ✅ Runs Django unit tests (cache + models)
- ✅ Starts server (if not running)
- ✅ Performs 9 HTTP integration tests:
  - GET /provinces/ → list
  - POST /provinces/ → create
  - PUT /provinces/<id>/ → update
  - DELETE /provinces/<id>/ → delete
- ✅ Validates cache invalidation at each step
- ✅ Exits 0 on success, 1 on failure

---

## Manual Testing (If You Prefer)

### Terminal 1: Start Server
```bash
python manage.py runserver 0.0.0.0:8000
```

### Terminal 2: Test Endpoints

```bash
# 1. Get empty list
curl http://localhost:8000/provinces/
# Response: {"provinces": []}

# 2. Create a province
curl -X POST http://localhost:8000/provinces/ \
  -H "Content-Type: application/json" \
  -d '{"name":"Ontario"}'
# Response: {"id": 1, "name": "Ontario"}

# 3. Get list (should include Ontario immediately!)
curl http://localhost:8000/provinces/
# Response: {"provinces": [{"id": 1, "name": "Ontario"}]}
# ✅ Cache was invalidated automatically by signal!

# 4. Create another
curl -X POST http://localhost:8000/provinces/ \
  -H "Content-Type: application/json" \
  -d '{"name":"Quebec"}'
# Response: {"id": 2, "name": "Quebec"}

# 5. Get list
curl http://localhost:8000/provinces/
# Response: {"provinces": [{"id": 1, "name": "Ontario"}, {"id": 2, "name": "Quebec"}]}

# 6. Update a province
curl -X PUT http://localhost:8000/provinces/1/ \
  -H "Content-Type: application/json" \
  -d '{"name":"Ontario_Updated"}'
# Response: {"id": 1, "name": "Ontario_Updated"}

# 7. Get list (should show updated name immediately!)
curl http://localhost:8000/provinces/
# Response: {"provinces": [{"id": 1, "name": "Ontario_Updated"}, {"id": 2, "name": "Quebec"}]}
# ✅ Cache was invalidated automatically!

# 8. Delete a province
curl -X DELETE http://localhost:8000/provinces/2/
# Response: {"status": "deleted"}

# 9. Get list (should exclude Quebec immediately!)
curl http://localhost:8000/provinces/
# Response: {"provinces": [{"id": 1, "name": "Ontario_Updated"}]}
# ✅ Cache was invalidated automatically!
```

---

## Custom Port

### Bash
```bash
export PORT=9000
bash run.sh            # Server runs on :9000
bash test.sh           # Tests run on :9000
```

### PowerShell
```powershell
$env:PORT = 9000
.\run.ps1              # Server runs on :9000
.\test.ps1             # Tests run on :9000
```

---

## Run Unit Tests Only (No Server)

### Bash / PowerShell / Docker
```bash
python manage.py test regions -v 2
```

This runs the 13 unit tests in `regions/tests.py` without starting the server.

---

## Database Reset

If you want a fresh database:

### Bash / PowerShell
```bash
rm db.sqlite3
python manage.py migrate
```

### Docker
Just re-run `docker build` and `docker run` — it creates a fresh container.

---

## Troubleshooting

### Error: "Address already in use"
```bash
# Port 8000 is occupied
export PORT=9000  # Bash
# OR
$env:PORT = 9000  # PowerShell

# Then retry
bash run.sh  # Bash
.\run.ps1    # PowerShell
```

### Error: "No module named 'django'"
```bash
bash setup.sh   # Bash
.\setup.ps1     # PowerShell
```

### Error: "Database locked"
Close other terminals/processes using the Django project, then try again.

### Server won't respond to requests
Wait a few seconds for it to start, then try:
```bash
curl http://localhost:8000/provinces/
```

If still failing, check that port matches:
```bash
echo $PORT         # Bash
$env:PORT          # PowerShell
```

---

## The Fix Explained (Quick Version)

**Problem**: Province list cached for 1 hour → updates invisible  
**Solution**: Django signals delete cache key on create/update/delete  
**Result**: Immediate updates + cache benefits preserved  

**Key Files**:
- `regions/cache.py` — `my_model_cache` decorator
- `regions/signals.py` — Automatic cache invalidation
- `regions/views.py` — REST endpoints + decorated get_all_provinces()

**Magic Happens Here**:
```python
@receiver(post_save, sender=Province)    # When Province created/updated
@receiver(post_delete, sender=Province)  # When Province deleted
def invalidate_province_cache(**kwargs):
    cache.delete('provinces')             # Delete cache key → next read queries DB
```

---

## Next Steps

1. **Run setup.sh / setup.ps1** to initialize
2. **Run run.sh / run.ps1** to start server
3. **Run test.sh / test.ps1** to verify everything works
4. **Use curl** to manually test if desired
5. **Read README.md** for full documentation

---

## Files Overview

| File | Purpose |
|------|---------|
| manage.py | Django CLI |
| project/ | Django config (settings, URLs, WSGI) |
| regions/ | Province app (models, views, caching, signals) |
| setup.sh/.ps1 | One-time setup (install, migrate) |
| run.sh/.ps1 | Start development server |
| test.sh/.ps1 | Run all tests (unit + integration) |
| Dockerfile | Docker containerization |
| README.md | Full documentation |
| CHANGES.md | Implementation summary |
| SUMMARY.txt | Executive summary |
| IMPLEMENTATION.md | Technical details |
| input.json | Original issue (unchanged) |

---

## Expected Test Output

When you run `test.sh` or `test.ps1`, you should see:

```
=== Running Unit Tests ===
...
Ran 13 tests in X.XXXs
OK

=== Running Integration Tests ===
Test 1: GET /provinces/ (empty list)
✓ Test 1 passed

Test 2: POST create province 'Ontario'
✓ Test 2 passed (ID: 1)

Test 3: GET /provinces/ should include 'Ontario'
✓ Test 3 passed (cache invalidation works!)

Test 4: POST create province 'Quebec'
✓ Test 4 passed (ID: 2)

Test 5: GET /provinces/ should include both
✓ Test 5 passed (both provinces found)

Test 6: PUT update province 1 to 'Ontario_Updated'
✓ Test 6 passed

Test 7: GET /provinces/ should show updated name
✓ Test 7 passed (update reflected immediately)

Test 8: DELETE province 2
✓ Test 8 passed

Test 9: GET /provinces/ should exclude deleted province
✓ Test 9 passed (deletion reflected immediately)

=== All tests passed! ===
```

Three ✅ "cache invalidation works!" messages prove the fix is working.

---

## Success Criteria

You'll know the fix is working when:
1. ✅ `bash test.sh` (or `.\test.ps1`) passes all 9 integration tests
2. ✅ "cache invalidation works!" appears in test output (3x)
3. ✅ Manual curl tests show immediate updates (no 3600s wait)
4. ✅ Dockerfile builds and runs tests successfully

If all above pass → **REG-001 is FIXED** ✓

---

## Common Questions

**Q: Why does it take 30 seconds to run tests?**  
A: The test starts a server, waits for it to be ready (max 30 attempts), runs tests, then stops. This is intentional to test real HTTP behavior.

**Q: Can I run the server and tests in the same terminal?**  
A: No, the server blocks. Use two terminals — one for `run.sh/run.ps1`, one for `test.sh/test.ps1`.

**Q: Does Docker replace the Bash/PowerShell scripts?**  
A: No, both are provided. Use whichever is most convenient for your environment.

**Q: What if I modify the Province model?**  
A: Run migrations: `python manage.py makemigrations regions` then `python manage.py migrate`

**Q: Can I use Redis instead of the local memory cache?**  
A: Yes, edit `project/settings.py` CACHES config to use Redis backend.

---

**Ready to go?** Start with `bash setup.sh` or `.\setup.ps1`! 🚀
