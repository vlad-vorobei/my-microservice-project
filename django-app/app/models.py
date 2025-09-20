from django.db import models

class HealthCheck(models.Model):
    """Model for health check records"""
    timestamp = models.DateTimeField(auto_now_add=True)
    status = models.CharField(max_length=20, default='healthy')
    service = models.CharField(max_length=50, default='django-app')
    
    class Meta:
        ordering = ['-timestamp']
    
    def __str__(self):
        return f"{self.service} - {self.status} at {self.timestamp}"


