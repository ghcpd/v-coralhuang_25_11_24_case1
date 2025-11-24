from functools import wraps
from django.core.cache import cache


def my_model_cache(key: str, timeout: int = 3600):
    """Decorator that caches the return value of a function using Django cache.

    The decorated function should return a serializable Python object (list/dict).
    On cache miss: compute, set with timeout, and return.
    On cache hit: return cached value.
    Exceptions from the function or cache operations are not swallowed.
    """
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            value = cache.get(key)
            if value is not None:
                return value
            # Miss: compute and store
            value = func(*args, **kwargs)
            cache.set(key, value, timeout)
            return value

        return wrapper

    return decorator
