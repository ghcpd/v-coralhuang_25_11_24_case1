import json
from django.http import JsonResponse, HttpResponseNotAllowed, HttpResponse, HttpResponseBadRequest
from django.views.decorators.csrf import csrf_exempt
from django.shortcuts import get_object_or_404

from .services import get_all_provinces
from .models import Province


def provinces_root(request):
    # Single handler for GET (list) and POST (create)
    if request.method == 'GET':
        data = get_all_provinces()
        return JsonResponse(data, safe=False)

    if request.method == 'POST':
        return provinces_create(request)

    return HttpResponseNotAllowed(['GET', 'POST'])


@csrf_exempt
def provinces_create(request):
    if request.method != 'POST':
        return HttpResponseNotAllowed(['POST'])

    try:
        body = json.loads(request.body or b'{}')
    except Exception:
        return HttpResponseBadRequest('Invalid JSON')

    name = body.get('name')
    if not name:
        return HttpResponseBadRequest('Missing name')

    p = Province.objects.create(name=name)
    return JsonResponse({'id': p.id, 'name': p.name}, status=201)


@csrf_exempt
def province_detail(request, pk: int):
    prov = get_object_or_404(Province, pk=pk)

    if request.method == 'GET':
        return JsonResponse({'id': prov.id, 'name': prov.name})

    if request.method == 'PUT':
        try:
            body = json.loads(request.body or b'{}')
        except Exception:
            return HttpResponseBadRequest('Invalid JSON')
        name = body.get('name')
        if not name:
            return HttpResponseBadRequest('Missing name')
        prov.name = name
        prov.save()
        return JsonResponse({'id': prov.id, 'name': prov.name})

    if request.method == 'DELETE':
        prov.delete()
        return HttpResponse(status=204)

    return HttpResponseNotAllowed(['GET', 'PUT', 'DELETE'])
