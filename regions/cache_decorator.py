from functools import wraps
from django.core.cache import cache

def my_model_cache(key='provinces', timeout=3600):
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            data = cache.get(key)
            if data is not None:
                return data
            # Miss: call func and store
            result = func(*args, **kwargs)
            cache.set(key, result, timeout)
            return result
        return wrapper
    return decorator