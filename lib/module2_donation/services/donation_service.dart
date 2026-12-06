import '../../core/exceptions.dart';
import '../models/donation.dart';
import '../repositories/donation_repository.dart';
import '../../module1_auth/repositories/ngo_repository.dart';
import '../../module3_tracking/repositories/tracking_repository.dart';
import 'payment_service.dart';

/// Donation and recurring-plan use cases.
class DonationService {
  /// Creates the service with injected persistence and collaborators.
  DonationService(this.repository, this.ngos, this.tracking, this.payment);

  /// Donation persistence contract.
  final DonationRepository repository;
  /// NGO verification source.
  final NgoRepository ngos;
  /// Notification persistence contract.
  final TrackingRepository tracking;
  /// Simulated payment service.
  final PaymentService payment;

  /// Verifies the recipient, charges and saves a donation.
  Future<Map<String, dynamic>> donate({
    required Map<String, dynamic> ngo,
    required Map<String, dynamic> donor,
    required double amount,
    required String method,
    required bool monthly,
  }) async {
    final ngoId = (ngo['id'] ?? ngo['uid']).toString();
    final profile = await ngos.getNgo(ngoId);
    if ((profile?['status'] ?? ngo['status']) != 'approved') {
      throw const UnverifiedNgoException('This NGO is not approved to receive donations.');
    }
    await payment.pay(amount, method: method);
    final now = DateTime.now();
    final data = <String, dynamic>{
      'ngoId': ngoId,
      'ngoName': ngo['name'] ?? ngo['organizationName'],
      'donorId': donor['uid'],
      'donorName': donor['name'],
      'amount': amount,
      'type': DonationFactory.create(monthly, amount, method).type,
      'paymentMethod': method,
      'status': 'received',
      'createdAt': now.toIso8601String(),
    };
    final receipt = await repository.createDonation(data);
    if (monthly) {
      await repository.createPlan({...data, 'status': 'active',
        'nextDue': now.add(const Duration(days: 30)).toIso8601String()});
    }
    return {...data, 'receipt': receipt};
  }

  /// Charges only active, due plans when the donor opens the app.
  Future<void> chargeDuePlans(Map<String, dynamic> donor) async {
    final plans = await repository.plans(donor['uid'].toString());
    final now = DateTime.now();
    for (final plan in plans) {
      if (plan['status'] != 'active') continue;
      final due = DateTime.tryParse(plan['nextDue']?.toString() ?? '');
      if (due == null || due.isAfter(now)) continue;
      try {
        final ngo = await ngos.getNgo(plan['ngoId'].toString());
        if (ngo?['status'] != 'approved') continue;
        await payment.pay((plan['amount'] as num).toDouble(),
            method: plan['paymentMethod']?.toString() ?? 'Card');
        await repository.createDonation({...plan, 'status': 'received',
          'type': 'monthly', 'createdAt': now.toIso8601String()});
        await repository.updatePlan(plan['id'].toString(), {
          'nextDue': due.add(const Duration(days: 30)).toIso8601String(),
        });
      } on AppException {
        continue;
      }
    }
  }

  /// Advances a donation by one step and notifies its donor.
  Future<void> advance(Map<String, dynamic> donation) async {
    const states = ['received', 'allocated', 'utilized'];
    final index = states.indexOf(donation['status']?.toString() ?? '');
    if (index < 0 || index == states.length - 1) {
      throw const InvalidStatusChangeException('Donation status cannot move further.');
    }
    final status = states[index + 1];
    await repository.updateStatus(donation['id'].toString(), status);
    await tracking.addNotification(donation['donorId'].toString(), {
      'title': 'Donation $status',
      'message': '${donation['ngoName']} marked your donation $status.',
    });
  }
}
