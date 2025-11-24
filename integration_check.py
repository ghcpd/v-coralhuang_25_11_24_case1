import sys
import time
import requests

base = 'http://127.0.0.1:8000'
time.sleep(1)
print('GET initial')
r = requests.get(base + '/provinces/')
print(r.status_code, r.text)

print('POST create')
p = requests.post(base + '/provinces/create/', json={'name': 'Testland'})
print(p.status_code, p.text)
if p.status_code != 201:
    print('create failed')
    sys.exit(2)

print('GET after create')
r2 = requests.get(base + '/provinces/')
print(r2.status_code, r2.text)
if 'Testland' not in r2.text:
    print('missing Testland after create')
    sys.exit(3)

pid = p.json()['id']
print('PUT update')
u = requests.put(f'{base}/provinces/{pid}/', json={'name': 'NewName'})
print(u.status_code, u.text)
if u.status_code != 200:
    print('update failed')
    sys.exit(4)

r3 = requests.get(base + '/provinces/')
print('GET after update', r3.status_code, r3.text)
if 'NewName' not in r3.text:
    print('missing NewName after update')
    sys.exit(5)

print('DELETE')
d = requests.delete(f'{base}/provinces/{pid}/')
print(d.status_code, d.text)

r4 = requests.get(base + '/provinces/')
print('GET after delete', r4.status_code, r4.text)
if 'NewName' in r4.text:
    print('delete failed; still present')
    sys.exit(6)

print('Integration checks passed')
sys.exit(0)