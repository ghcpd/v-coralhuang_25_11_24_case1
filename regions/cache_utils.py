"""
Caching utilities for the regions app.
"""
from functools import wraps
from django.core.cache import cache


def my_model_cache(key, timeout=3600):
    """
    Decorator to cache function results.
    
    Args:
        key: Cache key to use for storing the result
        timeout: Cache timeout in seconds (default: 3600)
    
    Usage:
        @my_model_cache(key='provinces', timeout=3600)
        def get_all_provinces():
            return list(Province.objects.all())
    
    On cache miss: Executes the function, serializes result to list of dicts,
                   stores with TTL, and returns the data.
    On cache hit: Returns cached data directly.
    """
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            # Try to get from cache
            cached_data = cache.get(key)
            
            if cached_data is not None:
                return cached_data
            
            # Cache miss - execute function
            result = func(*args, **kwargs)
            
            # Store in cache with timeout
            cache.set(key, result, timeout)
            
            return result
        
        return wrapper
    return decorator
