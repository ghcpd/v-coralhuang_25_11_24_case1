from django.urls import path
from . import views

urlpatterns = [
    path('', views.list_provinces, name='province-list'),
    path('create/', views.create_province, name='province-create'),
    path('<int:pk>/update/', views.update_province, name='province-update'),
    path('<int:pk>/delete/', views.delete_province, name='province-delete'),
]
