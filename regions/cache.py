"""Caching decorator for regions app."""

from functools import wraps
from django.core.cache import cache


def my_model_cache(key='provinces', timeout=3600):
    """
    Decorator to cache model query results.
    
    Args:
        key: Cache key (default: 'provinces')
        timeout: Cache TTL in seconds (default: 3600)
    
    Returns:
        Decorated function that caches results
    """
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            # Try to get from cache
            cached_result = cache.get(key)
            if cached_result is not None:
                return cached_result
            
            # Cache miss: fetch from DB
            result = func(*args, **kwargs)
            
            # Store in cache with TTL
            cache.set(key, result, timeout)
            
            return result
        return wrapper
    return decorator
