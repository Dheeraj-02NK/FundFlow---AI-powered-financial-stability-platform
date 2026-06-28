import datetime
import math
from decimal import Decimal
from django.db.models import Sum
from django.db.models.functions import TruncMonth
from django.contrib.auth.models import User
from api.models import Income, Expense, EmergencyFund, StabilityMetrics

def calculate_metrics(user: User):
    # Get all incomes and expenses
    incomes = Income.objects.filter(user=user)
    expenses = Expense.objects.filter(user=user)

    # 1. Calculate Monthly Incomes & Expenses
    income_by_month = (
        incomes.annotate(month=TruncMonth('date'))
        .values('month')
        .annotate(total=Sum('amount'))
        .order_by('month')
    )
    expense_by_month = (
        expenses.annotate(month=TruncMonth('date'))
        .values('month')
        .annotate(total=Sum('amount'))
        .order_by('month')
    )

    income_map = {item['month'].strftime('%Y-%m'): Decimal(item['total']) for item in income_by_month if item['month']}
    expense_map = {item['month'].strftime('%Y-%m'): Decimal(item['total']) for item in expense_by_month if item['month']}

    # Get union of all months
    all_months = sorted(list(set(list(income_map.keys()) + list(expense_map.keys()))))

    # If no data at all, return default metrics
    if not all_months:
        return create_default_metrics(user)

    # Income lists for stats
    income_values = [income_map.get(m, Decimal('0.00')) for m in all_months]
    expense_values = [expense_map.get(m, Decimal('0.00')) for m in all_months]

    # Best, Worst, Average Income
    best_month_amount = max(income_values) if income_values else Decimal('0.00')
    worst_month_amount = min(income_values) if income_values else Decimal('0.00')
    monthly_average = sum(income_values) / len(income_values) if income_values else Decimal('0.00')
    monthly_expense_average = sum(expense_values) / len(expense_values) if expense_values else Decimal('0.00')

    # 2. Volatility Score calculation
    # We calculate Coefficient of Variation (CV) of income: standard_deviation / mean
    if len(income_values) > 1 and monthly_average > 0:
        variance = sum((x - monthly_average) ** 2 for x in income_values) / (len(income_values) - 1)
        std_dev = Decimal(str(math.sqrt(float(variance))))
        cv = std_dev / monthly_average
        volatility_score = min(cv * Decimal('100.00'), Decimal('100.00'))
    else:
        volatility_score = Decimal('100.00') if len(income_values) == 1 and income_values[0] == 0 else Decimal('0.00')

    # 3. Runway months
    # Net cumulative savings
    total_income = sum(incomes.values_list('amount', flat=True)) or 0
    total_expense = sum(expenses.values_list('amount', flat=True)) or 0
    net_savings = Decimal(str(total_income)) - Decimal(str(total_expense))

    if monthly_expense_average > 0:
        # If user has positive savings, runway is savings / monthly expenses
        # Otherwise, if they have an emergency fund, use that.
        ef_fund, _ = EmergencyFund.objects.get_or_create(user=user)
        available_cash = max(net_savings, ef_fund.current_amount)
        runway_months = available_cash / monthly_expense_average
    else:
        runway_months = Decimal('12.00') # default cap if no expenses

    runway_months = min(runway_months, Decimal('99.99'))
    if runway_months < 0:
        runway_months = Decimal('0.00')

    # 4. Emergency Fund progress
    ef_fund, _ = EmergencyFund.objects.get_or_create(user=user)
    if ef_fund.target_amount > 0:
        ef_progress = (ef_fund.current_amount / ef_fund.target_amount) * Decimal('100.00')
        ef_progress = min(ef_progress, Decimal('100.00'))
    else:
        ef_progress = Decimal('100.00')

    # 5. Stability Score
    # Composite: 40% income consistency, 30% runway, 30% emergency fund readiness
    consistency_component = Decimal('100.00') - volatility_score
    runway_component = min(runway_months * Decimal('15.00'), Decimal('100.00')) # reaches max score at 6.6 months
    ef_component = ef_progress

    stability_score = (
        consistency_component * Decimal('0.40') +
        runway_component * Decimal('0.30') +
        ef_component * Decimal('0.30')
    )
    stability_score = max(Decimal('0.00'), min(stability_score, Decimal('100.00')))

    # Save to StabilityMetrics
    metrics = StabilityMetrics.objects.create(
        user=user,
        stability_score=stability_score,
        volatility_score=volatility_score,
        monthly_average=monthly_average,
        runway_months=runway_months,
        best_month_amount=best_month_amount,
        worst_month_amount=worst_month_amount
    )
    return metrics

def create_default_metrics(user: User):
    metrics = StabilityMetrics.objects.create(
        user=user,
        stability_score=Decimal('50.00'),
        volatility_score=Decimal('0.00'),
        monthly_average=Decimal('0.00'),
        runway_months=Decimal('0.00'),
        best_month_amount=Decimal('0.00'),
        worst_month_amount=Decimal('0.00')
    )
    return metrics
