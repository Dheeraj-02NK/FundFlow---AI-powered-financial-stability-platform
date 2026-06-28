from rest_framework import viewsets, permissions, status
from rest_framework.views import APIView
from rest_framework.response import Response
from django.contrib.auth.models import User
from django.db.models import Sum
from django.db.models.functions import TruncMonth
from decimal import Decimal
import datetime

from api.models import Income, Expense, EmergencyFund, StabilityMetrics, AIChatMessage
from api.serializers import (
    UserRegisterSerializer, UserSerializer,
    IncomeSerializer, ExpenseSerializer,
    EmergencyFundSerializer, StabilityMetricsSerializer,
    AIChatMessageSerializer
)
from api.services.stability_engine import calculate_metrics
from api.services.gemini_service import generate_coach_response


class RegisterView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request):
        serializer = UserRegisterSerializer(data=request.data)
        if serializer.is_valid():
            user = serializer.save()
            return Response({
                "user": UserSerializer(user).data,
                "message": "User registered successfully."
            }, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class UserProfileView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        serializer = UserSerializer(request.user)
        return Response(serializer.data)


class IncomeViewSet(viewsets.ModelViewSet):
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = IncomeSerializer

    def get_queryset(self):
        return Income.objects.filter(user=self.request.user)


class ExpenseViewSet(viewsets.ModelViewSet):
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = ExpenseSerializer

    def get_queryset(self):
        return Expense.objects.filter(user=self.request.user)


class EmergencyFundView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        ef, _ = EmergencyFund.objects.get_or_create(user=request.user)
        serializer = EmergencyFundSerializer(ef)
        return Response(serializer.data)

    def put(self, request):
        ef, _ = EmergencyFund.objects.get_or_create(user=request.user)
        serializer = EmergencyFundSerializer(ef, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            # Recalculate metrics since emergency fund target/current changed
            calculate_metrics(request.user)
            return Response(serializer.data)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class DashboardMetricsView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        user = request.user
        
        # 1. Trigger recalculation of stability scores
        metrics = calculate_metrics(user)
        
        # 2. Get Emergency Fund Status
        ef, _ = EmergencyFund.objects.get_or_create(user=user)
        
        # 3. Compile Income/Expense monthly graph data for last 6 months
        end_date = datetime.date.today()
        start_date = end_date - datetime.timedelta(days=180)
        
        incomes = Income.objects.filter(user=user, date__range=[start_date, end_date])
        expenses = Expense.objects.filter(user=user, date__range=[start_date, end_date])
        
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
        
        months_dict = {}
        for i in range(6):
            d = end_date - datetime.timedelta(days=30 * i)
            m_key = d.strftime('%Y-%m')
            months_dict[m_key] = {"month": m_key, "income": 0.0, "expense": 0.0}
            
        for item in income_by_month:
            if item['month']:
                m_key = item['month'].strftime('%Y-%m')
                if m_key in months_dict:
                    months_dict[m_key]['income'] = float(item['total'])
                    
        for item in expense_by_month:
            if item['month']:
                m_key = item['month'].strftime('%Y-%m')
                if m_key in months_dict:
                    months_dict[m_key]['expense'] = float(item['total'])
                    
        # Sort months chronologically
        chart_data = sorted(list(months_dict.values()), key=lambda x: x['month'])

        # Determine Risk Level based on stability score & runway
        risk_level = "High"
        if metrics.stability_score >= 80:
            risk_level = "Low"
        elif metrics.stability_score >= 50:
            risk_level = "Medium"

        return Response({
            "stability_score": float(metrics.stability_score),
            "volatility_score": float(metrics.volatility_score),
            "runway_months": float(metrics.runway_months),
            "best_month_amount": float(metrics.best_month_amount),
            "worst_month_amount": float(metrics.worst_month_amount),
            "monthly_average": float(metrics.monthly_average),
            "emergency_fund": {
                "target_amount": float(ef.target_amount),
                "current_amount": float(ef.current_amount),
                "progress_percentage": float(ef.current_amount / ef.target_amount * 100) if ef.target_amount > 0 else 100.0,
                "monthly_contribution": float(ef.monthly_contribution),
            },
            "risk_level": risk_level,
            "chart_data": chart_data
        })


class CashFlowForecastView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        user = request.user
        
        # Recalculate metrics first
        metrics = calculate_metrics(user)
        ef, _ = EmergencyFund.objects.get_or_create(user=user)
        
        # Starting capital = net accumulated savings or emergency fund current
        total_income = Income.objects.filter(user=user).aggregate(total=Sum('amount'))['total'] or Decimal('0.00')
        total_expense = Expense.objects.filter(user=user).aggregate(total=Sum('amount'))['total'] or Decimal('0.00')
        starting_cash = max(total_income - total_expense, ef.current_amount)
        
        # Averages
        avg_income = metrics.monthly_average
        best_income = metrics.best_month_amount
        worst_income = metrics.worst_month_amount
        
        # Average expense
        recent_expenses = Expense.objects.filter(user=user)
        expense_by_month = (
            recent_expenses.annotate(month=TruncMonth('date'))
            .values('month')
            .annotate(total=Sum('amount'))
        )
        expense_values = [float(item['total']) for item in expense_by_month if item['month']]
        avg_expense = Decimal(str(sum(expense_values) / len(expense_values))) if expense_values else Decimal('0.00')

        # Project 30, 60, 90 days
        # Base scenario (average monthly income and average expenses)
        base_30 = starting_cash + (avg_income - avg_expense) * Decimal('1.0')
        base_60 = starting_cash + (avg_income - avg_expense) * Decimal('2.0')
        base_90 = starting_cash + (avg_income - avg_expense) * Decimal('3.0')
        
        # Optimistic (best month income and average expenses)
        opt_30 = starting_cash + (best_income - avg_expense) * Decimal('1.0')
        opt_60 = starting_cash + (best_income - avg_expense) * Decimal('2.0')
        opt_90 = starting_cash + (best_income - avg_expense) * Decimal('3.0')
        
        # Pessimistic (worst month income and average expenses)
        pess_30 = starting_cash + (worst_income - avg_expense) * Decimal('1.0')
        pess_60 = starting_cash + (worst_income - avg_expense) * Decimal('2.0')
        pess_90 = starting_cash + (worst_income - avg_expense) * Decimal('3.0')

        # Create structured array for charts
        forecast_points = [
            {
                "day": 0,
                "base": float(starting_cash),
                "optimistic": float(starting_cash),
                "pessimistic": float(starting_cash)
            },
            {
                "day": 30,
                "base": float(max(0, base_30)),
                "optimistic": float(max(0, opt_30)),
                "pessimistic": float(max(0, pess_30))
            },
            {
                "day": 60,
                "base": float(max(0, base_60)),
                "optimistic": float(max(0, opt_60)),
                "pessimistic": float(max(0, pess_60))
            },
            {
                "day": 90,
                "base": float(max(0, base_90)),
                "optimistic": float(max(0, opt_90)),
                "pessimistic": float(max(0, pess_90))
            }
        ]

        return Response({
            "starting_cash": float(starting_cash),
            "monthly_average_income": float(avg_income),
            "monthly_average_expense": float(avg_expense),
            "forecast": forecast_points
        })


class AICoachChatView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        messages = AIChatMessage.objects.filter(user=request.user).order_by('created_at')
        serializer = AIChatMessageSerializer(messages, many=True)
        return Response(serializer.data)

    def post(self, request):
        user_message = request.data.get('message', '').strip()
        if not user_message:
            return Response({"error": "Message is required."}, status=status.HTTP_400_BAD_REQUEST)
        
        ai_response = generate_coach_response(request.user, user_message)
        
        return Response({
            "user_message": user_message,
            "ai_response": ai_response
        }, status=status.HTTP_200_OK)
