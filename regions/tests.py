"""
Tests for the regions app - Province caching and invalidation.
"""
from django.test import TestCase, Client
from django.core.cache import cache
from .models import Province
from .services import get_all_provinces


class ProvinceCacheTestCase(TestCase):
    """Test cases for Province caching and cache invalidation."""
    
    def setUp(self):
        """Set up test fixtures."""
        self.client = Client()
        # Clear cache before each test
        cache.clear()
        # Clear all provinces
        Province.objects.all().delete()
    
    def tearDown(self):
        """Clean up after each test."""
        cache.clear()
        Province.objects.all().delete()
    
    def test_first_call_populates_cache(self):
        """Test that the first call to get_all_provinces populates the cache."""
        # Create a province
        Province.objects.create(name='Test Province')
        
        # Cache should be empty
        cached_data = cache.get('provinces')
        self.assertIsNone(cached_data)
        
        # Call the function - should populate cache
        provinces = get_all_provinces()
        
        self.assertEqual(len(provinces), 1)
        self.assertEqual(provinces[0]['name'], 'Test Province')
        
        # Cache should now be populated
        cached_data = cache.get('provinces')
        self.assertIsNotNone(cached_data)
        self.assertEqual(len(cached_data), 1)
    
    def test_create_province_invalidates_cache(self):
        """Test that creating a Province invalidates the cache."""
        # Create initial province and populate cache
        Province.objects.create(name='Initial Province')
        provinces = get_all_provinces()
        self.assertEqual(len(provinces), 1)
        
        # Verify cache is populated
        cached_data = cache.get('provinces')
        self.assertIsNotNone(cached_data)
        
        # Create a new province - should trigger signal and invalidate cache
        Province.objects.create(name='New Province')
        
        # Cache should be invalidated
        cached_data = cache.get('provinces')
        self.assertIsNone(cached_data)
        
        # Next call should show both provinces
        provinces = get_all_provinces()
        self.assertEqual(len(provinces), 2)
        province_names = [p['name'] for p in provinces]
        self.assertIn('Initial Province', province_names)
        self.assertIn('New Province', province_names)
    
    def test_update_province_invalidates_cache(self):
        """Test that updating a Province invalidates the cache."""
        # Create province and populate cache
        province = Province.objects.create(name='Old Name')
        provinces = get_all_provinces()
        self.assertEqual(provinces[0]['name'], 'Old Name')
        
        # Verify cache is populated
        cached_data = cache.get('provinces')
        self.assertIsNotNone(cached_data)
        
        # Update the province - should trigger signal and invalidate cache
        province.name = 'New Name'
        province.save()
        
        # Cache should be invalidated
        cached_data = cache.get('provinces')
        self.assertIsNone(cached_data)
        
        # Next call should show updated name
        provinces = get_all_provinces()
        self.assertEqual(len(provinces), 1)
        self.assertEqual(provinces[0]['name'], 'New Name')
    
    def test_delete_province_invalidates_cache(self):
        """Test that deleting a Province invalidates the cache."""
        # Create provinces and populate cache
        province1 = Province.objects.create(name='Province 1')
        Province.objects.create(name='Province 2')
        provinces = get_all_provinces()
        self.assertEqual(len(provinces), 2)
        
        # Verify cache is populated
        cached_data = cache.get('provinces')
        self.assertIsNotNone(cached_data)
        
        # Delete a province - should trigger signal and invalidate cache
        province1.delete()
        
        # Cache should be invalidated
        cached_data = cache.get('provinces')
        self.assertIsNone(cached_data)
        
        # Next call should show only remaining province
        provinces = get_all_provinces()
        self.assertEqual(len(provinces), 1)
        self.assertEqual(provinces[0]['name'], 'Province 2')
    
    def test_cache_serves_data_between_mutations(self):
        """Test that cache serves data between mutations without hitting DB."""
        # Create province and populate cache
        Province.objects.create(name='Cached Province')
        provinces1 = get_all_provinces()
        
        # Second call should hit cache
        provinces2 = get_all_provinces()
        
        # Both calls should return same data
        self.assertEqual(provinces1, provinces2)
        
        # Cache should still be populated
        cached_data = cache.get('provinces')
        self.assertIsNotNone(cached_data)


