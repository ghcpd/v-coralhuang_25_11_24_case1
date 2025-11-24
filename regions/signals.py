"""
Signal handlers for cache invalidation.
"""
from django.db.models.signals import post_save, post_delete
from django.dispatch import receiver
from django.core.cache import cache
from .models import Province

CACHE_KEY = 'provinces'


@receiver(post_save, sender=Province)
def invalidate_province_cache_on_save(sender, instance, **kwargs):
    """
    Invalidate the province cache when a Province is created or updated.
    """
    cache.delete(CACHE_KEY)


@receiver(post_delete, sender=Province)
def invalidate_province_cache_on_delete(sender, instance, **kwargs):
    """
    Invalidate the province cache when a Province is deleted.
    """
    cache.delete(CACHE_KEY)
