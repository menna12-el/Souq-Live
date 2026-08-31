import 'package:souq_live_app/domain/entities/stock_entry.dart';

abstract class StockEntryRepository {
  Stream<List<StockEntry>> watchTodayEntries();
  Future<List<StockEntry>> getEntriesForProduct(String productId);
  Stream<List<StockEntry>> watchExpiringEntries(DateTime before);
}
