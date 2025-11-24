"""URL Configuration for project."""

from django.urls import path, include

urlpatterns = [
    path('', include('regions.urls')),
]
