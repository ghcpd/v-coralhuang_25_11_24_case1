from django.db.models.signals import post_save, post_delete
from django.dispatch import receiver
from django.core.cache import cache
from .models import Province

CACHE_KEY = 'provinces'


@receiver(post_save, sender=Province)
@receiver(post_delete, sender=Province)
def invalidate_province_cache(sender, **kwargs):
    """Invalidate the provinces cache whenever a Province changes."""
    cache.delete(CACHE_KEY)
