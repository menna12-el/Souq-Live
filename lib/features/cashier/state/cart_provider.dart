import 'package:flutter/material.dart';
import 'package:souq_live_app/core/errors/app_exception.dart';
import 'package:souq_live_app/domain/entities/cart.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/entities/sale.dart';
import 'package:souq_live_app/domain/repositories/sale_repository.dart';

class CartProvider extends ChangeNotifier {
  final SaleRepository _saleRepository;
  Cart _cart = const Cart();
  bool _isCheckingOut = false;
  AppException? _checkoutError;
  Sale? _lastCompletedSale;

  CartProvider({required SaleRepository saleRepository})
      : _saleRepository = saleRepository;

  Cart get cart => _cart;
  bool get isCheckingOut => _isCheckingOut;
  AppException? get checkoutError => _checkoutError;
  Sale? get lastCompletedSale => _lastCompletedSale;

  /// Adds a product to cart with strict stock validation
  bool addItem(Product product) {
    final existingItem = _cart.items.firstWhere(
      (item) => item.product.id == product.id,
      orElse: () => CartItem(product: product, quantity: 0),
    );
    final requestedQuantity = existingItem.quantity + 1;

    if (requestedQuantity > product.stock) {
      _checkoutError = InsufficientStockException(
        productId: product.id,
        productName: product.nameAr,
        requested: requestedQuantity,
        available: product.stock,
      );
      notifyListeners();
      return false;
    }

    _cart = _cart.addItem(product);
    _checkoutError = null;
    notifyListeners();
    return true;
  }

  /// Removes item from cart
  void removeItem(String productId) {
    _cart = _cart.removeItem(productId);
    _checkoutError = null;
    notifyListeners();
  }

  /// Updates quantity in cart with strict stock validation
  bool updateQuantity(String productId, int quantity, {int? maxStock}) {
    if (quantity <= 0) {
      removeItem(productId);
      return true;
    }

    final item = _cart.items.firstWhere((i) => i.product.id == productId);
    final availableStock = maxStock ?? item.product.stock;

    if (quantity > availableStock) {
      _checkoutError = InsufficientStockException(
        productId: productId,
        productName: item.product.nameAr,
        requested: quantity,
        available: availableStock,
      );
      notifyListeners();
      return false;
    }

    _cart = _cart.updateQuantity(productId, quantity);
    _checkoutError = null;
    notifyListeners();
    return true;
  }

  void setDiscount(int discountPiastres) {
    _cart = _cart.setDiscount(discountPiastres);
    notifyListeners();
  }

  void clear() {
    _cart = _cart.clear();
    _checkoutError = null;
    _lastCompletedSale = null;
    notifyListeners();
  }

  Future<bool> checkout({
    required String paymentMethod,
    required String cashierId,
  }) async {
    if (_cart.isEmpty) return false;

    _isCheckingOut = true;
    _checkoutError = null;
    _lastCompletedSale = null;
    notifyListeners();

    try {
      final sale = await _saleRepository.createSale(
        items: _cart.items,
        discount: _cart.discountPiastres,
        paymentMethod: paymentMethod,
        cashierId: cashierId,
      );

      _lastCompletedSale = sale;
      _cart = _cart.clear(); // Clear cart on success!
      notifyListeners();
      return true;
    } catch (e) {
      if (e is InsufficientStockException) {
        _checkoutError = e;
      } else if (e is AppException) {
        _checkoutError = e;
      } else {
        _checkoutError = FirestoreException(message: e.toString());
      }
      notifyListeners();
      return false;
    } finally {
      _isCheckingOut = false;
      notifyListeners();
    }
  }
}
