import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/data/models/daily_summary_model.dart';
import 'package:souq_live_app/domain/entities/daily_summary.dart';
import 'package:souq_live_app/domain/repositories/summary_repository.dart';

class SummaryRepositoryImpl implements SummaryRepository {
  final FirebaseFirestore _firestore;

  SummaryRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<DailySummary?> watchTodaySummary() {
    final today = AppDateUtils.todayKey();
    return _firestore
        .collection('dailySummaries')
        .doc(today)
        .snapshots()
        .map((doc) => doc.exists ? DailySummaryModel.fromFirestore(doc) : null);
  }

  @override
  Future<DailySummary?> getDailySummary(String dateKey) async {
    final doc = await _firestore.collection('dailySummaries').doc(dateKey).get();
    if (!doc.exists) return null;
    return DailySummaryModel.fromFirestore(doc);
  }

  @override
  Future<List<DailySummary>> getMonthlySummaries(int year, int month) async {
    final startKey = '$year-${month.toString().padLeft(2, '0')}-01';
    final lastDay = AppDateUtils.daysInMonth(year, month);
    final endKey = '$year-${month.toString().padLeft(2, '0')}-$lastDay';

    final snapshot = await _firestore
        .collection('dailySummaries')
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: startKey)
        .where(FieldPath.documentId, isLessThanOrEqualTo: endKey)
        .get();

    return snapshot.docs.map((doc) => DailySummaryModel.fromFirestore(doc)).toList();
  }

  @override
  Stream<List<DailySummary>> watchMonthlySummaries(int year, int month) {
    final startKey = '$year-${month.toString().padLeft(2, '0')}-01';
    final lastDay = AppDateUtils.daysInMonth(year, month);
    final endKey = '$year-${month.toString().padLeft(2, '0')}-$lastDay';

    return _firestore
        .collection('dailySummaries')
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: startKey)
        .where(FieldPath.documentId, isLessThanOrEqualTo: endKey)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => DailySummaryModel.fromFirestore(doc)).toList());
  }

  @override
  Future<void> rebuildSummary(String dateKey) async {
    await _firestore.collection('rebuildRequests').add({
      'dateKey': dateKey,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'pending',
    });
  }
}