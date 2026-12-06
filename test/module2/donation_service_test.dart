import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:donationapp/core/exceptions.dart';
import 'package:donationapp/module1_auth/repositories/ngo_repository.dart';
import 'package:donationapp/module2_donation/models/donation.dart';
import 'package:donationapp/module2_donation/repositories/donation_repository.dart';
import 'package:donationapp/module2_donation/services/donation_service.dart';
import 'package:donationapp/module2_donation/services/payment_service.dart';
import 'package:donationapp/module3_tracking/repositories/tracking_repository.dart';

class _Ngo extends Mock implements NgoRepository {}
class _Donations extends Mock implements DonationRepository {}
class _Tracking extends Mock implements TrackingRepository {}
class _Gateway extends Mock implements PaymentGateway {}

void main() {
  test('factory returns one-time and monthly donation variants', () {
    expect(DonationFactory.create(false, 500, 'Card'), isA<OneTimeDonation>());
    expect(DonationFactory.create(true, 500, 'Card'), isA<MonthlyDonation>());
  });

  test('payment rejects zero, negative and over-limit amounts', () async {
    final gateway = _Gateway();
    final service = PaymentService(gateway);
    await expectLater(service.pay(0), throwsA(isA<InvalidAmountException>()));
    await expectLater(service.pay(-1), throwsA(isA<InvalidAmountException>()));
    await expectLater(service.pay(100001), throwsA(isA<PaymentFailedException>()));
    verifyNever(() => gateway.pay(any()));
  });

  test('donation refuses an unapproved NGO', () async {
    final ngos = _Ngo();
    final repository = _Donations();
    final tracking = _Tracking();
    when(() => ngos.getNgo('ngo-1')).thenAnswer((_) async => {'status': 'pending'});
    final service = DonationService(repository, ngos, tracking, PaymentService(_Gateway()));
    await expectLater(service.donate(
      ngo: {'id': 'ngo-1', 'status': 'approved'},
      donor: {'uid': 'd'}, amount: 10, method: 'Card', monthly: false,
    ), throwsA(isA<UnverifiedNgoException>()));
  });

  test('status advances by exactly one step', () async {
    final ngos = _Ngo();
    final repository = _Donations();
    final tracking = _Tracking();

    when(() => repository.updateStatus('gift-1', 'allocated'))
        .thenAnswer((_) async {});
    when(() => tracking.addNotification(
          any<String>(),
          any<Map<String, dynamic>>(),
        )).thenAnswer((_) async {});

    final service = DonationService(repository, ngos, tracking, PaymentService(_Gateway()));
    await service.advance({
      'id': 'gift-1',
      'status': 'received',
      'donorId': 'donor-1',
      'ngoName': 'Test NGO',
    });

    verify(() => repository.updateStatus('gift-1', 'allocated')).called(1);
    verify(() => tracking.addNotification(
      'donor-1',
      any<Map<String, dynamic>>(),
    )).called(1);

    await expectLater(
      service.advance({'id': 'gift-1', 'status': 'utilized'}),
      throwsA(isA<InvalidStatusChangeException>()),
    );
    verifyNoMoreInteractions(repository);
    verifyNoMoreInteractions(tracking);
  });

  test('paused and cancelled recurring plans are never charged', () async {
    final ngos = _Ngo();
    final repository = _Donations();
    final tracking = _Tracking();
    final gateway = _Gateway();
    when(() => repository.plans('d-1')).thenAnswer((_) async => [
      {'id': 'p1', 'status': 'paused', 'nextDue': '2020-01-01', 'amount': 50, 'ngoId': 'n'},
      {'id': 'p2', 'status': 'cancelled', 'nextDue': '2020-01-01', 'amount': 75, 'ngoId': 'n'},
    ]);
    final service = DonationService(repository, ngos, tracking, PaymentService(gateway));
    await service.chargeDuePlans({'uid': 'd-1'});
    verifyNever(() => gateway.pay(any()));
  });
}
