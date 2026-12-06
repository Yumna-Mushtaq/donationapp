import '../../../core/app_config.dart';
import '../../../core/exceptions.dart';
import '../../module1_auth/repositories/ngo_repository.dart';
import '../../module3_tracking/repositories/tracking_repository.dart';
import '../models/donation.dart';
import '../repositories/donation_repository.dart';

/// Contract for simulated payment providers.
abstract class PaymentGateway {
  /// Attempts simulated payment of an amount.
  Future<void> pay(double amount);
}

class _DemoGateway implements PaymentGateway {
  @override
  Future<void> pay(double amount) async {
    if (amount > AppConfig.instance.maxPaymentLimit) {
      throw const PaymentFailedException('Demo payment limit exceeded.');
    }
  }
}

/// Factory selecting a simulated payment gateway by method.
class PaymentGatewayFactory {
  /// Returns the gateway for a supported payment method.
  static PaymentGateway create(String method) {
    switch (method) {
      case 'Easypaisa':
        return EasypaisaGateway();
      case 'JazzCash':
        return JazzCashGateway();
      default:
        return CardGateway();
    }
  }
}

/// Simulated Easypaisa payment gateway.
class EasypaisaGateway extends _DemoGateway {}

/// Simulated JazzCash payment gateway.
class JazzCashGateway extends _DemoGateway {}

/// Simulated card payment gateway.
class CardGateway extends _DemoGateway {}

/// Validates payment amounts before invoking a gateway.
class PaymentService {
  /// Creates a payment service with an injected gateway.
  PaymentService(this.gateway);

  /// Selected payment provider.
  final PaymentGateway gateway;

  /// Validates and attempts simulated payment.
  Future<void> pay(double amount) async {
    if (amount <= 0) {
      throw const InvalidAmountException('Enter an amount greater than zero.');
    }
    await gateway.pay(amount);
  }
}

/// Donation and recurring-plan use cases.
class DonationService {
  /// Creates a service with injected persistence and collaborators.
  DonationService(this.repository, this.ngos, this.tracking, this.payment);

  /// Donation persistence contract.
  final DonationRepository repository;

  /// NGO verification data source.
  final NgoRepository ngos;

  /// Notification persistence contract.
  final TrackingRepository tracking;

  /// Payment simulation service.
  final PaymentService payment;

  /// Validates NGO eligibility and creates a donation.
  Future> donate({
    required Map<String, dynamic> ngo,
    required Map<String, dynamic> donor,
    required double amount,
    required String method,
    required bool monthly,
  }) async {
    final ngoId = (ngo['id'] ?? ngo['uid']).toString();
    final profile = await ngos.getNgo(ngoId);
    if ((profile?['status'] ?? ngo['status']) != 'approved') {
      throw const UnverifiedNgoException(
        'This NGO is not approved to receive donations.',
      );
    }
    await payment.pay(amount);
    final type = DonationFactory.create(monthly, amount, method).type;
    final now = DateTime.now();
    final data = <String, dynamic>{
      'ngoId': ngoId,
      'ngoName': ngo['name'] ?? ngo['organizationName'],
      'donorId': donor['uid'],
      'donorName': donor['name'],
      'amount': amount,
      'type': type,
      'paymentMethod': method,
      'status': 'received',
      'createdAt': now.toIso8601String(),
    };
    final receipt = await repository.createDonation(data);
    if (monthly) {
      await repository.createPlan({
        ...data,
        'status': 'active',
        'nextDue': now.add(const Duration(days: 30)).toIso8601String(),
      });
    }
    return {...data, 'receipt': receipt};
  }

  /// Charges a donor's active plans after their due date, once per invocation.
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
        await payment.pay((plan['amount'] as num).toDouble());
        await repository.createDonation({
          ...plan,
          'status': 'received',
          'type': 'monthly',
          'createdAt': now.toIso8601String(),
        });
        await repository.updatePlan(plan['id'].toString(), {
          'nextDue': due.add(const Duration(days: 30)).toIso8601String(),
        });
      } on AppException {
        continue;
      }
    }
  }

  /// Moves a donation exactly one step forward and alerts its donor.
  Future<void> advance(Map<String, dynamic> donation) async {
    const states = ['received', 'allocated', 'utilized'];
    final index = states.indexOf(donation['status']?.toString() ?? '');
    if (index < 0 || index >= states.length - 1) {
      throw const InvalidStatusChangeException(
        'Donation status cannot move further.',
      );
    }
    final status = states[index + 1];
    await repository.updateStatus(donation['id'].toString(), status);
    await tracking.addNotification(donation['donorId'].toString(), {
      'title': 'Donation $status',
      'message': '${donation['ngoName']} marked your donation $status.',
    });
  }
}
