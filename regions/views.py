"""
Views for the regions app.
"""
import json
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_http_methods
from .models import Province
from .services import get_all_provinces


@require_http_methods(["GET"])
def list_provinces(request):
    """
    GET /provinces/ - List all provinces (cached)
    
    Returns:
        JSON response with list of provinces
    """
    try:
        provinces = get_all_provinces()
        return JsonResponse({'provinces': provinces}, status=200)
    except Exception as e:
        return JsonResponse({'error': str(e)}, status=500)


@csrf_exempt
@require_http_methods(["POST"])
def create_province(request):
    """
    POST /provinces/ - Create a new province
    
    Request body:
        {"name": "Province Name"}
    
    Returns:
        JSON response with created province
    """
    try:
        data = json.loads(request.body)
        name = data.get('name')
        
        if not name:
            return JsonResponse({'error': 'Name is required'}, status=400)
        
        # Check if province already exists
        if Province.objects.filter(name=name).exists():
            return JsonResponse({'error': 'Province already exists'}, status=400)
        
        province = Province.objects.create(name=name)
        return JsonResponse({
            'id': province.id,
            'name': province.name
        }, status=201)
    
    except json.JSONDecodeError:
        return JsonResponse({'error': 'Invalid JSON'}, status=400)
    except Exception as e:
        return JsonResponse({'error': str(e)}, status=500)


@csrf_exempt
@require_http_methods(["PUT"])
def update_province(request, province_id):
    """
    PUT /provinces/<id>/ - Update a province
    
    Request body:
        {"name": "New Province Name"}
    
    Returns:
        JSON response with updated province
    """
    try:
        data = json.loads(request.body)
        name = data.get('name')
        
        if not name:
            return JsonResponse({'error': 'Name is required'}, status=400)
        
        try:
            province = Province.objects.get(id=province_id)
        except Province.DoesNotExist:
            return JsonResponse({'error': 'Province not found'}, status=404)
        
        # Check if another province with the same name exists
        if Province.objects.filter(name=name).exclude(id=province_id).exists():
            return JsonResponse({'error': 'Province name already exists'}, status=400)
        
        province.name = name
        province.save()
        
        return JsonResponse({
            'id': province.id,
            'name': province.name
        }, status=200)
    
    except json.JSONDecodeError:
        return JsonResponse({'error': 'Invalid JSON'}, status=400)
    except Exception as e:
        return JsonResponse({'error': str(e)}, status=500)


@csrf_exempt
@require_http_methods(["DELETE"])
def delete_province(request, province_id):
    """
    DELETE /provinces/<id>/ - Delete a province
    
    Returns:
        JSON response confirming deletion
    """
    try:
        try:
            province = Province.objects.get(id=province_id)
        except Province.DoesNotExist:
            return JsonResponse({'error': 'Province not found'}, status=404)
        
        province.delete()
        return JsonResponse({'message': 'Province deleted successfully'}, status=200)
    
    except Exception as e:
        return JsonResponse({'error': str(e)}, status=500)
