from django.test import TestCase, Client
from django.core.cache import cache
from django.urls import reverse
from .models import Province
from .services import CACHE_KEY


class ProvinceCacheTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = Client()

    def get_list(self):
        resp = self.client.get('/provinces/')
        self.assertEqual(resp.status_code, 200)
        data = resp.json()
        return data

    def test_cache_populates_on_first_get(self):
        # ensure no provinces
        cache.delete(CACHE_KEY)
        data = self.get_list()
        self.assertIsInstance(data, list)
        # cache should be populated
        self.assertIsNotNone(cache.get(CACHE_KEY))

    def test_create_invalidates_and_reflects(self):
        # get initial
        initial = self.get_list()
        # create new province
        import json as _json
        resp = self.client.post('/provinces/create/', data=_json.dumps({'name': 'Testland'}), content_type='application/json')
        self.assertEqual(resp.status_code, 201)
        created = resp.json()
        self.assertEqual(created['name'], 'Testland')
        # cache should have been invalidated by signal; so key should be missing
        self.assertIsNone(cache.get(CACHE_KEY))
        # list should include new province
        data = self.get_list()
        self.assertTrue(any(p['name'] == 'Testland' for p in data))

    def test_update_invalidates_and_reflects(self):
        p = Province.objects.create(name='OldName')
        # get initial to populate cache
        initial = self.get_list()
        self.assertTrue(any(x['name'] == 'OldName' for x in initial))
        # update
        import json as _json
        resp = self.client.put(f'/provinces/{p.id}/update/', data=_json.dumps({'name': 'NewName'}), content_type='application/json')
        self.assertEqual(resp.status_code, 200)
        self.assertEqual(resp.json()['name'], 'NewName')
        # cache should have been invalidated
        self.assertIsNone(cache.get(CACHE_KEY))
        # list should reflect new name
        data = self.get_list()
        self.assertTrue(any(x['name'] == 'NewName' for x in data))

    def test_delete_invalidates_and_reflects(self):
        p = Province.objects.create(name='ToDelete')
        # ensure in list
        data = self.get_list()
        self.assertTrue(any(x['name'] == 'ToDelete' for x in data))
        # delete
        resp = self.client.delete(f'/provinces/{p.id}/delete/')
        self.assertEqual(resp.status_code, 204)
        # cache should have been invalidated
        self.assertIsNone(cache.get(CACHE_KEY))
        # list should not include
        data = self.get_list()
        self.assertFalse(any(x['name'] == 'ToDelete' for x in data))
