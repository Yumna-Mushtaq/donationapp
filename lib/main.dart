import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/app_config.dart';
import 'core/theme.dart';
import 'module1_auth/repositories/auth_repository.dart';
import 'module1_auth/repositories/ngo_repository.dart';
import 'module1_auth/services/auth_service.dart';
import 'module1_auth/services/ngo_service.dart';
import 'module1_auth/screens/auth_screens.dart';
import 'module2_donation/repositories/donation_repository.dart';
import 'module2_donation/services/donation_service.dart';
import 'module2_donation/services/payment_service.dart';
import 'module3_tracking/repositories/tracking_repository.dart';
import 'module3_tracking/services/notification_service.dart';
import 'module3_tracking/services/report_service.dart';

/// Initializes Firebase and launches the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  final ngos = FirestoreNgoRepository();
  final tracking = FirestoreTrackingRepository();
  runApp(MultiProvider(providers: [
    Provider<AuthService>(create: (_) => AuthService(FirestoreAuthRepository())),
    Provider<NgoService>(create: (_) => NgoService(ngos)),
    Provider<DonationService>(create: (_) => DonationService(
      FirestoreDonationRepository(), ngos, tracking, PaymentService(),
    )),
    Provider<ReportService>(create: (_) => ReportService(tracking)),
    ChangeNotifierProvider<NotificationService>(
      create: (_) => NotificationService(tracking),
    ),
  ], child: const DonationApp()));
}

/// Root Material 3 application.
class DonationApp extends StatelessWidget {
  /// Creates the application.
  const DonationApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: AppConfig.instance.appName,
        theme: appTheme,
        debugShowCheckedModeBanner: false,
        home: const LoginScreen(),
      );
}
