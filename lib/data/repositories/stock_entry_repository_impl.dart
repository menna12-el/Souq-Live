import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/data/models/stock_entry_model.dart';
import 'package:souq_live_app/domain/entities/stock_entry.dart';
import 'package:souq_live_app/domain/repositories/stock_entry_repository.dart';

class StockEntryRepositoryImpl implements StockEntryRepository {
  final FirebaseFirestore _firestore;

  StockEntryRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<StockEntry>> watchTodayEntries() {
    final now = DateTime.now();
    final startOfToday = Timestamp.fromDate(DateTime(now.year, now.month, now.day));
    final endOfToday = Timestamp.fromDate(DateTime(now.year, now.month, now.day, 23, 59, 59));

    return _firestore
        .collection('stockEntries')
        .where('createdAt', isGreaterThanOrEqualTo: startOfToday)
        .where('createdAt', isLessThanOrEqualTo: endOfToday)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => StockEntryModel.fromFirestore(doc))
            .toList());
  }

  @override
  Future<List<StockEntry>> getEntriesForProduct(String productId) async {
    final snapshot = await _firestore
        .collection('stockEntries')
        .where('productId', isEqualTo: productId)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) => StockEntryModel.fromFirestore(doc)).toList();
  }

  @override
  Stream<List<StockEntry>> watchExpiringEntries(DateTime before) {
    return _firestore
        .collection('stockEntries')
        .where('expiresAt', isLessThanOrEqualTo: Timestamp.fromDate(before))
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => StockEntryModel.fromFirestore(doc))
            .where((entry) => !entry.isExpired)
            .toList());
  }
}
