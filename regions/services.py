from .models import Province
from .utils import my_model_cache


CACHE_KEY = 'provinces'


@my_model_cache(key=CACHE_KEY, timeout=3600)
def get_all_provinces():
    """Return list of provinces as list of dicts."""
    qs = Province.objects.all().order_by('id')
    return [{'id': p.id, 'name': p.name} for p in qs]
