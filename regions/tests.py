from django.test import TestCase, Client
from django.core.cache import cache
from .models import Province
from .views import get_all_provinces


class ProvinceCacheTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = Client()

    def test_cache_populate_and_invalidate(self):
        # initially empty
        res = self.client.get('/provinces/')
        self.assertEqual(res.status_code, 200)
        self.assertEqual(res.json(), [])
        # cache should be populated
        key = 'provinces'
        self.assertIsNotNone(cache.get(key))

        # create new province
        r = self.client.post('/provinces/create/', data='{"name":"Testland"}', content_type='application/json')
        self.assertEqual(r.status_code, 201)
        # list should include new record (cache invalidated by signal)
        r2 = self.client.get('/provinces/')
        self.assertEqual(len(r2.json()), 1)

        # update
        pid = r.json()['id']
        up = self.client.put(f'/provinces/{pid}/', data='{"name":"NewName"}', content_type='application/json')
        self.assertEqual(up.status_code, 200)
        r3 = self.client.get('/provinces/')
        self.assertEqual(r3.json()[0]['name'], 'NewName')

        # delete
        d = self.client.delete(f'/provinces/{pid}/')
        self.assertEqual(d.status_code, 200)
        r4 = self.client.get('/provinces/')
        self.assertEqual(r4.json(), [])