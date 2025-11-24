from django.urls import path
from . import views

urlpatterns = [
    path('provinces/', views.provinces_collection, name='provinces_collection'),
    path('provinces/<int:pk>/', views.province_detail, name='province_detail'),
]
