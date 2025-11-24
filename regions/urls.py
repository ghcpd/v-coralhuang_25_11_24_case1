from django.urls import path
from . import views

urlpatterns = [
    path('provinces/', views.provinces_list),
    path('provinces/create/', views.provinces_create),
    path('provinces/<int:pk>/', views.provinces_detail),
]