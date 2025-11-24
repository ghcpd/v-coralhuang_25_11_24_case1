import json
from django.http import JsonResponse, HttpResponseNotAllowed
from django.views.decorators.csrf import csrf_exempt
from django.core.cache import cache
from .models import Province
from .cache_decorator import my_model_cache


def serialize_province(p):
    return {'id': p.id, 'name': p.name}


@my_model_cache(key='provinces', timeout=3600)
def get_all_provinces():
    return [serialize_province(p) for p in Province.objects.all()]


def provinces_list(request):
    if request.method == 'GET':
        return JsonResponse(get_all_provinces(), safe=False)
    return HttpResponseNotAllowed(['GET', 'POST'])


@csrf_exempt
def provinces_create(request):
    if request.method != 'POST':
        return HttpResponseNotAllowed(['POST'])
    data = json.loads(request.body.decode() or '{}')
    name = data.get('name')
    if not name:
        return JsonResponse({'error': 'name required'}, status=400)
    p = Province.objects.create(name=name)
    return JsonResponse({'id': p.id, 'name': p.name}, status=201)


@csrf_exempt
def provinces_detail(request, pk):
    try:
        p = Province.objects.get(pk=pk)
    except Province.DoesNotExist:
        return JsonResponse({'error': 'not found'}, status=404)

    if request.method == 'PUT':
        data = json.loads(request.body.decode() or '{}')
        name = data.get('name')
        if not name:
            return JsonResponse({'error': 'name required'}, status=400)
        p.name = name
        p.save()
        return JsonResponse({'id': p.id, 'name': p.name})

    if request.method == 'DELETE':
        p.delete()
        return JsonResponse({'deleted': True})

    return HttpResponseNotAllowed(['PUT', 'DELETE'])