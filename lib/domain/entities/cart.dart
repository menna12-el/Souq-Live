import 'package:equatable/equatable.dart';
import 'package:souq_live_app/domain/entities/product.dart';

/// A single item in the shopping cart.
class CartItem extends Equatable {
  final Product product;
  final int quantity;

  const CartItem({
    required this.product,
    required this.quantity,
  });

  int get lineTotal => product.sellPrice * quantity;

  CartItem copyWith({
    Product? product,
    int? quantity,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  List<Object?> get props => [product.id, quantity];
}

/// Immutable shopping cart with discount support.
///
/// The cart preserves items on checkout failure so the cashier
/// can adjust quantities or remove items without losing the order.
class Cart extends Equatable {
  final List<CartItem> items;
  final int discountPiastres;

  const Cart({
    this.items = const [],
    this.discountPiastres = 0,
  });

  int get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);
  int get total => (subtotal - discountPiastres).clamp(0, subtotal);
  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  int get uniqueItemCount => items.length;

  /// Adds a product to the cart. Increments quantity if already present.
  Cart addItem(Product product) {
    final index = items.indexWhere((item) => item.product.id == product.id);
    if (index >= 0) {
      final updated = List<CartItem>.from(items);
      updated[index] = updated[index].copyWith(
        quantity: updated[index].quantity + 1,
      );
      return Cart(items: updated, discountPiastres: discountPiastres);
    }
    return Cart(
      items: [...items, CartItem(product: product, quantity: 1)],
      discountPiastres: discountPiastres,
    );
  }

  /// Removes a product entirely from the cart.
  Cart removeItem(String productId) {
    return Cart(
      items: items.where((item) => item.product.id != productId).toList(),
      discountPiastres: discountPiastres,
    );
  }

  /// Updates quantity for a product. Removes item if quantity <= 0.
  Cart updateQuantity(String productId, int quantity) {
    if (quantity <= 0) return removeItem(productId);
    final updated = items.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(quantity: quantity);
      }
      return item;
    }).toList();
    return Cart(items: updated, discountPiastres: discountPiastres);
  }

  /// Sets the absolute discount in piastres.
  Cart setDiscount(int discount) {
    return Cart(
      items: items,
      discountPiastres: discount.clamp(0, subtotal),
    );
  }

  /// Clears all items and discount.
  Cart clear() => const Cart();

  @override
  List<Object?> get props => [items, discountPiastres];
}
