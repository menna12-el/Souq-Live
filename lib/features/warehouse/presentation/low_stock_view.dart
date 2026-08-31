import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/features/products/presentation/product_details_screen.dart';

class LowStockView extends StatelessWidget {
  final Function(String barcode)? onReceiveRequested;

  const LowStockView({super.key, this.onReceiveRequested});

  @override
  Widget build(BuildContext context) {
    final productRepo = context.read<ProductRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return StreamBuilder<List<Product>>(
      stream: productRepo.watchLowStockProducts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              isAr ? 'خطأ في تحميل النواقص: ${snapshot.error}' : 'Error loading low stock items: ${snapshot.error}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          );
        }

        final products = snapshot.data ?? [];

        if (products.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.xxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 80,
                    color: AppColors.success,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    isAr ? 'جميع المخزون سليم' : 'All Stocks Healthy',
                    style: AppTypography.headlineSmall.copyWith(color: AppColors.success),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    isAr ? 'لا توجد منتجات حالياً تحت الحد الأدنى للمخزون.' : 'No items are currently below minimum stock levels.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];

            return Card(
              key: const ValueKey('lowStockCard'),
              margin: const EdgeInsets.symmetric(
                horizontal: AppDimensions.lg,
                vertical: AppDimensions.sm,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ProductDetailsScreen(
                        productId: product.id,
                        initialProduct: product,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.nameAr,
                              style: AppTypography.titleLarge,
                            ),
                            const SizedBox(height: AppDimensions.xs),
                            Text(
                              isAr
                                  ? 'الفئة: ${product.category} | الباركود: ${product.barcode}'
                                  : 'Category: ${product.category} | Barcode: ${product.barcode}',
                              style: AppTypography.bodySmall,
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppDimensions.sm,
                                    vertical: AppDimensions.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: product.stock == 0
                                        ? AppColors.errorLight
                                        : AppColors.warningLight,
                                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                                  ),
                                  child: Text(
                                    isAr
                                        ? 'الحالي: ${Money.formatQuantity(product.stock, locale: lang)}'
                                        : 'Current: ${Money.formatQuantity(product.stock, locale: lang)}',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: product.stock == 0 ? AppColors.error : AppColors.warning,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.md),
                                Text(
                                  isAr
                                      ? 'حد التنبيه: ${Money.formatQuantity(product.minStock, locale: lang)}'
                                      : 'Alert Limit: ${Money.formatQuantity(product.minStock, locale: lang)}',
                                  style: AppTypography.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (onReceiveRequested != null)
                        IconButton.filledTonal(
                          icon: const Icon(Icons.add_shopping_cart),
                          onPressed: () => onReceiveRequested!(product.barcode),
                          tooltip: isAr ? 'شراء / توريد' : 'Order / Receive',
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
