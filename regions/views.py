"""Views for regions app."""

import json
from django.http import JsonResponse
from django.views.decorators.http import require_http_methods
from .models import Province
from .cache import my_model_cache


@my_model_cache(key='provinces', timeout=3600)
def get_all_provinces():
    """Fetch all provinces (cached)."""
    return [
        {'id': p.id, 'name': p.name}
        for p in Province.objects.all()
    ]


@require_http_methods(["GET", "POST"])
def list_provinces(request):
    """
    GET /provinces/ - List all provinces (cached).
    POST /provinces/ - Create a new province.
    """
    if request.method == "GET":
        provinces = get_all_provinces()
        return JsonResponse({'provinces': provinces})
    
    elif request.method == "POST":
        try:
            data = json.loads(request.body)
            name = data.get('name', '').strip()
            if not name:
                return JsonResponse({'error': 'name is required'}, status=400)
            
            province = Province.objects.create(name=name)
            return JsonResponse(
                {'id': province.id, 'name': province.name},
                status=201
            )
        except json.JSONDecodeError:
            return JsonResponse({'error': 'Invalid JSON'}, status=400)
        except Exception as e:
            return JsonResponse({'error': str(e)}, status=400)


@require_http_methods(["PUT", "DELETE"])
def update_province(request, province_id):
    """
    PUT /provinces/<id>/ - Update a province.
    DELETE /provinces/<id>/ - Delete a province.
    """
    try:
        province = Province.objects.get(id=province_id)
        
        if request.method == "PUT":
            data = json.loads(request.body)
            name = data.get('name', '').strip()
            if not name:
                return JsonResponse({'error': 'name is required'}, status=400)
            
            province.name = name
            province.save()
            return JsonResponse({'id': province.id, 'name': province.name})
        
        elif request.method == "DELETE":
            province.delete()
            return JsonResponse({'status': 'deleted'}, status=200)
    
    except Province.DoesNotExist:
        return JsonResponse({'error': 'Not found'}, status=404)
    except json.JSONDecodeError:
        return JsonResponse({'error': 'Invalid JSON'}, status=400)
    except Exception as e:
        return JsonResponse({'error': str(e)}, status=400)
