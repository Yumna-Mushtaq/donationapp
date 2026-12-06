import '../../../core/app_config.dart';
import '../../../core/exceptions.dart';

/// Contract implemented by each simulated payment provider.
abstract class PaymentGateway {
  /// Attempts the simulated charge.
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

/// Simulated Easypaisa gateway.
class EasypaisaGateway extends _DemoGateway {}
/// Simulated JazzCash gateway.
class JazzCashGateway extends _DemoGateway {}
/// Simulated debit or credit card gateway.
class CardGateway extends _DemoGateway {}

/// Creates a simulated gateway for the selected payment method.
class PaymentGatewayFactory {
  /// Returns a supported gateway.
  static PaymentGateway create(String method) => switch (method) {
    'Easypaisa' => EasypaisaGateway(),
    'JazzCash' => JazzCashGateway(),
    _ => CardGateway(),
  };
}

/// Validates amounts and invokes an injected payment gateway.
class PaymentService {
  /// Creates the service with a gateway.
  PaymentService(this.gateway);
  /// The selected gateway.
  final PaymentGateway gateway;
  /// Charges a positive amount through the demo gateway.
  Future<void> pay(double amount) async {
    if (amount <= 0) throw const InvalidAmountException('Enter an amount greater than zero.');
    await gateway.pay(amount);
  }
}
