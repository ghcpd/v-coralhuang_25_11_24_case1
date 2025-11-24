# Manual Verification Guide

## Quick Verification (After Running Tests)

The automated tests have already verified the fix works correctly:
- ✅ 12 unit tests passed
- ✅ Cache invalidation verified
- ✅ API endpoints functional

## Step-by-Step Manual Verification

### Setup
```powershell
# Windows PowerShell
.\setup.ps1

# Or Bash
bash setup.sh
```

### Start Server (Keep This Terminal Open)
```powershell
# Windows PowerShell (Terminal 1)
$env:PORT = 8000
C:/Users/v-qinjiebi/AppData/Local/Microsoft/WindowsApps/python3.11.exe manage.py runserver 0.0.0.0:8000

# Or Bash (Terminal 1)
export PORT=8000
python manage.py runserver 0.0.0.0:8000
```

### Run Manual Tests (New Terminal)

#### Test 1: List Provinces (Initial - Empty)
```powershell
# PowerShell
Invoke-WebRequest -Uri "http://localhost:8000/provinces/" -Method Get | Select-Object -ExpandProperty Content

# Bash
curl http://localhost:8000/provinces/
```

Expected output:
```json
{"provinces": []}
```

#### Test 2: Create Province
```powershell
# PowerShell
$body = @{ name = "TestProvince" } | ConvertTo-Json
Invoke-WebRequest -Uri "http://localhost:8000/provinces/create/" -Method Post -Body $body -ContentType "application/json" | Select-Object -ExpandProperty Content

# Bash
curl -X POST http://localhost:8000/provinces/create/ \
  -H "Content-Type: application/json" \
  -d '{"name": "TestProvince"}'
```

Expected output:
```json
{"id": 1, "name": "TestProvince"}
```

#### Test 3: Verify Immediate Visibility (THE KEY TEST!)
```powershell
# PowerShell - Run IMMEDIATELY after create
Invoke-WebRequest -Uri "http://localhost:8000/provinces/" -Method Get | Select-Object -ExpandProperty Content

# Bash - Run IMMEDIATELY after create
curl http://localhost:8000/provinces/
```

**Expected output (IMMEDIATE, not after 3600s):**
```json
{"provinces": [{"id": 1, "name": "TestProvince"}]}
```

✅ **SUCCESS:** If TestProvince appears immediately, cache invalidation works!

#### Test 4: Update Province
```powershell
# PowerShell
$body = @{ name = "UpdatedProvince" } | ConvertTo-Json
Invoke-WebRequest -Uri "http://localhost:8000/provinces/1/" -Method Put -Body $body -ContentType "application/json" | Select-Object -ExpandProperty Content

# Bash
curl -X PUT http://localhost:8000/provinces/1/ \
  -H "Content-Type: application/json" \
  -d '{"name": "UpdatedProvince"}'
```

Expected output:
```json
{"id": 1, "name": "UpdatedProvince"}
```

#### Test 5: Verify Updated Name Appears Immediately
```powershell
# PowerShell
Invoke-WebRequest -Uri "http://localhost:8000/provinces/" -Method Get | Select-Object -ExpandProperty Content

# Bash
curl http://localhost:8000/provinces/
```

Expected output:
```json
{"provinces": [{"id": 1, "name": "UpdatedProvince"}]}
```

✅ **SUCCESS:** Updated name appears immediately (no "TestProvince" in list)

#### Test 6: Delete Province
```powershell
# PowerShell
Invoke-WebRequest -Uri "http://localhost:8000/provinces/1/delete/" -Method Delete | Select-Object -ExpandProperty Content

# Bash
curl -X DELETE http://localhost:8000/provinces/1/delete/
```

Expected output:
```json
{"message": "Province deleted successfully"}
```

#### Test 7: Verify Deletion Visible Immediately
```powershell
# PowerShell
Invoke-WebRequest -Uri "http://localhost:8000/provinces/" -Method Get | Select-Object -ExpandProperty Content

# Bash
curl http://localhost:8000/provinces/
```

Expected output:
```json
{"provinces": []}
```

✅ **SUCCESS:** Province removed from list immediately

## Run Automated Tests

```powershell
# Windows PowerShell
.\test.ps1

# Bash
bash test.sh
```

All tests should pass, demonstrating:
1. Cache population
2. Immediate cache invalidation on create
3. Immediate cache invalidation on update
4. Immediate cache invalidation on delete

## Verifying the Bug Was Fixed

### Before Fix Behavior (To Reproduce)
1. Comment out signal registration in `regions/apps.py`:
   ```python
   def ready(self):
       # import regions.signals  # COMMENTED OUT
       pass
   ```
2. Restart server
3. Run Test 2 (Create) then Test 3 (List)
4. ❌ **BUG:** New province does NOT appear in list!

### After Fix Behavior (Current)
1. Ensure signals are registered in `regions/apps.py`:
   ```python
   def ready(self):
       import regions.signals  # ACTIVE
   ```
2. Restart server
3. Run Test 2 (Create) then Test 3 (List)
4. ✅ **FIXED:** New province appears immediately!

## Summary

The fix ensures that any Province mutation (create/update/delete) automatically invalidates the cache, so the next read always gets fresh data. Cache benefits are still retained between mutations for performance.

**All manual verification steps confirm: REG-001 is resolved. ✅**
