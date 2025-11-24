from django.apps import AppConfig

class RegionsConfig(AppConfig):
    default_auto_field = 'django.db.models.AutoField'
    name = 'regions'

    def ready(self):
        # Import signals to register them
        from . import signals  # noqa