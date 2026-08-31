import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/domain/entities/sale.dart';
import 'package:souq_live_app/domain/entities/app_user.dart';
import 'package:souq_live_app/domain/repositories/sale_repository.dart';
import 'package:souq_live_app/domain/repositories/user_repository.dart';

class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key});

  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  bool _isLoading = false;
  List<Sale> _sales = [];
  List<AppUser> _cashiers = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final saleRepo = context.read<SaleRepository>();
      final userRepo = context.read<UserRepository>();

      final salesList = await saleRepo.getSalesByDateRange(_startDate, _endDate);
      final cashiersList = await userRepo.getCashiers();

      setState(() {
        _sales = salesList;
        _cashiers = cashiersList;
      });
    } catch (e) {
      debugPrint('Error fetching analytics data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 2)),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _fetchData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final Map<String, int> productQuantities = {};
    for (final sale in _sales) {
      for (final item in sale.items) {
        productQuantities[item.nameSnapshot] =
            (productQuantities[item.nameSnapshot] ?? 0) + item.qty;
      }
    }

    final sortedProducts = productQuantities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final bestSellers = sortedProducts.take(5).toList();
    final worstSellers = sortedProducts.reversed.take(5).toList();

    final Map<String, int> cashierSales = {};
    final Map<String, int> cashierRevenues = {};

    for (final sale in _sales) {
      cashierSales[sale.cashierId] = (cashierSales[sale.cashierId] ?? 0) + 1;
      cashierRevenues[sale.cashierId] = (cashierRevenues[sale.cashierId] ?? 0) + sale.total;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isAr ? 'فترة التقرير' : 'Reporting Range', style: AppTypography.bodySmall),
                        Text(
                          '${AppDateUtils.formatDate(_startDate)} - ${AppDateUtils.formatDate(_endDate)}',
                          style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _selectDateRange,
                    icon: const Icon(Icons.date_range),
                    label: Text(isAr ? 'تصفية' : 'Filter'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.lg),

          // Product sales lists
          Text(isAr ? 'تحليلات المنتجات' : 'Product Analytics', style: AppTypography.headlineSmall),
          const SizedBox(height: AppDimensions.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isAr ? 'الأكثر مبيعاً' : 'Best Sellers', style: AppTypography.titleMedium.copyWith(color: AppColors.success)),
                        const Divider(),
                        if (bestSellers.isEmpty)
                          Text(isAr ? 'لا توجد مبيعات مسجلة' : 'No sales recorded')
                        else
                          ...bestSellers.map((entry) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4.0),
                                child: Text('${entry.key}: ${Money.formatQuantity(entry.value, locale: lang)} ${isAr ? "قطعة" : "units"}'),
                              )),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isAr ? 'الأقل مبيعاً' : 'Worst Sellers', style: AppTypography.titleMedium.copyWith(color: AppColors.error)),
                        const Divider(),
                        if (worstSellers.isEmpty)
                          Text(isAr ? 'لا توجد مبيعات مسجلة' : 'No sales recorded')
                        else
                          ...worstSellers.map((entry) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4.0),
                                child: Text('${entry.key}: ${Money.formatQuantity(entry.value, locale: lang)} ${isAr ? "قطعة" : "units"}'),
                              )),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xl),

          // Cashier performance section
          Text(isAr ? 'أداء أمناء الصندوق (الكاشير)' : 'Cashier Performance', style: AppTypography.headlineSmall),
          const SizedBox(height: AppDimensions.sm),
          if (_cashiers.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.md),
                child: Text(isAr ? 'لا يوجد كاشير مسجل.' : 'No cashiers registered.'),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _cashiers.length,
              itemBuilder: (context, index) {
                final cashier = _cashiers[index];
                final count = cashierSales[cashier.uid] ?? 0;
                final revenue = cashierRevenues[cashier.uid] ?? 0;

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.person, color: AppColors.primary),
                    title: Text(cashier.name, style: AppTypography.titleMedium),
                    subtitle: Text('${isAr ? "عدد الفواتير" : "Sales Count"}: ${Money.formatQuantity(count, locale: lang)} ${isAr ? "فاتورة" : "orders"}'),
                    trailing: Text(
                      Money.formatEGP(revenue, locale: lang),
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
