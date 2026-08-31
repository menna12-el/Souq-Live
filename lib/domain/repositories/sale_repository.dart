import 'package:souq_live_app/domain/entities/sale.dart';
import 'package:souq_live_app/domain/entities/cart.dart';

abstract class SaleRepository {
  Future<Sale> createSale({
    required List<CartItem> items,
    required int discount,
    required String paymentMethod,
    required String cashierId,
  });
  Stream<List<Sale>> watchTodaySales({String? cashierId});
  Future<List<Sale>> getSalesByDateRange(DateTime start, DateTime end);
  Stream<List<Sale>> watchCashierSales(String cashierId, DateTime date);
}
