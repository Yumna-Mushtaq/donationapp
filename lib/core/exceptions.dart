/// Base class for errors that are safe to show to users.
class AppException implements Exception {
  /// Creates an app error with a user-facing message.
  const AppException(this.message);
  /// Human-readable error message.
  final String message;
  @override
  String toString() => message;
}
/// Invalid or unsupported donation amount.
class InvalidAmountException extends AppException { /// Creates an amount error.
  const InvalidAmountException(super.message);
}
/// Simulated payment was declined.
class PaymentFailedException extends AppException { /// Creates a payment error.
  const PaymentFailedException(super.message);
}
/// NGO is not approved to receive donations.
class UnverifiedNgoException extends AppException { /// Creates a verification error.
  const UnverifiedNgoException(super.message);
}
/// Donation status cannot be moved this way.
class InvalidStatusChangeException extends AppException { /// Creates a status error.
  const InvalidStatusChangeException(super.message);
}
/// Utilization report input is invalid.
class InvalidReportException extends AppException { /// Creates a report validation error.
  const InvalidReportException(super.message);
}
