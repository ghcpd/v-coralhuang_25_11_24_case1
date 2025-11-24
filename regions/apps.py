from django.apps import AppConfig


class RegionsConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'regions'

    def ready(self):
        # Import signals to ensure they are registered
        try:
            import regions.signals  # noqa: F401
        except Exception:
            # In testing or import-time errors, we want the exception to surface
            raise
