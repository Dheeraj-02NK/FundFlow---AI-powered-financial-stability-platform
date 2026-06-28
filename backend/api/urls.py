from django.urls import path, include
from rest_framework.routers import DefaultRouter
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from api.views import (
    RegisterView, UserProfileView,
    IncomeViewSet, ExpenseViewSet,
    EmergencyFundView, DashboardMetricsView,
    CashFlowForecastView, AICoachChatView
)

router = DefaultRouter()
router.register('income', IncomeViewSet, basename='income')
router.register('expense', ExpenseViewSet, basename='expense')

urlpatterns = [
    path('auth/register/', RegisterView.as_view(), name='auth_register'),
    path('auth/login/', TokenObtainPairView.as_view(), name='token_obtain_pair'),
    path('auth/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path('auth/me/', UserProfileView.as_view(), name='user_profile'),
    path('', include(router.urls)),
    path('emergency-fund/', EmergencyFundView.as_view(), name='emergency_fund'),
    path('dashboard/', DashboardMetricsView.as_view(), name='dashboard_metrics'),
    path('forecast/', CashFlowForecastView.as_view(), name='cash_flow_forecast'),
    path('ai/coach/', AICoachChatView.as_view(), name='ai_coach_chat'),
]
