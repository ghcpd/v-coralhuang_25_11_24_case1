"""URL configuration for regions app."""

from django.urls import path, re_path
from . import views

urlpatterns = [
    # List and create provinces
    path('provinces/', views.list_provinces, name='list_provinces'),
    path('provinces', views.list_provinces, name='list_provinces_no_slash'),
    
    # Get, update, delete specific province
    re_path(r'^provinces/(?P<province_id>\d+)/$', views.update_province, name='update_province'),
    re_path(r'^provinces/(?P<province_id>\d+)$', views.update_province, name='update_province_no_slash'),
]
