import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/validators.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';

class EditProductDialog extends StatefulWidget {
  final Product product;

  const EditProductDialog({super.key, required this.product});

  @override
  State<EditProductDialog> createState() => _EditProductDialogState();
}

class _EditProductDialogState extends State<EditProductDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _barcodeController;
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _priceController;
  late final TextEditingController _minStockController;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _barcodeController = TextEditingController(text: widget.product.barcode);
    _nameController = TextEditingController(text: widget.product.nameAr);
    _categoryController = TextEditingController(text: widget.product.category);
    _priceController = TextEditingController(
      text: (widget.product.sellPrice / 100.0).toStringAsFixed(2),
    );
    _minStockController = TextEditingController(
      text: widget.product.minStock.toString(),
    );
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _minStockController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final productRepo = context.read<ProductRepository>();
      final sellPrice = Money.toPiastres(_priceController.text);
      final minStock = int.parse(_minStockController.text.trim());

      final updatedProduct = widget.product.copyWith(
        barcode: _barcodeController.text.trim(),
        nameAr: _nameController.text.trim(),
        category: _categoryController.text.trim(),
        sellPrice: sellPrice,
        minStock: minStock,
        updatedAt: DateTime.now(),
      );

      await productRepo.updateProduct(updatedProduct);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product updated successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop(updatedProduct);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst(RegExp(r'^[A-Z_]+:\s*'), '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.edit, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: AppDimensions.sm),
          Text(isAr ? 'تعديل بيانات المنتج' : 'Edit Product'),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage != null) ...[
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppDimensions.md),
              ],
              TextFormField(
                controller: _barcodeController,
                decoration: InputDecoration(
                  labelText: isAr ? 'الباركود' : 'Barcode',
                  prefixIcon: const Icon(Icons.qr_code),
                ),
                validator: Validators.validateBarcode,
              ),
              const SizedBox(height: AppDimensions.md),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: isAr ? 'اسم المنتج (بالعربية)' : 'Arabic Product Name',
                  prefixIcon: const Icon(Icons.shopping_bag_outlined),
                ),
                validator: (val) => Validators.validateRequired(val, isAr ? 'اسم المنتج' : 'Product Name'),
              ),
              const SizedBox(height: AppDimensions.md),
              TextFormField(
                controller: _categoryController,
                decoration: InputDecoration(
                  labelText: isAr ? 'الفئة' : 'Category',
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                validator: (val) => Validators.validateRequired(val, isAr ? 'الفئة' : 'Category'),
              ),
              const SizedBox(height: AppDimensions.md),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: isAr ? 'سعر البيع (ج.م)' : 'Selling Price (EGP)',
                  prefixIcon: const Icon(Icons.monetization_on_outlined),
                  hintText: 'e.g. 25.50',
                ),
                validator: Validators.validatePrice,
              ),
              const SizedBox(height: AppDimensions.md),
              TextFormField(
                controller: _minStockController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: isAr ? 'حد النواقص التنبيهي' : 'Minimum Stock Alert Level',
                  prefixIcon: const Icon(Icons.warning_amber_outlined),
                ),
                validator: (val) => Validators.validatePositiveInt(val, isAr ? 'حد النواقص' : 'Minimum Stock'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: Text(isAr ? 'إلغاء' : 'Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleSave,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(isAr ? 'حفظ التعديلات' : 'Save Changes'),
        ),
      ],
    );
  }
}
