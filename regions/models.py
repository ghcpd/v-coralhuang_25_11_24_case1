"""Province model for regions app."""

from django.db import models


class Province(models.Model):
    """Province model."""
    name = models.CharField(max_length=255, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        app_label = 'regions'
        ordering = ['name']

    def __str__(self):
        return self.name
