import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/entities/app_user.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/features/products/presentation/edit_product_dialog.dart';

class ProductDetailsScreen extends StatelessWidget {
  final String productId;
  final Product? initialProduct;

  const ProductDetailsScreen({
    super.key,
    required this.productId,
    this.initialProduct,
  });

  void _shareProduct(BuildContext context, Product product) {
    final deepLinkUrl = 'https://souqlive.app/product/${product.id}';
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final text = isAr
        ? 'شاهد منتج "${product.nameAr}" على تطبيق سوق لايف:\n$deepLinkUrl'
        : 'Check out "${product.nameAr}" on Souq Live:\n$deepLinkUrl';

    Share.share(text, subject: product.nameAr);
  }

  Future<void> _openEditDialog(BuildContext context, Product product) async {
    await showDialog<Product>(
      context: context,
      builder: (context) => EditProductDialog(product: product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productRepo = context.read<ProductRepository>();
    final authService = context.watch<AuthService>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return StreamBuilder<AppUser?>(
      stream: authService.authStateChanges,
      builder: (context, userSnapshot) {
        final currentUser = userSnapshot.data;
        final canEdit = currentUser != null &&
            (currentUser.role == 'warehouse' || currentUser.role == 'owner');

        return StreamBuilder<Product?>(
          stream: productRepo.watchProduct(productId),
          initialData: initialProduct,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
              return Scaffold(
                appBar: AppBar(title: Text(isAr ? 'تفاصيل المنتج' : 'Product Details')),
                body: const Center(child: CircularProgressIndicator()),
              );
            }

            final product = snapshot.data;

            if (product == null) {
              return Scaffold(
                appBar: AppBar(title: Text(isAr ? 'المنتج غير موجود' : 'Product Not Found')),
                body: Padding(
                  padding: const EdgeInsets.all(AppDimensions.xxl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 80,
                        color: AppColors.textTertiary,
                      ),
                      const SizedBox(height: AppDimensions.xl),
                      Text(
                        isAr ? 'عذراً، هذا المنتج غير موجود' : 'Product Not Found',
                        style: AppTypography.displayMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppDimensions.md),
                      Text(
                        isAr
                            ? 'قد يكون تم حذف المنتج أو أن رابط العرض غير صحيح.'
                            : 'This product may have been deleted or the deep link is invalid.',
                        style: AppTypography.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppDimensions.xxxl),
                      ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back),
                        label: Text(isAr ? 'العودة' : 'Go Back'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final isLowStock = product.stock > 0 && product.stock <= product.minStock;
            final isOutOfStock = product.stock == 0;

            return Scaffold(
              appBar: AppBar(
                title: Text(product.nameAr),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.share),
                    tooltip: isAr ? 'مشاركة المنتج' : 'Share Product',
                    onPressed: () => _shareProduct(context, product),
                  ),
                  if (canEdit)
                    IconButton(
                      icon: const Icon(Icons.edit),
                      tooltip: isAr ? 'تعديل المنتج' : 'Edit Product',
                      onPressed: () => _openEditDialog(context, product),
                    ),
                ],
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Status Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.lg),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppDimensions.md),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                              ),
                              child: Icon(
                                Icons.inventory_2,
                                size: 40,
                                color: Theme.of(context).colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.lg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.nameAr,
                                    style: AppTypography.headlineSmall.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: AppDimensions.xs),
                                  Text(
                                    '${isAr ? "الباركود" : "Barcode"}: ${product.barcode}',
                                    style: AppTypography.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Pricing Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? 'الأسعار والتكلفة' : 'Pricing & Cost',
                              style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const Divider(),
                            _DetailRow(
                              label: isAr ? 'سعر البيع' : 'Selling Price',
                              value: Money.formatEGP(product.sellPrice, locale: lang),
                              isBold: true,
                              valueColor: Theme.of(context).colorScheme.primary,
                            ),
                            if (canEdit || currentUser?.role == 'owner') ...[
                              const SizedBox(height: AppDimensions.sm),
                              _DetailRow(
                                label: isAr ? 'متوسط التكلفة' : 'Average Cost',
                                value: Money.formatEGP(product.avgCost, locale: lang),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Stock Details Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? 'حالة المخزون' : 'Stock Availability',
                              style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const Divider(),
                            _DetailRow(
                              label: isAr ? 'المخزون الحالي' : 'Current Stock',
                              value: Money.formatQuantity(product.stock, locale: lang),
                              isBold: true,
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            _DetailRow(
                              label: isAr ? 'حد التنبيه (النواقص)' : 'Minimum Alert Level',
                              value: Money.formatQuantity(product.minStock, locale: lang),
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(isAr ? 'حالة الصنف:' : 'Stock Status:', style: AppTypography.bodyMedium),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isOutOfStock
                                        ? AppColors.errorLight
                                        : (isLowStock ? AppColors.warningLight : AppColors.successLight),
                                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                                  ),
                                  child: Text(
                                    isOutOfStock
                                        ? (isAr ? 'نفد المخزون' : 'Out of Stock')
                                        : (isLowStock
                                            ? (isAr ? 'مخزون منخفض' : 'Low Stock')
                                            : (isAr ? 'متوفر' : 'In Stock')),
                                    style: AppTypography.labelMedium.copyWith(
                                      color: isOutOfStock
                                          ? AppColors.error
                                          : (isLowStock ? AppColors.warning : AppColors.success),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Additional Product Info
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? 'معلومات عامة' : 'General Info',
                              style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const Divider(),
                            _DetailRow(
                              label: isAr ? 'الفئة' : 'Category',
                              value: product.category,
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            _DetailRow(
                              label: isAr ? 'آخر تحديث' : 'Last Updated',
                              value: AppDateUtils.formatDateTime(product.updatedAt),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xl),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _shareProduct(context, product),
                            icon: const Icon(Icons.share),
                            label: Text(isAr ? 'مشاركة رابط المنتج' : 'Share Product Link'),
                          ),
                        ),
                        if (canEdit) ...[
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _openEditDialog(context, product),
                              icon: const Icon(Icons.edit),
                              label: Text(isAr ? 'تعديل' : 'Edit Product'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: valueColor)
        : AppTypography.bodyMedium.copyWith(color: valueColor);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        Flexible(
          child: Text(
            value,
            style: style,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
