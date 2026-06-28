import os
import django
import datetime
from decimal import Decimal

# Set up Django environment
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'flowfund.settings')
django.setup()

from django.contrib.auth.models import User
from api.models import Income, Expense, EmergencyFund, AIChatMessage
from api.services.stability_engine import calculate_metrics

def populate():
    print("Starting database population...")
    
    # 1. Create Test User
    email = "test@flowfund.com"
    user, created = User.objects.get_or_create(username=email, email=email)
    if created:
        user.set_password("password123")
        user.first_name = "Alex"
        user.last_name = "Gigworker"
        user.save()
        print(f"Created test user: {email} / password123")
    else:
        print(f"Test user already exists: {email}")

    # Clear previous entries to prevent duplicate populating
    Income.objects.filter(user=user).delete()
    Expense.objects.filter(user=user).delete()
    EmergencyFund.objects.filter(user=user).delete()
    AIChatMessage.objects.filter(user=user).delete()

    # 2. Add Volatile Income (Last 6 Months)
    # January
    Income.objects.create(user=user, amount=Decimal('3200.00'), category='gig_work', date=datetime.date(2026, 1, 15), source='Uber / Upwork')
    Income.objects.create(user=user, amount=Decimal('1500.00'), category='freelance', date=datetime.date(2026, 1, 28), source='Consulting Client A')
    
    # February (A very low month)
    Income.objects.create(user=user, amount=Decimal('1400.00'), category='gig_work', date=datetime.date(2026, 2, 10), source='Uber Delivery')
    
    # March (Normal month)
    Income.objects.create(user=user, amount=Decimal('3500.00'), category='gig_work', date=datetime.date(2026, 3, 12), source='Fiverr Projects')
    Income.objects.create(user=user, amount=Decimal('2200.00'), category='freelance', date=datetime.date(2026, 3, 25), source='Consulting Client B')
    
    # April (A very high month - Best month)
    Income.objects.create(user=user, amount=Decimal('6200.00'), category='freelance', date=datetime.date(2026, 4, 5), source='Retainer Client C')
    Income.objects.create(user=user, amount=Decimal('2500.00'), category='gig_work', date=datetime.date(2026, 4, 20), source='Contract work')

    # May (Normal month)
    Income.objects.create(user=user, amount=Decimal('3100.00'), category='gig_work', date=datetime.date(2026, 5, 14), source='Fiverr')
    Income.objects.create(user=user, amount=Decimal('1200.00'), category='investment', date=datetime.date(2026, 5, 30), source='Dividend Payout')

    # June (Current month)
    Income.objects.create(user=user, amount=Decimal('2800.00'), category='gig_work', date=datetime.date(2026, 6, 10), source='Uber / Fiverr')
    Income.objects.create(user=user, amount=Decimal('1500.00'), category='freelance', date=datetime.date(2026, 6, 14), source='Consulting Client A')

    print("Populated volatile income entries.")

    # 3. Add Expenses (Relatively flat and fixed)
    categories = ['housing', 'utilities', 'groceries', 'transportation', 'entertainment', 'other']
    
    for month in range(1, 7):
        # Rent (Fixed)
        Expense.objects.create(user=user, amount=Decimal('1200.00'), category='housing', date=datetime.date(2026, month, 1), description='Monthly Rent')
        # Utilities
        Expense.objects.create(user=user, amount=Decimal('220.00'), category='utilities', date=datetime.date(2026, month, 5), description='Electric/Water/Wifi')
        # Groceries
        Expense.objects.create(user=user, amount=Decimal('380.00'), category='groceries', date=datetime.date(2026, month, 10), description='Supermarket Groceries')
        # Transport
        Expense.objects.create(user=user, amount=Decimal('160.00'), category='transportation', date=datetime.date(2026, month, 15), description='Fuel & Public Transit')
        # Business/Other expenses
        Expense.objects.create(user=user, amount=Decimal('300.00'), category='business' if month % 2 == 0 else 'entertainment', date=datetime.date(2026, month, 22), description='Software Subscriptions' if month % 2 == 0 else 'Dining out')

    print("Populated monthly expense entries.")

    # 4. Set Emergency Fund Target
    ef = EmergencyFund.objects.create(
        user=user,
        target_amount=Decimal('12000.00'),
        current_amount=Decimal('3500.00'),
        monthly_contribution=Decimal('300.00'),
        target_date=datetime.date(2027, 6, 15)
    )
    print(f"Created emergency fund target: ${ef.target_amount} (Current savings: ${ef.current_amount})")

    # 5. Populate stability score
    metrics = calculate_metrics(user)
    print(f"Calculated initial Stability Metrics: Score={metrics.stability_score:.2f}, Volatility={metrics.volatility_score:.2f}")

    # 6. Add initial coach messages
    AIChatMessage.objects.create(
        user=user,
        role='model',
        content="Welcome to your **FlowFund AI Coach**, Alex! I've loaded your financial profile.\n\n"
                "I notice your **Stability Score is {:.1f}/100** and your monthly income is quite volatile. "
                "How can I help you optimize your cash runway or emergency planning today?".format(metrics.stability_score)
    )
    print("Added default AI coach welcome message.")
    print("Database seeding completed successfully.")

if __name__ == "__main__":
    populate()
