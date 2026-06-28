class DashboardMetrics {
  final double stabilityScore;
  final double volatilityScore;
  final double runwayMonths;
  final double bestMonthAmount;
  final double worstMonthAmount;
  final double monthlyAverage;
  final String riskLevel;
  final EmergencyFundSummary emergencyFund;
  final List<MonthlyChartPoint> chartData;

  DashboardMetrics({
    required this.stabilityScore,
    required this.volatilityScore,
    required this.runwayMonths,
    required this.bestMonthAmount,
    required this.worstMonthAmount,
    required this.monthlyAverage,
    required this.riskLevel,
    required this.emergencyFund,
    required this.chartData,
  });

  factory DashboardMetrics.fromJson(Map<String, dynamic> json) {
    return DashboardMetrics(
      stabilityScore: (json['stability_score'] as num).toDouble(),
      volatilityScore: (json['volatility_score'] as num).toDouble(),
      runwayMonths: (json['runway_months'] as num).toDouble(),
      bestMonthAmount: (json['best_month_amount'] as num).toDouble(),
      worstMonthAmount: (json['worst_month_amount'] as num).toDouble(),
      monthlyAverage: (json['monthly_average'] as num).toDouble(),
      riskLevel: json['risk_level'] as String,
      emergencyFund: EmergencyFundSummary.fromJson(json['emergency_fund'] as Map<String, dynamic>),
      chartData: (json['chart_data'] as List)
          .map((item) => MonthlyChartPoint.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class EmergencyFundSummary {
  final double targetAmount;
  final double currentAmount;
  final double progressPercentage;
  final double monthlyContribution;

  EmergencyFundSummary({
    required this.targetAmount,
    required this.currentAmount,
    required this.progressPercentage,
    required this.monthlyContribution,
  });

  factory EmergencyFundSummary.fromJson(Map<String, dynamic> json) {
    return EmergencyFundSummary(
      targetAmount: (json['target_amount'] as num).toDouble(),
      currentAmount: (json['current_amount'] as num).toDouble(),
      progressPercentage: (json['progress_percentage'] as num).toDouble(),
      monthlyContribution: (json['monthly_contribution'] as num).toDouble(),
    );
  }
}

class MonthlyChartPoint {
  final String month;
  final double income;
  final double expense;

  MonthlyChartPoint({
    required this.month,
    required this.income,
    required this.expense,
  });

  factory MonthlyChartPoint.fromJson(Map<String, dynamic> json) {
    return MonthlyChartPoint(
      month: json['month'] as String,
      income: (json['income'] as num).toDouble(),
      expense: (json['expense'] as num).toDouble(),
    );
  }
}
