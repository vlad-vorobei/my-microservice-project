from django.contrib import admin
from .models import HealthCheck

@admin.register(HealthCheck)
class HealthCheckAdmin(admin.ModelAdmin):
    list_display = ['service', 'status', 'timestamp']
    list_filter = ['status', 'service']
    search_fields = ['service', 'status']
    readonly_fields = ['timestamp']


