from django.apps import AppConfig


class RegionsConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'regions'

    def ready(self):
        # Import signals to ensure they are registered
        from . import signals  # noqa
