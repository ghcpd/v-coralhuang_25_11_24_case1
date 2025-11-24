"""
Service layer for province operations.
"""
from .models import Province
from .cache_utils import my_model_cache


@my_model_cache(key='provinces', timeout=3600)
def get_all_provinces():
    """
    Get all provinces from the database.
    
    This function is decorated with caching. Results are cached for 3600 seconds.
    Cache is automatically invalidated on Province create/update/delete via signals.
    
    Returns:
        List of dictionaries with province data [{id: int, name: str}, ...]
    """
    provinces = Province.objects.all().order_by('name')
    return [{'id': p.id, 'name': p.name} for p in provinces]
