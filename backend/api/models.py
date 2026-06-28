from django.db import models
from django.contrib.auth.models import User

class Income(models.Model):
    CATEGORY_CHOICES = [
        ('freelance', 'Freelance / Consulting'),
        ('gig_work', 'Gig Work'),
        ('salary', 'Regular Salary'),
        ('investment', 'Investment'),
        ('other', 'Other Income'),
    ]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='incomes')
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    category = models.CharField(max_length=50, choices=CATEGORY_CHOICES, default='other')
    date = models.DateField()
    source = models.CharField(max_length=100, blank=True, null=True)
    description = models.TextField(blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-date', '-created_at']

    def __str__(self):
        return f"{self.user.username} - {self.category} - {self.amount}"


class Expense(models.Model):
    CATEGORY_CHOICES = [
        ('housing', 'Housing / Rent'),
        ('utilities', 'Utilities'),
        ('groceries', 'Groceries'),
        ('transportation', 'Transportation'),
        ('insurance', 'Insurance'),
        ('healthcare', 'Healthcare'),
        ('entertainment', 'Entertainment'),
        ('business', 'Business Expense'),
        ('other', 'Other Expense'),
    ]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='expenses')
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    category = models.CharField(max_length=50, choices=CATEGORY_CHOICES, default='other')
    date = models.DateField()
    description = models.TextField(blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-date', '-created_at']

    def __str__(self):
        return f"{self.user.username} - {self.category} - {self.amount}"


class EmergencyFund(models.Model):
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='emergency_fund')
    target_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0.00)
    current_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0.00)
    monthly_contribution = models.DecimalField(max_digits=12, decimal_places=2, default=0.00)
    target_date = models.DateField(null=True, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.username} - Emergency Fund: {self.current_amount}/{self.target_amount}"


class StabilityMetrics(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='stability_metrics')
    stability_score = models.DecimalField(max_digits=5, decimal_places=2) # 0 to 100
    volatility_score = models.DecimalField(max_digits=5, decimal_places=2) # 0 to 100
    monthly_average = models.DecimalField(max_digits=12, decimal_places=2)
    runway_months = models.DecimalField(max_digits=5, decimal_places=2)
    best_month_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0.00)
    worst_month_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0.00)
    calculated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-calculated_at']

    def __str__(self):
        return f"{self.user.username} - Stability: {self.stability_score} - Calculated: {self.calculated_at}"


class AIChatMessage(models.Model):
    ROLE_CHOICES = [
        ('user', 'User'),
        ('model', 'AI Assistant'),
    ]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='chat_messages')
    role = models.CharField(max_length=10, choices=ROLE_CHOICES)
    content = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['created_at']

    def __str__(self):
        return f"{self.user.username} - {self.role}: {self.content[:30]}..."
