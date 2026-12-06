import '../../../core/exceptions.dart';
import '../repositories/tracking_repository.dart';

/// Validates and publishes utilization reports.
class ReportService {
  /// Creates the service with an injected repository.
  ReportService(this.repository);
  /// Report storage contract.
  final TrackingRepository repository;
  /// Validates and saves a utilization report.
  Future<void> post(String ngoId, {required String title, required String description,
    required double amount}) async {
    if (title.trim().isEmpty || description.trim().isEmpty || amount <= 0) {
      throw const InvalidReportException('Enter a title, description, and amount above zero.');
    }
    await repository.addReport(ngoId, {
      'title': title.trim(), 'description': description.trim(), 'amount': amount,
    });
  }
}
