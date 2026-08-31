import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/providers/app_settings_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/core/utils/biometric_dialog.dart';
import 'package:souq_live_app/core/errors/app_exception.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/entities/sale.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/features/products/presentation/product_details_screen.dart';
import 'package:souq_live_app/domain/repositories/sale_repository.dart';
import 'package:souq_live_app/features/cashier/state/cart_provider.dart';
import 'package:souq_live_app/features/cashier/presentation/receipt_dialog.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class CashierDashboard extends StatefulWidget {
  const CashierDashboard({super.key});

  @override
  State<CashierDashboard> createState() => _CashierDashboardState();
}

class _CashierDashboardState extends State<CashierDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final saleRepo = context.read<SaleRepository>();

    return ChangeNotifierProvider<CartProvider>(
      create: (context) => CartProvider(saleRepository: saleRepo),
      child: Consumer<CartProvider>(
        builder: (context, cartProvider, child) {
          final List<Widget> views = [
            const _POSTerminalView(),
            const _CashierSalesView(),
            const _ShiftTotalsView(),
          ];

          final isAr = Localizations.localeOf(context).languageCode == 'ar';

          final List<String> titles = [
            isAr ? 'نقطة البيع الكاشير' : 'POS Terminal',
            isAr ? 'سجل فواتيري اليوم' : 'My Sales History',
            isAr ? 'ملخص وردية العمل' : 'Shift Summary',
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
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.point_of_sale_outlined),
                  activeIcon: const Icon(Icons.point_of_sale),
                  label: isAr ? 'نقطة البيع' : 'POS',
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.receipt_long_outlined),
                  activeIcon: const Icon(Icons.receipt_long),
                  label: isAr ? 'السجل' : 'History',
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.calculate_outlined),
                  activeIcon: const Icon(Icons.calculate),
                  label: isAr ? 'الوردية' : 'Shift',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _POSTerminalView extends StatefulWidget {
  const _POSTerminalView();

  @override
  State<_POSTerminalView> createState() => _POSTerminalViewState();
}

class _POSTerminalViewState extends State<_POSTerminalView> {
  final _searchController = TextEditingController();
  final _discountController = TextEditingController();
  bool _isScannerOpen = false;
  String _paymentMethod = 'cash';
  bool _isSearching = false;
  String? _notFoundBarcode;

  @override
  void dispose() {
    _searchController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  Future<void> _handleSearch(String query) async {
    if (query.trim().isEmpty) return;
    setState(() {
      _isSearching = true;
      _notFoundBarcode = null;
    });

    try {
      final productRepo = context.read<ProductRepository>();
      // Try barcode search first
      var product = await productRepo.getProductByBarcode(query.trim());

      // If not found, try searching by name
      if (product == null) {
        final searchResults = await productRepo.searchProducts(query);
        if (searchResults.isNotEmpty) {
          product = searchResults.first;
        }
      }

      if (product != null) {
        if (mounted) {
          final cartProvider = context.read<CartProvider>();
          final added = cartProvider.addItem(product);
          if (!added && cartProvider.checkoutError is InsufficientStockException) {
            _showInsufficientStockDialog(cartProvider.checkoutError as InsufficientStockException);
          } else {
            _searchController.clear();
          }
        }
      } else {
        setState(() {
          _notFoundBarcode = query;
        });
      }
    } catch (e) {
      debugPrint('Search error: $e');
    } finally {
      setState(() {
        _isSearching = false;
      });
    }
  }

  void _showInsufficientStockDialog(InsufficientStockException error) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning, color: AppColors.error),
            const SizedBox(width: AppDimensions.sm),
            Text(isAr ? 'كمية المخزون غير كافية' : 'Insufficient Stock'),
          ],
        ),
        content: Text(
          isAr
              ? 'المنتج "${error.productName}" لا يحتوي على رصيد كافٍ.\n'
                'الكمية المطلوبة: ${Money.formatQuantity(error.requested, locale: lang)}\n'
                'المتاح في المستودع: ${Money.formatQuantity(error.available, locale: lang)} قطعة.'
              : 'Product "${error.productName}" has insufficient stock.\n'
                'Requested: ${Money.formatQuantity(error.requested, locale: lang)}\n'
                'Available in warehouse: ${Money.formatQuantity(error.available, locale: lang)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(isAr ? 'إلغاء' : 'Adjust Quantities'),
          ),
          if (error.available > 0)
            ElevatedButton(
              onPressed: () {
                context.read<CartProvider>().updateQuantity(error.productId, error.available);
                Navigator.of(context).pop();
              },
              child: Text(
                isAr
                    ? 'ضبط للحد الأقصى المتاح (${Money.formatQuantity(error.available, locale: lang)})'
                    : 'Set to Max (${Money.formatQuantity(error.available, locale: lang)})',
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _handleCheckout() async {
    final cartProvider = context.read<CartProvider>();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';

    final success = await cartProvider.checkout(
      paymentMethod: _paymentMethod,
      cashierId: uid,
    );

    if (success && mounted) {
      final sale = cartProvider.lastCompletedSale;
      if (sale != null) {
        showDialog(
          context: context,
          builder: (context) => ReceiptDialog(sale: sale),
        );
      }
      setState(() {
        _discountController.clear();
      });
    } else if (mounted) {
      final error = cartProvider.checkoutError;
      if (error is InsufficientStockException) {
        _showInsufficientStockDialog(error);
      } else if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Checkout failed: ${error.message}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final cart = cartProvider.cart;
    final productRepo = context.read<ProductRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return Padding(
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search & Scan row
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: isAr ? 'امسح الباركود أو ابحث عن منتج' : 'Scan or Search Product',
                    hintText: isAr ? 'أدخل اسم المنتج أو الباركود' : 'Enter name or barcode',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _isSearching
                        ? const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                  ),
                  onFieldSubmitted: _handleSearch,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              IconButton.filled(
                icon: const Icon(Icons.qr_code_scanner),
                onPressed: () {
                  setState(() {
                    _isScannerOpen = !_isScannerOpen;
                  });
                },
              ),
            ],
          ),
          if (_isScannerOpen) ...[
            const SizedBox(height: AppDimensions.md),
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                child: MobileScanner(
                  onDetect: (capture) {
                    final List<Barcode> barcodes = capture.barcodes;
                    if (barcodes.isNotEmpty) {
                      final code = barcodes.first.rawValue;
                      if (code != null) {
                        setState(() {
                          _isScannerOpen = false;
                        });
                        _handleSearch(code);
                      }
                    }
                  },
                ),
              ),
            ),
          ],
          if (_notFoundBarcode != null) ...[
            const SizedBox(height: AppDimensions.sm),
            Container(
              padding: const EdgeInsets.all(AppDimensions.sm),
              color: AppColors.errorLight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Barcode "$_notFoundBarcode" not registered.',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _notFoundBarcode = null;
                      });
                    },
                    child: const Text('Park Item / Clear'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.md),

          // Cart Items List
          Expanded(
            child: cart.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_cart_outlined, size: 64, color: AppColors.textTertiary),
                        const SizedBox(height: AppDimensions.sm),
                        Text(
                          isAr ? 'سلة المشتريات فارغة' : 'Shopping cart is empty',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: cart.items.length,
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return StreamBuilder<Product?>(
                        stream: productRepo.watchProduct(item.product.id),
                        builder: (context, stockSnapshot) {
                          final liveProduct = stockSnapshot.data ?? item.product;
                          final isOutOfStock = liveProduct.stock < item.quantity;

                            return Card(
                              key: const ValueKey('cartItem'),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: ListTile(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => ProductDetailsScreen(
                                        productId: item.product.id,
                                        initialProduct: liveProduct,
                                      ),
                                    ),
                                  );
                                },
                                title: Text(item.product.nameAr, style: AppTypography.titleMedium),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr
                                        ? '${Money.formatEGP(item.product.sellPrice, locale: lang)} للقطعة'
                                        : '${Money.formatEGP(item.product.sellPrice, locale: lang)} each',
                                    style: AppTypography.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isOutOfStock
                                              ? AppColors.errorLight
                                              : Theme.of(context).colorScheme.primaryContainer,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          isAr
                                              ? 'المخزون المتاح: ${Money.formatQuantity(liveProduct.stock, locale: lang)}'
                                              : 'Stock: ${Money.formatQuantity(liveProduct.stock, locale: lang)} available',
                                          style: AppTypography.labelSmall.copyWith(
                                            color: isOutOfStock
                                                ? AppColors.error
                                                : Theme.of(context).colorScheme.onPrimaryContainer,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () {
                                      cartProvider.updateQuantity(
                                        item.product.id,
                                        item.quantity - 1,
                                        maxStock: liveProduct.stock,
                                      );
                                    },
                                  ),
                                  Text(
                                    Money.formatQuantity(item.quantity, locale: lang),
                                    style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () {
                                      final success = cartProvider.updateQuantity(
                                        item.product.id,
                                        item.quantity + 1,
                                        maxStock: liveProduct.stock,
                                      );
                                      if (!success && cartProvider.checkoutError != null) {
                                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(cartProvider.checkoutError!.message),
                                            backgroundColor: AppColors.error,
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                  const SizedBox(width: AppDimensions.sm),
                                  Text(
                                    Money.formatCompact(item.lineTotal, locale: lang),
                                    style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),

          // Pricing Summary Section
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isAr ? 'المجموع الفرعي:' : 'Subtotal:'),
                    Text(Money.formatEGP(cart.subtotal, locale: lang), style: AppTypography.titleMedium),
                  ],
                ),
                const SizedBox(height: AppDimensions.xs),
                Row(
                  children: [
                    Expanded(child: Text(isAr ? 'الخصم (ج.م):' : 'Discount (EGP):')),
                    SizedBox(
                      width: 100,
                      height: 40,
                      child: TextFormField(
                        controller: _discountController,
                        key: const ValueKey('discountField'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          hintText: '0.00',
                        ),
                        onChanged: (val) {
                          final discountPiastres = Money.toPiastres(val);
                          cartProvider.setDiscount(discountPiastres);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isAr ? 'الإجمالي النهائي:' : 'Grand Total:', style: AppTypography.headlineMedium),
                    Text(
                      Money.formatEGP(cart.total, locale: lang),
                      style: AppTypography.currencyMedium.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('cardPaymentButton'),
                        onPressed: cart.isEmpty
                            ? null
                            : () {
                                setState(() {
                                  _paymentMethod = 'card';
                                });
                              },
                        icon: Icon(
                          Icons.credit_card,
                          color: _paymentMethod == 'card'
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        label: Text(
                          isAr ? 'دفع بطاقة' : 'Card Payment',
                          style: TextStyle(
                            color: _paymentMethod == 'card'
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: _paymentMethod == 'card'
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outline,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('cashPaymentButton'),
                        onPressed: cart.isEmpty
                            ? null
                            : () {
                                setState(() {
                                  _paymentMethod = 'cash';
                                });
                              },
                        icon: Icon(
                          Icons.money,
                          color: _paymentMethod == 'cash'
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        label: Text(
                          isAr ? 'دفع نقدي (كاش)' : 'Cash Payment',
                          style: TextStyle(
                            color: _paymentMethod == 'cash'
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: _paymentMethod == 'cash'
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outline,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.md),
                ElevatedButton(
                  key: const ValueKey('checkoutButton'),
                  onPressed: cart.isEmpty || cartProvider.isCheckingOut
                      ? null
                      : _handleCheckout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textOnAccent,
                    padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                  ),
                  child: cartProvider.isCheckingOut
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.textOnAccent,
                          ),
                        )
                      : Text(
                          isAr
                              ? 'إتمام الفاتورة (${Money.formatEGP(cart.total, locale: lang)})'
                              : 'CHECKOUT (${Money.formatEGP(cart.total, locale: lang)})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CashierSalesView extends StatelessWidget {
  const _CashierSalesView();

  @override
  Widget build(BuildContext context) {
    final saleRepo = context.read<SaleRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';

    return StreamBuilder<List<Sale>>(
      stream: saleRepo.watchTodaySales(cashierId: uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final sales = snapshot.data ?? [];

        if (sales.isEmpty) {
          return Center(
            child: Text(
              isAr ? 'لم تقم بإجراء أي مبيعات اليوم.' : 'You have not completed any sales today.',
            ),
          );
        }

        return ListView.builder(
          itemCount: sales.length,
          itemBuilder: (context, index) {
            final sale = sales[index];
            return Card(
              child: ListTile(
                title: Text('${isAr ? 'فاتورة' : 'Sale'} #${sale.id.substring(0, 8)}...'),
                subtitle: Text(AppDateUtils.formatDateTime(sale.createdAt)),
                trailing: Text(
                  Money.formatEGP(sale.total, locale: lang),
                  style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => ReceiptDialog(sale: sale),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _ShiftTotalsView extends StatelessWidget {
  const _ShiftTotalsView();

  @override
  Widget build(BuildContext context) {
    final saleRepo = context.read<SaleRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';

    return StreamBuilder<List<Sale>>(
      stream: saleRepo.watchTodaySales(cashierId: uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final sales = snapshot.data ?? [];
        int totalSales = 0;
        int cashTotal = 0;
        int cardTotal = 0;

        for (final sale in sales) {
          totalSales += sale.total;
          if (sale.paymentMethod == 'cash') {
            cashTotal += sale.total;
          } else {
            cardTotal += sale.total;
          }
        }

        return Padding(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isAr ? 'ملخص تسليم الوردية' : 'Handover Summary',
                style: AppTypography.headlineMedium,
              ),
              const SizedBox(height: AppDimensions.lg),
              _ShiftKPI(
                label: isAr ? 'إجمالي فواتير الوردية' : 'Total Sales Handed Over',
                value: Money.formatEGP(totalSales, locale: lang),
                icon: Icons.point_of_sale,
              ),
              const SizedBox(height: AppDimensions.md),
              _ShiftKPI(
                label: isAr ? 'المقبوضات النقدية (كاش)' : 'Cash Received',
                value: Money.formatEGP(cashTotal, locale: lang),
                icon: Icons.money,
              ),
              const SizedBox(height: AppDimensions.md),
              _ShiftKPI(
                label: isAr ? 'مدفوعات البطاقة' : 'Card Transactions',
                value: Money.formatEGP(cardTotal, locale: lang),
                icon: Icons.credit_card,
              ),
              const SizedBox(height: AppDimensions.xl),
              ElevatedButton.icon(
                onPressed: () {
                  // Handover action / log out
                  context.read<AuthService>().signOut();
                },
                icon: const Icon(Icons.logout),
                label: Text(isAr ? 'إنهاء الوردية وتسجيل الخروج' : 'End Shift & Log Out'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShiftKPI extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ShiftKPI({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Row(
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.bodySmall, overflow: TextOverflow.ellipsis),
                  Text(value, style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
