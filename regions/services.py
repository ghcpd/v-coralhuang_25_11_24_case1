from typing import List, Dict
from .models import Province
from .cache_utils import my_model_cache


CACHE_KEY = 'provinces'

@my_model_cache(key=CACHE_KEY, timeout=3600)
def get_all_provinces() -> List[Dict]:
    """Return list of provinces as list of dicts with id and name. Cached by decorator."""
    qs = Province.objects.order_by('id').all()
    return [{'id': p.id, 'name': p.name} for p in qs]
