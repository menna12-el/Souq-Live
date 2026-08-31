import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/validators.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/features/products/presentation/product_details_screen.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class StockTakeView extends StatefulWidget {
  const StockTakeView({super.key});

  @override
  State<StockTakeView> createState() => _StockTakeViewState();
}

class _StockTakeViewState extends State<StockTakeView> {
  final _formKey = GlobalKey<FormState>();
  final _barcodeController = TextEditingController();
  final _countedController = TextEditingController();

  Product? _selectedProduct;
  bool _isSearchingBarcode = false;
  bool _isSaving = false;
  String? _statusMessage;
  bool _isScannerOpen = false;
  int _discrepancy = 0;

  @override
  void dispose() {
    _barcodeController.dispose();
    _countedController.dispose();
    super.dispose();
  }

  Future<void> _searchBarcode(String barcode) async {
    if (barcode.trim().isEmpty) return;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    setState(() {
      _isSearchingBarcode = true;
      _selectedProduct = null;
      _statusMessage = null;
      _countedController.clear();
      _discrepancy = 0;
    });

    try {
      final productRepo = context.read<ProductRepository>();
      final product = await productRepo.getProductByBarcode(barcode.trim());
      setState(() {
        if (product != null) {
          _selectedProduct = product;
        } else {
          _statusMessage = isAr ? 'المنتج غير مسجل في النظام.' : 'Product not found.';
        }
      });
    } catch (e) {
      setState(() {
        _statusMessage = isAr ? 'خطأ في فحص الباركود: $e' : 'Error checking barcode: $e';
      });
    } finally {
      setState(() {
        _isSearchingBarcode = false;
      });
    }
  }

  void _calculateDiscrepancy(String val) {
    if (_selectedProduct == null) return;
    final counted = int.tryParse(val) ?? 0;
    setState(() {
      _discrepancy = counted - _selectedProduct!.stock;
    });
  }

  Future<void> _handleRecordStockTake() async {
    if (_selectedProduct == null) return;
    if (!_formKey.currentState!.validate()) return;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    setState(() {
      _isSaving = true;
      _statusMessage = null;
    });

    try {
      final productRepo = context.read<ProductRepository>();
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'system';
      final counted = int.parse(_countedController.text.trim());

      await productRepo.recordStockTake(
        productId: _selectedProduct!.id,
        countedStock: counted,
        userId: uid,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم حفظ الجرد! تم تعديل مخزون ${_selectedProduct!.nameAr} إلى ${Money.formatQuantity(counted, locale: lang)} قطعة.'
                : 'Stock take saved! Adjusted stock of ${_selectedProduct!.nameAr} to ${Money.formatQuantity(counted, locale: lang)} units.',
          ),
          backgroundColor: AppColors.success,
        ),
      );

      setState(() {
        _selectedProduct = null;
        _barcodeController.clear();
        _countedController.clear();
        _discrepancy = 0;
      });
    } catch (e) {
      setState(() {
        _statusMessage = isAr ? 'فشل حفظ نتيجة الجرد: $e' : 'Failed to save stock take: $e';
      });
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isAr ? 'مسح أو اختيار صنف للجرد' : 'Scan / Select for Stock Take',
                      style: AppTypography.headlineSmall,
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _barcodeController,
                            decoration: InputDecoration(
                              labelText: isAr ? 'الباركود' : 'Barcode',
                              hintText: isAr ? 'امسح أو أدخل كود المنتج' : 'Scan or enter code',
                              suffixIcon: _isSearchingBarcode
                                  ? const Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : IconButton(
                                      icon: const Icon(Icons.search),
                                      onPressed: () =>
                                          _searchBarcode(_barcodeController.text),
                                    ),
                            ),
                            onFieldSubmitted: _searchBarcode,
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
                        height: 250,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                          border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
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
                                    _barcodeController.text = code;
                                    _isScannerOpen = false;
                                  });
                                  _searchBarcode(code);
                                }
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                    if (_statusMessage != null) ...[
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        _statusMessage!,
                        style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            if (_selectedProduct != null) ...[
              Card(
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
                              _selectedProduct!.nameAr,
                              style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.info_outline),
                            tooltip: isAr ? 'تفاصيل المنتج' : 'Product Details',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => ProductDetailsScreen(
                                    productId: _selectedProduct!.id,
                                    initialProduct: _selectedProduct,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      Text(
                        '${isAr ? "الفئة" : "Category"}: ${_selectedProduct!.category} | ${isAr ? "الباركود" : "Barcode"}: ${_selectedProduct!.barcode}',
                        style: AppTypography.bodySmall,
                      ),
                      const Divider(height: AppDimensions.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isAr ? 'المخزون المتوقع بالنظام:' : 'Expected (System) Stock:',
                            style: AppTypography.bodyMedium,
                          ),
                          Text(
                            '${Money.formatQuantity(_selectedProduct!.stock, locale: lang)} ${isAr ? "قطعة" : "units"}',
                            style: AppTypography.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isAr ? 'التحقق والمطابقة الفعلية' : 'Physical Verification',
                        style: AppTypography.headlineSmall,
                      ),
                      const SizedBox(height: AppDimensions.md),
                      TextFormField(
                        controller: _countedController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isAr ? 'الكمية المحصورة فعلياً بالمخزن' : 'Physically Counted Stock',
                          prefixIcon: const Icon(Icons.calculate_outlined),
                          hintText: isAr ? 'أدخل إجمالي الوحدات المحسوبة' : 'Enter total actual units',
                        ),
                        validator: (val) => Validators.validatePositiveInt(val, isAr ? 'الكمية الفعلية' : 'Counted stock'),
                        onChanged: _calculateDiscrepancy,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isAr ? 'الفارق / العجز أو الزيادة:' : 'Discrepancy / Difference:',
                            style: AppTypography.bodyLarge,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.md,
                              vertical: AppDimensions.sm,
                            ),
                            decoration: BoxDecoration(
                              color: _discrepancy == 0
                                  ? Theme.of(context).colorScheme.primaryContainer
                                  : _discrepancy > 0
                                      ? AppColors.successLight
                                      : AppColors.errorLight,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                            ),
                            child: Text(
                              _discrepancy == 0
                                  ? (isAr ? '٠ (مطابق تماماً)' : '0 (Perfect)')
                                  : _discrepancy > 0
                                      ? (isAr ? '+ ${Money.formatQuantity(_discrepancy, locale: lang)} (زيادة)' : '+ ${Money.formatQuantity(_discrepancy, locale: lang)} (Overage)')
                                      : (isAr ? '- ${Money.formatQuantity(_discrepancy.abs(), locale: lang)} (عجز)' : '- ${Money.formatQuantity(_discrepancy.abs(), locale: lang)} (Shortage)'),
                              style: AppTypography.titleMedium.copyWith(
                                color: _discrepancy == 0
                                    ? Theme.of(context).colorScheme.onPrimaryContainer
                                    : _discrepancy > 0
                                        ? AppColors.success
                                        : AppColors.error,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.xl),
                      ElevatedButton(
                        onPressed: _isSaving ? null : _handleRecordStockTake,
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(isAr ? 'اعتماد وحفظ تعديل الجرد' : 'Record stock adjustment'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
