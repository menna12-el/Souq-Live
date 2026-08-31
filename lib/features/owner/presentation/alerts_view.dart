import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/entities/stock_entry.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/domain/repositories/stock_entry_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:souq_live_app/core/utils/money.dart';

class AlertsView extends StatelessWidget {
  const AlertsView({super.key});

  @override
  Widget build(BuildContext context) {
    final productRepo = context.read<ProductRepository>();
    final entryRepo = context.read<StockEntryRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section 1: Low Stock Alerts
          _AlertSectionHeader(
            title: isAr ? 'تنبيهات نواقص المخزون' : 'Low Stock Alerts',
            icon: Icons.warning_amber_rounded,
            color: AppColors.error,
          ),
          const SizedBox(height: AppDimensions.sm),
          StreamBuilder<List<Product>>(
            stream: productRepo.watchLowStockProducts(),
            builder: (context, snapshot) {
              final products = snapshot.data ?? [];
              if (products.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Text(isAr ? 'لا توجد تنبيهات نواقص. المستويات سليمة.' : 'No low stock alerts. All levels healthy.'),
                  ),
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final p = products[index];
                  return Card(
                    child: ListTile(
                      title: Text(p.nameAr, style: AppTypography.titleMedium),
                      subtitle: Text('${isAr ? "الفئة" : "Category"}: ${p.category} | ${isAr ? "الباركود" : "Barcode"}: ${p.barcode}'),
                      trailing: Text(
                        isAr
                            ? 'المخزون: ${Money.formatQuantity(p.stock, locale: lang)} (الحد: ${Money.formatQuantity(p.minStock, locale: lang)})'
                            : 'Stock: ${Money.formatQuantity(p.stock, locale: lang)} (Limit: ${Money.formatQuantity(p.minStock, locale: lang)})',
                        style: TextStyle(
                          color: p.stock == 0 ? AppColors.error : AppColors.warning,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: AppDimensions.xl),

          // Section 2: Expiry Alerts
          _AlertSectionHeader(
            title: isAr ? 'ينتهي قريباً (خلال 7 أيام)' : 'Expiring Soon (Next 7 Days)',
            icon: Icons.calendar_today_outlined,
            color: AppColors.warning,
          ),
          const SizedBox(height: AppDimensions.sm),
          StreamBuilder<List<StockEntry>>(
            stream: entryRepo.watchExpiringEntries(DateTime.now().add(const Duration(days: 7))),
            builder: (context, snapshot) {
              final entries = snapshot.data ?? [];
              if (entries.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Text(isAr ? 'لا توجد منتجات تنتهي صلاحيتها خلال 7 أيام.' : 'No items expiring in the next 7 days.'),
                  ),
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return FutureBuilder<Product?>(
                    future: productRepo.getProductById(entry.productId),
                    builder: (context, productSnapshot) {
                      final name = productSnapshot.data?.nameAr ?? (isAr ? 'جاري التحميل...' : 'Loading name...');
                      return Card(
                        child: ListTile(
                          title: Text(name, style: AppTypography.titleMedium),
                          subtitle: Text('${isAr ? "المورد" : "Supplier"}: ${entry.supplier} | ${isAr ? "الكمية" : "Qty"}: ${Money.formatQuantity(entry.quantity, locale: lang)}'),
                          trailing: Text(
                            '${isAr ? "الانتهاء" : "Expiry"}: ${entry.expiresAt != null ? AppDateUtils.formatDate(entry.expiresAt!) : "N/A"}',
                            style: const TextStyle(
                              color: AppColors.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
          const SizedBox(height: AppDimensions.xl),

          // Section 3: Stock Discrepancies
          _AlertSectionHeader(
            title: isAr ? 'فروقات وفجوات الجرد' : 'Stock Take Discrepancies',
            icon: Icons.difference_outlined,
            color: AppColors.primary,
          ),
          const SizedBox(height: AppDimensions.sm),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('stockTakeResults').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data?.docs ?? [];
              final discrepancies = docs.where((doc) {
                final discrepancy = (doc.data() as Map<String, dynamic>)['discrepancy'] as num? ?? 0;
                return discrepancy != 0;
              }).toList();

              if (discrepancies.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Text(isAr ? 'لا توجد فروقات جرد مسجلة.' : 'No stock take discrepancies reported.'),
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: discrepancies.length,
                itemBuilder: (context, index) {
                  final data = discrepancies[index].data() as Map<String, dynamic>;
                  final diff = data['discrepancy'] as int? ?? 0;
                  final counted = data['countedStock'] as int? ?? 0;
                  final expected = data['expectedStock'] as int? ?? 0;
                  final time = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();

                  return Card(
                    child: ListTile(
                      title: Text(data['productName'] as String? ?? (isAr ? 'منتج' : 'Product'), style: AppTypography.titleMedium),
                      subtitle: Text(
                        isAr
                            ? 'المحسوب: ${Money.formatQuantity(counted, locale: lang)} | المتوقع: ${Money.formatQuantity(expected, locale: lang)} | ${AppDateUtils.formatDate(time)}'
                            : 'Counted: ${Money.formatQuantity(counted, locale: lang)} | Expected: ${Money.formatQuantity(expected, locale: lang)} | ${AppDateUtils.formatDate(time)}',
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: diff < 0 ? AppColors.errorLight : AppColors.successLight,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          diff < 0
                              ? (isAr ? '${Money.formatQuantity(diff.abs(), locale: lang)} عجز' : '${Money.formatQuantity(diff.abs(), locale: lang)} Short')
                              : (isAr ? '+${Money.formatQuantity(diff, locale: lang)} زيادة' : '+${Money.formatQuantity(diff, locale: lang)} Overage'),
                          style: TextStyle(
                            color: diff < 0 ? AppColors.error : AppColors.success,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AlertSectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;

  const _AlertSectionHeader({required this.title, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: AppDimensions.sm),
        Text(
          title,
          style: AppTypography.headlineSmall.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
