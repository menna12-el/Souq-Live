import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/domain/entities/stock_entry.dart';
import 'package:souq_live_app/domain/repositories/stock_entry_repository.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';

class TodayReceivedView extends StatelessWidget {
  const TodayReceivedView({super.key});

  @override
  Widget build(BuildContext context) {
    final entryRepo = context.read<StockEntryRepository>();
    final productRepo = context.read<ProductRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return StreamBuilder<List<StockEntry>>(
      stream: entryRepo.watchTodayEntries(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Text(
                isAr ? 'خطأ في تحميل الواردات: ${snapshot.error}' : 'Error loading entries: ${snapshot.error}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final entries = snapshot.data ?? [];

        if (entries.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.xxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 80,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    isAr ? 'لم يتم استلام أي بضاعة اليوم' : 'No Stock Received Today',
                    style: AppTypography.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    isAr ? 'ستظهر هنا الشحنات والمنتجات الجديدة فور استلامها.' : 'Newly received items will show up here.',
                    style: AppTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];
            return FutureBuilder(
              future: productRepo.getProductById(entry.productId),
              builder: (context, productSnapshot) {
                final productName = productSnapshot.data?.nameAr ?? (isAr ? 'جاري التحميل...' : 'Loading name...');

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                productName,
                                style: AppTypography.titleLarge,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              AppDateUtils.formatTime(entry.createdAt),
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${isAr ? "الكمية" : "Qty"}: ${Money.formatQuantity(entry.quantity, locale: lang)}',
                                    style: AppTypography.bodyMedium,
                                  ),
                                  Text(
                                    '${isAr ? "التكلفة" : "Cost"}: ${Money.formatEGP(entry.unitCost, locale: lang)} / ${isAr ? "قطعة" : "unit"}',
                                    style: AppTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  Money.formatEGP(entry.totalCost, locale: lang),
                                  style: AppTypography.titleMedium.copyWith(
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${isAr ? "المورد" : "Supplier"}: ${entry.supplier}',
                                  style: AppTypography.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (entry.expiresAt != null) ...[
                          const SizedBox(height: AppDimensions.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.xs,
                            ),
                            decoration: BoxDecoration(
                              color: entry.isExpired
                                  ? AppColors.errorLight
                                  : entry.isExpiringSoon
                                      ? AppColors.warningLight
                                      : Theme.of(context).colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.date_range,
                                  size: 14,
                                  color: entry.isExpired
                                      ? AppColors.error
                                      : entry.isExpiringSoon
                                          ? AppColors.warning
                                          : Theme.of(context).colorScheme.onPrimaryContainer,
                                ),
                                const SizedBox(width: AppDimensions.xs),
                                Text(
                                  '${isAr ? "الانتهاء" : "Expires"}: ${AppDateUtils.formatDate(entry.expiresAt!)}',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: entry.isExpired
                                        ? AppColors.error
                                        : entry.isExpiringSoon
                                            ? AppColors.warning
                                            : Theme.of(context).colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
