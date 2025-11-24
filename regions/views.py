from django.http import JsonResponse, HttpResponseNotAllowed, HttpResponseNotFound, HttpResponse
from django.views.decorators.csrf import csrf_exempt
from django.shortcuts import get_object_or_404
import json

from .models import Province
from .services import get_all_provinces


def list_provinces(request):
    if request.method != 'GET':
        return HttpResponseNotAllowed(['GET'])
    provinces = get_all_provinces()
    return JsonResponse(provinces, safe=False)


@csrf_exempt
def create_province(request):
    if request.method != 'POST':
        return HttpResponseNotAllowed(['POST'])
    data = json.loads(request.body.decode('utf-8')) if request.body else {}
    name = data.get('name')
    if not name:
        return JsonResponse({'error': 'Missing name'}, status=400)
    p = Province.objects.create(name=name)
    return JsonResponse({'id': p.id, 'name': p.name}, status=201)


@csrf_exempt
def update_province(request, pk):
    if request.method not in ('PUT', 'PATCH'):
        return HttpResponseNotAllowed(['PUT', 'PATCH'])
    p = get_object_or_404(Province, id=pk)
    data = json.loads(request.body.decode('utf-8')) if request.body else {}
    name = data.get('name')
    if name:
        p.name = name
        p.save()
    return JsonResponse({'id': p.id, 'name': p.name})


@csrf_exempt
def delete_province(request, pk):
    if request.method != 'DELETE':
        return HttpResponseNotAllowed(['DELETE'])
    p = get_object_or_404(Province, id=pk)
    p.delete()
    return HttpResponse(status=204)
