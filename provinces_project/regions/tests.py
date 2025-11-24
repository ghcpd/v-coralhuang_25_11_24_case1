from django.test import TestCase
from django.core.cache import cache
from .models import Province
from .services import get_all_provinces


CACHE_KEY = 'provinces'


class ProvinceCacheTests(TestCase):
    def setUp(self):
        cache.clear()

    def test_cache_populated_on_first_call(self):
        data = get_all_provinces()
        self.assertEqual(data, [])
        self.assertEqual(cache.get(CACHE_KEY), [])

    def test_get_uses_cache_on_second_call(self):
        Province.objects.create(name='Alpha')
        # First call populates cache
        data1 = get_all_provinces()
        self.assertEqual(len(data1), 1)
        # Second call should hit cache (no DB queries)
        with self.assertNumQueries(0):
            data2 = get_all_provinces()
        self.assertEqual(data1, data2)

    def test_create_invalidates_cache(self):
        get_all_provinces()  # populate cache
        self.assertIsNotNone(cache.get(CACHE_KEY))
        Province.objects.create(name='Testland')
        # Signal should invalidate cache immediately
        self.assertIsNone(cache.get(CACHE_KEY))
        data = get_all_provinces()
        self.assertEqual(len(data), 1)
        self.assertEqual(data[0]['name'], 'Testland')

    def test_update_invalidates_cache(self):
        p = Province.objects.create(name='OldName')
        get_all_provinces()  # populate cache
        self.assertIsNotNone(cache.get(CACHE_KEY))
        p.name = 'NewName'
        p.save()
        self.assertIsNone(cache.get(CACHE_KEY))
        data = get_all_provinces()
        self.assertEqual(data[0]['name'], 'NewName')

    def test_delete_invalidates_cache(self):
        p = Province.objects.create(name='ToDelete')
        get_all_provinces()  # populate cache
        self.assertIsNotNone(cache.get(CACHE_KEY))
        p.delete()
        self.assertIsNone(cache.get(CACHE_KEY))
        data = get_all_provinces()
        self.assertEqual(data, [])
