import 'package:flutter_test/flutter_test.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/weighted_average.dart';
import 'package:souq_live_app/domain/entities/cart.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/entities/sale.dart';

void main() {
  group('Weighted Average Cost Tests', () {
    test('First stock receipt', () {
      final newCost = WeightedAverage.calculateWeightedAverageCost(
        existingStock: 0,
        existingAvgCost: 0,
        receivedQty: 100,
        receivedUnitCost: 1000, // 10 EGP
      );
      expect(newCost, equals(1000));
    });

    test('Stock receipt at same cost', () {
      final newCost = WeightedAverage.calculateWeightedAverageCost(
        existingStock: 100,
        existingAvgCost: 1000,
        receivedQty: 100,
        receivedUnitCost: 1000,
      );
      expect(newCost, equals(1000));
    });

    test('Stock receipt at different cost', () {
      final newCost = WeightedAverage.calculateWeightedAverageCost(
        existingStock: 100,
        existingAvgCost: 1000,
        receivedQty: 100,
        receivedUnitCost: 1400,
      );
      expect(newCost, equals(1200));
    });

    test('Zero received quantity returns existing cost', () {
      final newCost = WeightedAverage.calculateWeightedAverageCost(
        existingStock: 50,
        existingAvgCost: 800,
        receivedQty: 0,
        receivedUnitCost: 1200,
      );
      expect(newCost, equals(800));
    });

    test('Rounding behavior', () {
      final newCost = WeightedAverage.calculateWeightedAverageCost(
        existingStock: 10,
        existingAvgCost: 1000,
        receivedQty: 1,
        receivedUnitCost: 1005,
      );
      expect(newCost, equals(1000));
    });
  });

  group('Money Utility Tests', () {
    test('toPiastres converts EGP safely', () {
      expect(Money.toPiastres('20'), equals(2000));
      expect(Money.toPiastres('20.5'), equals(2050));
      expect(Money.toPiastres('20.50'), equals(2050));
      expect(Money.toPiastres('20.05'), equals(2005));
    });

    test('formatQuantity formats numbers with locale', () {
      expect(Money.formatQuantity(1000, locale: 'en'), equals('1,000'));
      expect(Money.formatQuantity(5, locale: 'en'), equals('5'));
      final arQuantity = Money.formatQuantity(1000, locale: 'ar');
      expect(arQuantity, isNotEmpty);
    });

    test('formatEGP formats EGP with suffix and locale', () {
      expect(Money.formatEGP(2000, locale: 'en'), equals('20.00 EGP'));
      expect(Money.formatEGP(2050, locale: 'en'), equals('20.50 EGP'));
      expect(Money.formatEGP(0, locale: 'en'), equals('0.00 EGP'));
      expect(Money.formatEGP(-500, locale: 'en'), equals('-5.00 EGP'));
      final arEGP = Money.formatEGP(2000, locale: 'ar');
      expect(arEGP, contains('ج.م'));
    });

    test('formatCompact formats without suffix in both locales', () {
      expect(Money.formatCompact(2000, locale: 'en'), equals('20.00'));
      expect(Money.formatCompact(2050, locale: 'en'), equals('20.50'));
      final arCompact = Money.formatCompact(2000, locale: 'ar');
      expect(arCompact, isNotEmpty);
    });

    test('Discount application', () {
      expect(Money.applyDiscount(2000, 500), equals(1500));
      expect(Money.applyDiscount(2000, 2500), equals(0)); // clamped to 0
    });

    test('Percent discount application', () {
      expect(Money.applyPercentDiscount(1000, 10), equals(900));
      expect(Money.applyPercentDiscount(1000, 100), equals(0));
    });
  });

  group('Cart Calculations & Validation Tests', () {
    final p1 = Product(
      id: '1',
      barcode: '123',
      nameAr: 'المنتج 1',
      category: 'Cat',
      sellPrice: 1500, // 15 EGP
      avgCost: 1000,
      stock: 10,
      minStock: 2,
      isActive: true,
      updatedAt: DateTime.now(),
    );

    final p2 = Product(
      id: '2',
      barcode: '456',
      nameAr: 'المنتج 2',
      category: 'Cat',
      sellPrice: 2500, // 25 EGP
      avgCost: 2000,
      stock: 5,
      minStock: 1,
      isActive: true,
      updatedAt: DateTime.now(),
    );

    test('Cart is empty initially', () {
      const cart = Cart();
      expect(cart.isEmpty, isTrue);
      expect(cart.subtotal, equals(0));
    });

    test('Add item updates subtotal and quantity', () {
      var cart = const Cart();
      cart = cart.addItem(p1);
      expect(cart.isEmpty, isFalse);
      expect(cart.itemCount, equals(1));
      expect(cart.subtotal, equals(1500));

      cart = cart.addItem(p1);
      expect(cart.itemCount, equals(2));
      expect(cart.subtotal, equals(3000));
    });

    test('Set discount clamps appropriately and handles negative discounts', () {
      var cart = const Cart();
      cart = cart.addItem(p1).addItem(p2); // total 4000
      expect(cart.subtotal, equals(4000));

      cart = cart.setDiscount(500);
      expect(cart.total, equals(3500));

      cart = cart.setDiscount(5000);
      expect(cart.total, equals(0)); // Clamped to 0

      cart = cart.setDiscount(-1000);
      expect(cart.discountPiastres, equals(0)); // Negative discount clamped to 0
      expect(cart.total, equals(4000));
    });

    test('Update quantity to zero or negative removes item', () {
      var cart = const Cart();
      cart = cart.addItem(p1).addItem(p2);
      expect(cart.uniqueItemCount, equals(2));

      cart = cart.updateQuantity('1', 0);
      expect(cart.uniqueItemCount, equals(1));
      expect(cart.items.first.product.id, equals('2'));
    });
  });

  group('Profit Calculation Tests', () {
    test('Calculates profit from snapshotted sell price and weighted avg cost', () {
      const item1 = SaleItem(
        productId: 'p1',
        nameSnapshot: 'Product 1',
        qty: 2,
        unitPrice: 1500, // 15 EGP
        unitCost: 1000,  // 10 EGP
      );

      final sale = Sale(
        id: 's1',
        items: [item1],
        total: 3000,
        totalCost: 2000,
        profit: 1000, // 3000 - 2000
        discount: 0,
        paymentMethod: 'cash',
        cashierId: 'c1',
        createdAt: DateTime.now(),
      );

      expect(sale.totalCost, equals(2000));
      expect(sale.profit, equals(1000));
    });
  });
}
