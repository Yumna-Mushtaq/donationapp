/// Immutable application settings singleton.
class AppConfig {
  AppConfig._();
  /// The single configuration instance.
  static final AppConfig instance = AppConfig._();
  /// Application title.
  final String appName = 'Donation App';
  /// Maximum amount accepted by the simulated gateway.
  final double maxPaymentLimit = 100000;
  /// Built-in causes used when Firestore has no cause documents.
  final List<String> defaultCauses = const ['Education', 'Health', 'Food', 'Disaster Relief'];
}
