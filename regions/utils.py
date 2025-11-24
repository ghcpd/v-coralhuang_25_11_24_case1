from functools import wraps
from django.core.cache import cache


def my_model_cache(key: str, timeout: int = 3600):
    """
    Decorator to cache function result in Django cache with a TTL.

    On cache miss, calls the wrapped function (usually queries DB) and
    stores a serializable result. On hit, returns the cached value.
    Exceptions are not swallowed.
    """

    def decorator(func):

        @wraps(func)
        def wrapper(*args, **kwargs):
            # Check cache
            data = cache.get(key)
            if data is not None:
                # cache hit
                return data

            # cache miss — call the function and cache its result
            result = func(*args, **kwargs)
            # store with given TTL
            cache.set(key, result, timeout=timeout)
            return result

        return wrapper

    return decorator
