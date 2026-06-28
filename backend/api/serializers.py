from rest_framework import serializers
from django.contrib.auth.models import User
from api.models import Income, Expense, EmergencyFund, StabilityMetrics, AIChatMessage

class UserRegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, required=True, style={'input_type': 'password'})
    first_name = serializers.CharField(required=True)
    last_name = serializers.CharField(required=True)

    class Meta:
        model = User
        fields = ['username', 'email', 'password', 'first_name', 'last_name']
        extra_kwargs = {
            'email': {'required': True},
        }

    def validate_email(self, value):
        if User.objects.filter(email=value).exists():
            raise serializers.ValidationError("A user with this email already exists.")
        return value

    def create(self, validated_data):
        # We use email as username to keep login simple
        user = User.objects.create_user(
            username=validated_data['email'],
            email=validated_data['email'],
            password=validated_data['password'],
            first_name=validated_data['first_name'],
            last_name=validated_data['last_name']
        )
        # Create empty emergency fund default profile
        EmergencyFund.objects.create(user=user)
        return user


class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['id', 'username', 'email', 'first_name', 'last_name']


class IncomeSerializer(serializers.ModelSerializer):
    user = serializers.PrimaryKeyRelatedField(read_only=True)
    category_display = serializers.CharField(source='get_category_display', read_only=True)

    class Meta:
        model = Income
        fields = ['id', 'user', 'amount', 'category', 'category_display', 'date', 'source', 'description', 'created_at']

    def create(self, validated_data):
        user = self.context['request'].user
        return Income.objects.create(user=user, **validated_data)


class ExpenseSerializer(serializers.ModelSerializer):
    user = serializers.PrimaryKeyRelatedField(read_only=True)
    category_display = serializers.CharField(source='get_category_display', read_only=True)

    class Meta:
        model = Expense
        fields = ['id', 'user', 'amount', 'category', 'category_display', 'date', 'description', 'created_at']

    def create(self, validated_data):
        user = self.context['request'].user
        return Expense.objects.create(user=user, **validated_data)


class EmergencyFundSerializer(serializers.ModelSerializer):
    user = serializers.PrimaryKeyRelatedField(read_only=True)
    progress_percentage = serializers.SerializerMethodField()

    class Meta:
        model = EmergencyFund
        fields = ['id', 'user', 'target_amount', 'current_amount', 'monthly_contribution', 'target_date', 'progress_percentage', 'updated_at']

    def get_progress_percentage(self, obj):
        if obj.target_amount > 0:
            return round((obj.current_amount / obj.target_amount) * 100, 2)
        return 100.0


class StabilityMetricsSerializer(serializers.ModelSerializer):
    class Meta:
        model = StabilityMetrics
        fields = ['id', 'stability_score', 'volatility_score', 'monthly_average', 'runway_months', 'best_month_amount', 'worst_month_amount', 'calculated_at']


class AIChatMessageSerializer(serializers.ModelSerializer):
    class Meta:
        model = AIChatMessage
        fields = ['id', 'role', 'content', 'created_at']
