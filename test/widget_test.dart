import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donationapp/main.dart';

void main() {
  testWidgets('Donation App shows the login screen and Material 3 theme', (tester) async {
    await tester.pumpWidget(const DonationApp());
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Log in to continue. Donor, NGO and Admin all use this screen.'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(Theme.of(tester.element(find.byType(MaterialApp))).useMaterial3, isTrue);
  });
}
