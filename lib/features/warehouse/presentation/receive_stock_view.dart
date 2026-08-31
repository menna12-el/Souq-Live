import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/validators.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/features/products/presentation/product_details_screen.dart';
import 'package:souq_live_app/features/warehouse/presentation/create_product_dialog.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ReceiveStockView extends StatefulWidget {
  final String? initialBarcode;
  const ReceiveStockView({super.key, this.initialBarcode});

  @override
  State<ReceiveStockView> createState() => _ReceiveStockViewState();
}

class _ReceiveStockViewState extends State<ReceiveStockView> {
  final _formKey = GlobalKey<FormState>();
  final _barcodeController = TextEditingController();
  final _qtyController = TextEditingController();
  final _costController = TextEditingController();
  final _supplierController = TextEditingController();
  DateTime? _expiryDate;

  Product? _selectedProduct;
  bool _isSearchingBarcode = false;
  bool _isSaving = false;
  String? _statusMessage;
  bool _isScannerOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialBarcode != null) {
      _barcodeController.text = widget.initialBarcode!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchBarcode(widget.initialBarcode!);
      });
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _qtyController.dispose();
    _costController.dispose();
    _supplierController.dispose();
    super.dispose();
  }

  Future<void> _searchBarcode(String barcode) async {
    if (barcode.trim().isEmpty) return;

    setState(() {
      _isSearchingBarcode = true;
      _selectedProduct = null;
      _statusMessage = null;
    });

    try {
      final productRepo = context.read<ProductRepository>();
      final product = await productRepo.getProductByBarcode(barcode.trim());
      setState(() {
        if (product != null) {
          _selectedProduct = product;
        } else {
          _statusMessage = 'Product not found. Register it first.';
        }
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Error checking barcode: $e';
      });
    } finally {
      setState(() {
        _isSearchingBarcode = false;
      });
    }
  }

  Future<void> _openCreateProductDialog() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a barcode first.')),
      );
      return;
    }

    final newProduct = await showDialog<Product>(
      context: context,
      builder: (context) => CreateProductDialog(barcode: barcode),
    );

    if (newProduct != null) {
      setState(() {
        _selectedProduct = newProduct;
        _statusMessage = null;
      });
    }
  }

  Future<void> _handleReceiveStock() async {
    if (_selectedProduct == null) {
      setState(() {
        _statusMessage = 'Please select or register a valid product first.';
      });
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _statusMessage = null;
    });

    try {
      final productRepo = context.read<ProductRepository>();
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'system';
      final qty = int.parse(_qtyController.text.trim());
      final costPiastres = Money.toPiastres(_costController.text);

      await productRepo.receiveStock(
        productId: _selectedProduct!.id,
        quantity: qty,
        unitCost: costPiastres,
        supplier: _supplierController.text.trim(),
        expiresAt: _expiryDate,
        userId: uid,
      );

      if (!mounted) return;

      final isAr = Localizations.localeOf(context).languageCode == 'ar';
      final lang = Localizations.localeOf(context).languageCode;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم استلام ${Money.formatQuantity(qty, locale: lang)} قطعة من ${_selectedProduct!.nameAr} بنجاح!'
                : 'Received ${Money.formatQuantity(qty, locale: lang)} units of ${_selectedProduct!.nameAr} successfully!',
          ),
          backgroundColor: AppColors.success,
        ),
      );

      // Clear fields
      setState(() {
        _selectedProduct = null;
        _barcodeController.clear();
        _qtyController.clear();
        _costController.clear();
        _supplierController.clear();
        _expiryDate = null;
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Failed to receive stock: $e';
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
                      isAr ? 'امسح الباركود أو ابحث عن منتج' : 'Scan or Search Product',
                      style: AppTypography.headlineSmall,
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _barcodeController,
                            key: const ValueKey('barcodeField'),
                            decoration: InputDecoration(
                              labelText: isAr ? 'الباركود' : 'Barcode / EAN',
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
                          key: const ValueKey('barcodeScannerButton'),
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
                        style: TextStyle(
                          color: _statusMessage!.contains('success') || _statusMessage!.contains('نجاح')
                              ? AppColors.success
                              : AppColors.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (_statusMessage!.contains('not found') || _statusMessage!.contains('غير موجود')) ...[
                        const SizedBox(height: AppDimensions.sm),
                        OutlinedButton.icon(
                          onPressed: _openCreateProductDialog,
                          icon: const Icon(Icons.add),
                          label: Text(isAr ? 'تسجيل منتج جديد' : 'Register New Product'),
                        ),
                      ],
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
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppDimensions.sm),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                        ),
                        child: Icon(
                          Icons.check_circle,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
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
                            const SizedBox(height: AppDimensions.xs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    '${isAr ? "المخزون الحالي" : "Current Stock"}: ${Money.formatQuantity(_selectedProduct!.stock, locale: lang)}',
                                    style: AppTypography.labelLarge,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.sm),
                                Flexible(
                                  child: Text(
                                    '${isAr ? "متوسط التكلفة" : "Avg Cost"}: ${Money.formatEGP(_selectedProduct!.avgCost, locale: lang)}',
                                    style: AppTypography.labelLarge.copyWith(
                                      color: Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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
                        isAr ? 'تفاصيل شحنة الوارد' : 'Stock Details',
                        style: AppTypography.headlineSmall,
                      ),
                      const SizedBox(height: AppDimensions.md),
                      TextFormField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isAr ? 'الكمية المستلمة' : 'Quantity Received',
                          prefixIcon: const Icon(Icons.production_quantity_limits),
                          hintText: '50',
                        ),
                        validator: Validators.validateQuantity,
                      ),
                      const SizedBox(height: AppDimensions.md),
                      TextFormField(
                        controller: _costController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: isAr ? 'سعر شراء الوحدة (ج.م)' : 'Unit Purchase Cost (EGP)',
                          prefixIcon: const Icon(Icons.attach_money),
                          hintText: '12.50',
                        ),
                        validator: Validators.validatePrice,
                      ),
                      const SizedBox(height: AppDimensions.md),
                      TextFormField(
                        controller: _supplierController,
                        decoration: InputDecoration(
                          labelText: isAr ? 'اسم المورد' : 'Supplier',
                          prefixIcon: const Icon(Icons.business),
                          hintText: isAr ? 'مثال: شركة الدوحة' : 'e.g. Al-Doha Company',
                        ),
                        validator: (val) => Validators.validateRequired(val, isAr ? 'اسم المورد' : 'Supplier'),
                      ),
                      const SizedBox(height: AppDimensions.md),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _expiryDate == null
                                  ? (isAr ? 'تاريخ الصلاحية: اختيار اختياري' : 'Expiry Date: N/A (Optional)')
                                  : '${isAr ? "ينتهي في" : "Expires on"}: ${AppDateUtils.formatDate(_expiryDate!)}',
                              style: AppTypography.bodyMedium,
                            ),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.calendar_month),
                            label: Text(isAr ? 'تاريخ الصلاحية' : 'Pick Expiry'),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now().add(const Duration(days: 30)),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
                              );
                              if (picked != null) {
                                setState(() {
                                  _expiryDate = picked;
                                });
                              }
                            },
                          ),
                          if (_expiryDate != null)
                            IconButton(
                              icon: const Icon(Icons.clear, color: AppColors.error),
                              onPressed: () {
                                setState(() {
                                  _expiryDate = null;
                                });
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      ElevatedButton(
                        onPressed: _isSaving ? null : _handleReceiveStock,
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(isAr ? 'تأكيد واستلام الشحنة' : 'Commit Stock Receipt'),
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
