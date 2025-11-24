from django.test import TestCase, Client
from django.core.cache import cache

from .models import Province
from .services import get_all_provinces, CACHE_KEY


class ProvinceCacheTests(TestCase):

    def setUp(self):
        cache.clear()
        self.client = Client()

    def test_cache_populates_on_first_call(self):
        # initially empty
        self.assertIsNone(cache.get(CACHE_KEY))
        res = get_all_provinces()
        self.assertEqual(res, [])
        # cache populated
        self.assertEqual(cache.get(CACHE_KEY), [])

    def test_create_invalidates_cache(self):
        # initial list
        self.assertEqual(get_all_provinces(), [])
        # create a province via model
        p = Province.objects.create(name='Testland')
        # cache should have been invalidated by signal, so next read shows new province
        res = get_all_provinces()
        self.assertEqual(len(res), 1)
        self.assertEqual(res[0]['name'], 'Testland')

    def test_update_invalidates_cache(self):
        p = Province.objects.create(name='OldName')
        # prime cache
        first = get_all_provinces()
        self.assertEqual(first[0]['name'], 'OldName')
        # update and save
        p.name = 'NewName'
        p.save()
        # subsequent read should reflect updated name
        second = get_all_provinces()
        self.assertEqual(second[0]['name'], 'NewName')

    def test_delete_invalidates_cache(self):
        p = Province.objects.create(name='ToDelete')
        _ = get_all_provinces()
        p.delete()
        after = get_all_provinces()
        self.assertEqual(after, [])

    def test_integration_endpoints_reflect_changes(self):
        # ensure starting empty via endpoint
        r = self.client.get('/provinces/')
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json(), [])

        # create via endpoint
        r = self.client.post('/provinces/', data='{"name":"API-Test"}', content_type='application/json')
        self.assertEqual(r.status_code, 201)
        created = r.json()

        # list must include created
        r = self.client.get('/provinces/')
        self.assertEqual(r.status_code, 200)
        found = r.json()
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]['name'], 'API-Test')

        # update via endpoint
        r = self.client.put(f"/provinces/{created['id']}/", data='{"name":"API-New"}', content_type='application/json')
        self.assertEqual(r.status_code, 200)

        r = self.client.get('/provinces/')
        self.assertEqual(r.json()[0]['name'], 'API-New')

        # delete via endpoint
        r = self.client.delete(f"/provinces/{created['id']}/")
        self.assertEqual(r.status_code, 204)

        r = self.client.get('/provinces/')
        self.assertEqual(r.json(), [])
