from .models import Province
from .decorators import my_model_cache


@my_model_cache(key='provinces', timeout=3600)
def get_all_provinces():
    return list(Province.objects.all().order_by('id'))
