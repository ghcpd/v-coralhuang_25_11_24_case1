"""Signal handlers for cache invalidation."""

from django.db.models.signals import post_save, post_delete
from django.dispatch import receiver
from django.core.cache import cache
from .models import Province

CACHE_KEY = 'provinces'


@receiver(post_save, sender=Province)
def invalidate_province_cache_on_save(**kwargs):
    """Invalidate provinces cache on Province save."""
    cache.delete(CACHE_KEY)


@receiver(post_delete, sender=Province)
def invalidate_province_cache_on_delete(**kwargs):
    """Invalidate provinces cache on Province delete."""
    cache.delete(CACHE_KEY)
