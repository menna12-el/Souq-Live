import 'package:souq_live_app/domain/entities/daily_summary.dart';

abstract class SummaryRepository {
  Stream<DailySummary?> watchTodaySummary();
  Future<DailySummary?> getDailySummary(String dateKey);
  Future<List<DailySummary>> getMonthlySummaries(int year, int month);
  Stream<List<DailySummary>> watchMonthlySummaries(int year, int month);

  Future<void> rebuildSummary(String dateKey);
}