import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/features/products/presentation/product_details_screen.dart';
import 'package:souq_live_app/features/products/presentation/edit_product_dialog.dart';

class WarehouseAllProductsScreen extends StatefulWidget {
  const WarehouseAllProductsScreen({super.key});

  @override
  State<WarehouseAllProductsScreen> createState() => _WarehouseAllProductsScreenState();
}

class _WarehouseAllProductsScreenState extends State<WarehouseAllProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productRepo = context.read<ProductRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'قائمة جميع المنتجات' : 'All Products Catalog'),
      ),
      body: Column(
        children: [
          // Search Header
          Padding(
            padding: const EdgeInsets.all(AppDimensions.md),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: isAr ? 'بحث بالاسم أو الباركود...' : 'Search by name or barcode...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim().toLowerCase();
                });
              },
            ),
          ),

          // Product List
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: productRepo.watchProducts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.lg),
                      child: Text(
                        isAr ? 'خطأ في تحميل المنتجات: ${snapshot.error}' : 'Error loading products: ${snapshot.error}',
                        style: const TextStyle(color: AppColors.error),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final allProducts = snapshot.data ?? [];
                final filteredProducts = allProducts.where((p) {
                  if (_searchQuery.isEmpty) return true;
                  return p.nameAr.toLowerCase().contains(_searchQuery) ||
                      p.barcode.toLowerCase().contains(_searchQuery) ||
                      p.category.toLowerCase().contains(_searchQuery);
                }).toList();

                if (filteredProducts.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.xxl),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.inventory_2_outlined, size: 70, color: AppColors.textTertiary),
                          const SizedBox(height: AppDimensions.md),
                          Text(
                            isAr ? 'لا توجد منتجات مطابقة' : 'No products found',
                            style: AppTypography.titleLarge,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    final isLowStock = product.stock <= product.minStock;

                    return Card(
                      margin: const EdgeInsets.only(bottom: AppDimensions.sm),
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
                              Container(
                                padding: const EdgeInsets.all(AppDimensions.sm),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                                ),
                                child: Icon(
                                  Icons.inventory_2,
                                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.nameAr,
                                      style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: AppDimensions.xs),
                                    Text(
                                      '${isAr ? "الباركود" : "Barcode"}: ${product.barcode} | ${product.category}',
                                      style: AppTypography.bodySmall,
                                    ),
                                    const SizedBox(height: AppDimensions.xs),
                                    Row(
                                      children: [
                                        Text(
                                          Money.formatEGP(product.sellPrice, locale: lang),
                                          style: AppTypography.labelLarge.copyWith(
                                            color: Theme.of(context).colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: AppDimensions.md),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isLowStock ? AppColors.errorLight : AppColors.successLight,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '${isAr ? "المخزون" : "Stock"}: ${Money.formatQuantity(product.stock, locale: lang)}',
                                            style: AppTypography.labelSmall.copyWith(
                                              color: isLowStock ? AppColors.error : AppColors.success,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                tooltip: isAr ? 'تعديل' : 'Edit',
                                onPressed: () async {
                                  await showDialog(
                                    context: context,
                                    builder: (context) => EditProductDialog(product: product),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
