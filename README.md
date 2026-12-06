# Donation App

A compact Flutter Android application using Material 3, Provider, Firebase Authentication, and Cloud Firestore.

## Firebase Android setup
1. Install Flutter and Android Studio; configure an emulator or device.
2. Create a Firebase project and register the Android application using the package ID in `android/app/build.gradle`.
3. Enable Email/Password in Firebase Authentication and create a Cloud Firestore database.
4. Add Firebase's generated `google-services.json` to `android/app/` and configure the Google Services Gradle plugin using Firebase's current Flutter/Android instructions. Initialize Firebase before `runApp` as done in `lib/main.dart`.
5. Run `flutter pub get`, then `flutter run`. Run tests using `flutter test`.

## Initial Firestore data
- Register donor and NGO accounts in-app. NGO records are created with `status: pending`.
- Create an admin Firebase Auth account and a matching `users/{uid}` document with `role: admin`, `name`, and `uid`.
- Seed `causes` with document IDs `Education`, `Health`, `Food`, `Disaster Relief`. The UI falls back to these when the collection is empty.
- Collections used: `users`, `ngos`, `causes`, `donations`, `recurringPlans`, `reports`, `notifications`.

## Syllabus mapping
| SCD topic | Implementation files |
|---|---|
| SOLID / Dependency inversion | `lib/module1_auth/services/`, `lib/module2_donation/services/`, `lib/module3_tracking/services/` and their repository contracts |
| Singleton | `lib/core/app_config.dart` |
| Factory | `lib/module2_donation/models/donation.dart`, `lib/module2_donation/services/donation_service.dart` |
| Observer | `lib/module3_tracking/services/notification_service.dart`, registered in `lib/main.dart` |
| Custom exceptions | `lib/core/exceptions.dart` |
| Unit testing / mocktail | `test/module1/`, `test/module2/`, `test/module3/` |
| Refactoring / modular design | `lib/core/`, `lib/module1_auth/`, `lib/module2_donation/`, `lib/module3_tracking/` |
| Version control | Git history and `copilot/donation-app-implementation` branch |
