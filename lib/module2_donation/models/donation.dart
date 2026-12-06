/// Shared donation value type.
abstract class Donation {
  /// Creates a donation value.
  const Donation(this.amount, this.paymentMethod);
  /// Amount in PKR.
  final double amount;
  /// Chosen payment method.
  final String paymentMethod;
  /// Donation kind stored in Firestore.
  String get type;
}
/// One-time donation subtype.
class OneTimeDonation extends Donation {
  /// Creates a one-time donation.
  const OneTimeDonation(super.amount, super.paymentMethod);
  @override String get type => 'one-time';
}
/// Monthly donation subtype.
class MonthlyDonation extends Donation {
  /// Creates a monthly donation.
  const MonthlyDonation(super.amount, super.paymentMethod);
  @override String get type => 'monthly';
}
/// Factory for donation subtypes.
class DonationFactory {
  /// Creates a donation matching the recurring selection.
  static Donation create(bool monthly, double amount, String method) =>
      monthly ? MonthlyDonation(amount, method) : OneTimeDonation(amount, method);
}
