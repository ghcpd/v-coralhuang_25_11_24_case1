from django.db import models


class Province(models.Model):
    name = models.CharField(max_length=200)

    def __str__(self):
        return f"Province(id={self.id}, name={self.name})"
