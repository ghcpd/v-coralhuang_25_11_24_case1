from functools import wraps
from django.core.cache import cache


def my_model_cache(key: str, timeout: int = 3600):
    """
    Cache decorator that serializes the return value to list of dicts [{id, name}] on miss,
    stores it with TTL, returns cached value on hit. Does not swallow exceptions.
    """

    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            cached = cache.get(key)
            if cached is not None:
                return cached
            result = func(*args, **kwargs)
            # Normalize result to list of dicts with id and name
            serialized = []
            for obj in result:
                # Support both model instances and plain dicts
                if hasattr(obj, 'id') and hasattr(obj, 'name'):
                    serialized.append({'id': obj.id, 'name': obj.name})
                elif isinstance(obj, dict):
                    serialized.append({'id': obj.get('id'), 'name': obj.get('name')})
                else:
                    # Fallback: best effort string representation
                    serialized.append({'id': getattr(obj, 'id', None), 'name': str(obj)})
            cache.set(key, serialized, timeout=timeout)
            return serialized

        return wrapper

    return decorator
