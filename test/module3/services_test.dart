import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:donationapp/core/exceptions.dart';
import 'package:donationapp/module3_tracking/repositories/tracking_repository.dart';
import 'package:donationapp/module3_tracking/services/notification_service.dart';
import 'package:donationapp/module3_tracking/services/report_service.dart';
class _Tracking extends Mock implements TrackingRepository {}
void main() {
  test('report service validates required fields', () async {
    final repo = _Tracking();
    final service = ReportService(repo);
    await expectLater(service.post('ngo', title: '', description: 'text', amount: 10),
      throwsA(isA<InvalidReportException>()));
    when(() => repo.addReport('ngo', any())).thenAnswer((_) async {});
    await service.post('ngo', title: 'Food', description: 'Used for meals', amount: 10);
    verify(() => repo.addReport('ngo', any())).called(1);
  });
  test('mark-all-read notifies listeners after updating storage', () async {
    final repo = _Tracking();
    when(() => repo.markRead('donor')).thenAnswer((_) async {});
    final service = NotificationService(repo);
    var calls = 0;
    service.addListener(() => calls++);
    await service.markAllRead('donor');
    expect(calls, 1);
  });
}
