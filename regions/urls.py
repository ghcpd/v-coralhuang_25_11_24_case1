"""
URL Configuration for regions app.
"""
from django.urls import path
from . import views

urlpatterns = [
    path('provinces/', views.list_provinces, name='list_provinces'),
    path('provinces/create/', views.create_province, name='create_province'),
    path('provinces/<int:province_id>/', views.update_province, name='update_province'),
    path('provinces/<int:province_id>/delete/', views.delete_province, name='delete_province'),
]
