import '../../../core/app_config.dart';
import '../../../core/exceptions.dart';

/// Contract implemented by simulated payment gateways.
abstract class PaymentGateway {
  /// Attempts a simulated payment.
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

/// Factory for selecting a simulated gateway by payment method.
class PaymentGatewayFactory {
  /// Creates the matching gateway.
  static PaymentGateway create(String method) => switch (method) {
        'Easypaisa' => EasypaisaGateway(),
        'JazzCash' => JazzCashGateway(),
        _ => CardGateway(),
      };
}

/// Validates amounts and invokes an injected gateway or the selected method gateway.
class PaymentService {
  /// Creates a payment service with an optional gateway override for testing.
  PaymentService([this.gateway]);

  /// Optional gateway override.
  final PaymentGateway? gateway;

  /// Attempts payment after amount validation.
  Future<void> pay(double amount, {String method = 'Card'}) async {
    if (amount <= 0) {
      throw const InvalidAmountException('Enter an amount greater than zero.');
    }
    if (amount > AppConfig.instance.maxPaymentLimit) {
      throw const PaymentFailedException('Demo payment limit exceeded.');
    }
    await (gateway ?? PaymentGatewayFactory.create(method)).pay(amount);
  }
}