class ProvinceAPITestCase(TestCase):
    """Test cases for Province REST API endpoints."""
    
    def setUp(self):
        """Set up test fixtures."""
        self.client = Client()
        cache.clear()
        Province.objects.all().delete()
    
    def tearDown(self):
        """Clean up after each test."""
        cache.clear()
        Province.objects.all().delete()
    
    def test_list_provinces_endpoint(self):
        """Test GET /provinces/ endpoint."""
        Province.objects.create(name='Province A')
        Province.objects.create(name='Province B')
        
        response = self.client.get('/provinces/')
        self.assertEqual(response.status_code, 200)
        
        data = response.json()
        self.assertIn('provinces', data)
        self.assertEqual(len(data['provinces']), 2)
    
    def test_create_province_endpoint(self):
        """Test POST /provinces/create/ endpoint."""
        response = self.client.post(
            '/provinces/create/',
            data='{"name": "New Province"}',
            content_type='application/json'
        )
        
        self.assertEqual(response.status_code, 201)
        data = response.json()
        self.assertEqual(data['name'], 'New Province')
        
        # Verify province was created
        self.assertTrue(Province.objects.filter(name='New Province').exists())
        
        # Verify list includes new province immediately
        list_response = self.client.get('/provinces/')
        list_data = list_response.json()
        self.assertEqual(len(list_data['provinces']), 1)
        self.assertEqual(list_data['provinces'][0]['name'], 'New Province')
    
    def test_update_province_endpoint(self):
        """Test PUT /provinces/<id>/ endpoint."""
        province = Province.objects.create(name='Old Name')
        
        response = self.client.put(
            f'/provinces/{province.id}/',
            data='{"name": "Updated Name"}',
            content_type='application/json'
        )
        
        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertEqual(data['name'], 'Updated Name')
        
        # Verify province was updated
        province.refresh_from_db()
        self.assertEqual(province.name, 'Updated Name')
        
        # Verify list shows updated name immediately
        list_response = self.client.get('/provinces/')
        list_data = list_response.json()
        self.assertEqual(list_data['provinces'][0]['name'], 'Updated Name')
    
    def test_delete_province_endpoint(self):
        """Test DELETE /provinces/<id>/delete/ endpoint."""
        province = Province.objects.create(name='To Delete')
        province_id = province.id
        
        response = self.client.delete(f'/provinces/{province_id}/delete/')
        self.assertEqual(response.status_code, 200)
        
        # Verify province was deleted
        self.assertFalse(Province.objects.filter(id=province_id).exists())
        
        # Verify list excludes deleted province immediately
        list_response = self.client.get('/provinces/')
        list_data = list_response.json()
        self.assertEqual(len(list_data['provinces']), 0)
    
    def test_create_duplicate_province_fails(self):
        """Test that creating a duplicate province returns an error."""
        Province.objects.create(name='Duplicate')
        
        response = self.client.post(
            '/provinces/create/',
            data='{"name": "Duplicate"}',
            content_type='application/json'
        )
        
        self.assertEqual(response.status_code, 400)
        data = response.json()
        self.assertIn('error', data)
    
    def test_update_nonexistent_province_fails(self):
        """Test that updating a non-existent province returns 404."""
        response = self.client.put(
            '/provinces/99999/',
            data='{"name": "Test"}',
            content_type='application/json'
        )
        
        self.assertEqual(response.status_code, 404)
    
    def test_delete_nonexistent_province_fails(self):
        """Test that deleting a non-existent province returns 404."""
        response = self.client.delete('/provinces/99999/delete/')
        self.assertEqual(response.status_code, 404)
