import json
from django.http import JsonResponse, HttpResponseNotAllowed, HttpResponseBadRequest, HttpResponseNotFound
from django.views.decorators.csrf import csrf_exempt
from django.db import IntegrityError
from .models import Province
from .services import get_all_provinces


def _parse_body(request):
    if not request.body:
        return {}
    try:
        return json.loads(request.body.decode('utf-8'))
    except json.JSONDecodeError:
        return None


@csrf_exempt
def provinces_collection(request):
    if request.method == 'GET':
        data = get_all_provinces()
        return JsonResponse(data, safe=False)
    elif request.method == 'POST':
        body = _parse_body(request)
        if body is None:
            return HttpResponseBadRequest('Invalid JSON')
        name = body.get('name')
        if not name:
            return HttpResponseBadRequest('"name" is required')
        try:
            province = Province.objects.create(name=name)
        except IntegrityError:
            return HttpResponseBadRequest('Province with this name already exists')
        return JsonResponse({'id': province.id, 'name': province.name}, status=201)
    else:
        return HttpResponseNotAllowed(['GET', 'POST'])


@csrf_exempt
def province_detail(request, pk):
    try:
        province = Province.objects.get(pk=pk)
    except Province.DoesNotExist:
        return HttpResponseNotFound('Province not found')

    if request.method == 'GET':
        return JsonResponse({'id': province.id, 'name': province.name})
    elif request.method == 'PUT':
        body = _parse_body(request)
        if body is None:
            return HttpResponseBadRequest('Invalid JSON')
        name = body.get('name')
        if not name:
            return HttpResponseBadRequest('"name" is required')
        province.name = name
        try:
            province.save()
        except IntegrityError:
            return HttpResponseBadRequest('Province with this name already exists')
        return JsonResponse({'id': province.id, 'name': province.name})
    elif request.method == 'DELETE':
        province.delete()
        return JsonResponse({}, status=204)
    else:
        return HttpResponseNotAllowed(['GET', 'PUT', 'DELETE'])
