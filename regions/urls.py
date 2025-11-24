from django.urls import path
from . import views

urlpatterns = [
    path('provinces/', views.provinces_root, name='provinces-root'),
    path('provinces/<int:pk>/', views.province_detail, name='province-detail'),
]
