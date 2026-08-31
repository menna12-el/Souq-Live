import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/providers/app_settings_provider.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/domain/entities/daily_summary.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/repositories/summary_repository.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/features/owner/presentation/expenses_view.dart';
import 'package:souq_live_app/features/owner/presentation/analytics_view.dart';
import 'package:souq_live_app/features/owner/presentation/alerts_view.dart';
import 'package:souq_live_app/features/warehouse/presentation/warehouse_all_products_screen.dart';
import 'package:souq_live_app/core/utils/biometric_dialog.dart';
import 'package:fl_chart/fl_chart.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> views = [
      const _OverviewTab(),
      const WarehouseAllProductsScreen(),
      const ExpensesView(),
      const AnalyticsView(),
      const AlertsView(),
    ];

    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    final List<String> titles = [
      isAr ? 'أداء الأعمال والنشاط' : 'Business Performance',
      isAr ? 'كتالوج المنتجات والأسعار' : 'Products & Catalog',
      isAr ? 'المصروفات التشغيلية' : 'Operating Expenses',
      isAr ? 'التحليلات والرؤى' : 'Insights & Performance',
      isAr ? 'التنبيهات التشغيلية' : 'Operational Alerts',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        actions: [
          IconButton(
            icon: const Icon(Icons.fingerprint),
            onPressed: () => showBiometricSettingsDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.language),
            onPressed: () {
              context.read<AppSettingsProvider>().toggleLocale();
            },
          ),
          IconButton(
            icon: const Icon(Icons.brightness_6),
            onPressed: () {
              context.read<AppSettingsProvider>().toggleThemeMode();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthService>().signOut(),
          ),
        ],
      ),
      body: views[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.analytics_outlined),
            activeIcon: const Icon(Icons.analytics),
            label: isAr ? 'نظرة عامة' : 'Overview',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.inventory_2_outlined),
            activeIcon: const Icon(Icons.inventory_2),
            label: isAr ? 'المنتجات' : 'Products',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.attach_money_outlined),
            activeIcon: const Icon(Icons.attach_money),
            label: isAr ? 'المصروفات' : 'Expenses',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.leaderboard_outlined),
            activeIcon: const Icon(Icons.leaderboard),
            label: isAr ? 'التحليلات' : 'Analytics',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.notifications_active_outlined),
            activeIcon: const Icon(Icons.notifications_active),
            label: isAr ? 'التنبيهات' : 'Alerts',
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatefulWidget {
  const _OverviewTab();

  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> {
  final DateTime _currentMonth = DateTime.now();

  Future<void> _triggerRebuild() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
    );

    if (pickedDate != null && mounted) {
      final dateKey = AppDateUtils.toDateKey(pickedDate);

      try {
        final summaryRepo = context.read<SummaryRepository>();
        await summaryRepo.rebuildSummary(dateKey);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // watchMonthlySummaries()/watchTodaySummary() are live Firestore
            // streams, so the report card and chart below will update on
            // their own as soon as the backend finishes the rebuild — no
            // manual refresh or artificial delay needed.
            content: Text('Requested summary rebuild for $dateKey.'),
            backgroundColor: AppColors.primary,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Rebuild request failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryRepo = context.read<SummaryRepository>();
    final productRepo = context.read<ProductRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section 1: Real-time Today metrics
          Text(
            isAr ? 'الأداء المباشر (اليوم)' : 'Live Performance (Today)',
            style: AppTypography.headlineSmall,
          ),
          const SizedBox(height: AppDimensions.sm),
          StreamBuilder<DailySummary?>(
            stream: summaryRepo.watchTodaySummary(),
            builder: (context, snapshot) {
              final today = snapshot.data;
              final revenue = today?.revenue ?? 0;
              final profit = today?.profit ?? 0;

              return Row(
                children: [
                  Expanded(
                    child: _LiveMetricCard(
                      key: const ValueKey('ownerRevenueCard'),
                      title: isAr ? 'إيرادات اليوم' : 'Revenue Today',
                      value: Money.formatEGP(revenue, locale: lang),
                      icon: Icons.trending_up,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: _LiveMetricCard(
                      key: const ValueKey('ownerProfitCard'),
                      title: isAr ? 'أرباح اليوم' : 'Profit Today',
                      value: Money.formatEGP(profit, locale: lang),
                      icon: Icons.monetization_on,
                      color: AppColors.accentDark,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppDimensions.lg),
          Text(
            isAr ? 'تقارير التجميع الشهري' : 'Monthly Aggregate Reports',
            style: AppTypography.headlineSmall,
          ),
          const SizedBox(height: AppDimensions.sm),
          StreamBuilder<List<DailySummary>>(
            stream: summaryRepo.watchMonthlySummaries(_currentMonth.year, _currentMonth.month),
            builder: (context, summarySnapshot) {
              final isLoading = summarySnapshot.connectionState == ConnectionState.waiting;
              final summaries = List<DailySummary>.from(summarySnapshot.data ?? const []);

              return StreamBuilder<List<Product>>(
                stream: productRepo.watchProducts(),
                builder: (context, productSnapshot) {
                  final inventoryCostValue = (productSnapshot.data ?? const [])
                      .fold<int>(0, (sum, p) => sum + p.stockValue);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildMonthlyReportCard(isAr, lang, summaries, inventoryCostValue),
                      const SizedBox(height: AppDimensions.lg),
                      Text(
                        isAr ? 'اتجاه المبيعات (الشهر الحالي)' : 'Sales Trend (Current Month)',
                        style: AppTypography.headlineSmall,
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      _buildChartContainer(isAr, isLoading, summaries),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: AppDimensions.lg),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.md),
              child: Row(
                children: [
                  const Icon(Icons.healing_outlined, color: AppColors.accent),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'أداة إعادة بناء التقارير' : 'Summary Rebuild Tool',
                          style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          isAr ? 'إعادة حساب المبيعات اليومية من سجلات الفواتير المباشرة.' : 'Reconstruct daily reports from raw transaction streams.',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _triggerRebuild,
                    child: Text(isAr ? 'إعادة بناء' : 'Rebuild'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyReportCard(
    bool isAr,
    String lang,
    List<DailySummary> monthlySummaries,
    int inventoryCostValue,
  ) {
    int totalRev = 0;
    int totalCost = 0;
    int totalProfit = 0;
    int totalExp = 0;

    for (final day in monthlySummaries) {
      totalRev += day.revenue;
      totalCost += day.cost;
      totalProfit += day.profit;
      totalExp += day.expenses;
    }

    final net = totalProfit - totalExp;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          children: [
            _ReportRow(
              label: isAr ? 'إجمالي الإيرادات' : 'Total Revenue',
              value: Money.formatEGP(totalRev, locale: lang),
              isBold: true,
            ),
            const Divider(),
            _ReportRow(
              label: isAr ? 'إجمالي تكلفة المنتجات' : 'Total Product Cost',
              value: Money.formatEGP(totalCost, locale: lang),
            ),
            _ReportRow(
              label: isAr ? 'مجمل أرباح المنتجات' : 'Product Gross Profit',
              value: Money.formatEGP(totalProfit, locale: lang),
              color: AppColors.success,
            ),
            _ReportRow(
              label: isAr ? 'المصروفات التشغيلية' : 'Operating Expenses',
              value: Money.formatEGP(totalExp, locale: lang),
              color: AppColors.error,
            ),
            const Divider(),
            _ReportRow(
              label: isAr ? 'صافي الربح' : 'Net Profit',
              value: Money.formatEGP(net, locale: lang),
              isBold: true,
              color: net >= 0 ? AppColors.success : AppColors.error,
            ),
            const Divider(),
            _ReportRow(
              label: isAr ? 'تقييم المخزون الإجمالي (بالتكلفة)' : 'Total Inventory Valuation (Cost)',
              value: Money.formatEGP(inventoryCostValue, locale: lang),
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartContainer(bool isAr, bool isLoading, List<DailySummary> monthlySummaries) {
    if (isLoading && monthlySummaries.isEmpty) {
      return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
    }

    if (monthlySummaries.isEmpty) {
      return Card(
        child: SizedBox(
          height: 150,
          child: Center(
            child: Text(
              isAr ? 'لا تتوفر ملخصات يومية لهذا الشهر.' : 'No daily summary data available for this month.',
            ),
          ),
        ),
      );
    }

    // Prepare chart spots
    final sortedSummaries = List<DailySummary>.from(monthlySummaries)
      ..sort((a, b) => a.id.compareTo(b.id));
    final List<FlSpot> spots = [];

    for (int i = 0; i < sortedSummaries.length; i++) {
      final day = sortedSummaries[i];
      final dayNum = int.tryParse(day.id.split('-').last) ?? i;
      spots.add(FlSpot(dayNum.toDouble(), day.revenue / 100.0)); // Revenue in EGP
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.md),
        child: SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Theme.of(context).colorScheme.primary,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _LiveMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: AppDimensions.xs),
            Text(
              value,
              style: AppTypography.kpiMedium.copyWith(color: color, fontSize: 20),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(title, style: AppTypography.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? color;

  const _ReportRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: color)
        : AppTypography.bodyMedium.copyWith(color: color);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(label, style: style, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          Text(value, style: style),
        ],
      ),
    );
  }
}