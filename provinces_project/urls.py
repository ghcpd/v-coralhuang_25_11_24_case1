from django.urls import path, include

urlpatterns = [
    path('provinces/', include('regions.urls')),
]
