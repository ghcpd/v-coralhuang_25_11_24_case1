"""Unit tests for regions app."""

from django.test import TestCase
from django.core.cache import cache
from .models import Province
from .views import get_all_provinces


class ProvinceModelTests(TestCase):
    """Test Province model."""

    def setUp(self):
        """Clear cache before each test."""
        cache.clear()

    def test_create_province(self):
        """Test creating a province."""
        province = Province.objects.create(name='TestLand')
        self.assertEqual(province.name, 'TestLand')
        self.assertIsNotNone(province.id)

    def test_province_unique_constraint(self):
        """Test that province names must be unique."""
        Province.objects.create(name='TestLand')
        with self.assertRaises(Exception):
            Province.objects.create(name='TestLand')

    def test_province_string_representation(self):
        """Test __str__ method."""
        province = Province.objects.create(name='TestLand')
        self.assertEqual(str(province), 'TestLand')

    def test_default_ordering(self):
        """Test provinces are ordered by name."""
        Province.objects.create(name='Zebra')
        Province.objects.create(name='Apple')
        Province.objects.create(name='Banana')
        provinces = list(Province.objects.all())
        names = [p.name for p in provinces]
        self.assertEqual(names, ['Apple', 'Banana', 'Zebra'])


class CachingTests(TestCase):
    """Test caching functionality."""

    def setUp(self):
        """Clear cache and create test provinces."""
        cache.clear()
        self.province1 = Province.objects.create(name='Ontario')
        self.province2 = Province.objects.create(name='Quebec')

    def test_cache_populated_on_first_call(self):
        """Test that cache is populated on first call."""
        cache.clear()
        self.assertIsNone(cache.get('provinces'))
        
        result = get_all_provinces()
        
        self.assertEqual(len(result), 2)
        cached = cache.get('provinces')
        self.assertIsNotNone(cached)
        self.assertEqual(cached, result)

    def test_cache_returns_list_of_dicts(self):
        """Test that cache returns proper dict format."""
        cache.clear()
        result = get_all_provinces()
        
        self.assertIsInstance(result, list)
        for item in result:
            self.assertIsInstance(item, dict)
            self.assertIn('id', item)
            self.assertIn('name', item)

    def test_cache_invalidation_on_create(self):
        """Test that cache is invalidated when province is created."""
        # Populate cache
        get_all_provinces()
        cached_before = cache.get('provinces')
        self.assertEqual(len(cached_before), 2)
        
        # Create new province - should invalidate cache
        new_province = Province.objects.create(name='Alberta')
        
        # Cache should be deleted
        self.assertIsNone(cache.get('provinces'))
        
        # Fresh call should include new province
        result = get_all_provinces()
        self.assertEqual(len(result), 3)
        names = [p['name'] for p in result]
        self.assertIn('Alberta', names)

    def test_cache_invalidation_on_update(self):
        """Test that cache is invalidated when province is updated."""
        # Populate cache
        get_all_provinces()
        self.assertIsNotNone(cache.get('provinces'))
        
        # Update province
        self.province1.name = 'Ontario_Updated'
        self.province1.save()
        
        # Cache should be deleted
        self.assertIsNone(cache.get('provinces'))
        
        # Fresh call should show updated name
        result = get_all_provinces()
        names = [p['name'] for p in result]
        self.assertIn('Ontario_Updated', names)
        self.assertNotIn('Ontario', names)

    def test_cache_invalidation_on_delete(self):
        """Test that cache is invalidated when province is deleted."""
        # Populate cache
        get_all_provinces()
        cached_before = cache.get('provinces')
        self.assertEqual(len(cached_before), 2)
        
        # Delete province
        self.province1.delete()
        
        # Cache should be deleted
        self.assertIsNone(cache.get('provinces'))
        
        # Fresh call should not include deleted province
        result = get_all_provinces()
        self.assertEqual(len(result), 1)
        names = [p['name'] for p in result]
        self.assertNotIn('Ontario', names)

    def test_cache_hit_between_mutations(self):
        """Test that cache is used between mutations."""
        cache.clear()
        
        # First call populates cache
        result1 = get_all_provinces()
        
        # Verify cache is populated
        cached1 = cache.get('provinces')
        self.assertIsNotNone(cached1)
        self.assertEqual(cached1, result1)
        
        # Second call without mutation should use cache
        result2 = get_all_provinces()
        cached2 = cache.get('provinces')
        
        # Should be the same data (cache hit)
        self.assertIsNotNone(cached2)
        self.assertEqual(cached2, result2)
        self.assertEqual(result1, result2)
        # Verify cache was NOT cleared between calls
        self.assertEqual(cached1, cached2)
