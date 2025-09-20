from django.http import JsonResponse
from django.shortcuts import render
import os

def index(request):
    """Main page view"""
    return render(request, 'index.html', {
        'title': 'My Microservice Project',
        'environment': os.getenv('ENVIRONMENT', 'development'),
        'version': os.getenv('VERSION', '1.0.0')
    })

def health(request):
    """Health check endpoint"""
    return JsonResponse({
        'status': 'healthy',
        'service': 'django-app',
        'version': os.getenv('VERSION', '1.0.0'),
        'environment': os.getenv('ENVIRONMENT', 'development')
    })

def api(request):
    """API endpoint"""
    return JsonResponse({
        'message': 'Hello from Django Microservice!',
        'endpoints': [
            '/',
            '/health',
            '/api'
        ]
    })


