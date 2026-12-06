import '../../core/exceptions.dart';
import '../repositories/auth_repository.dart';

/// Authentication use cases backed by an injected repository.
class AuthService {
  /// Creates the service with its persistence dependency.
  AuthService(this.repository);

  /// Authentication storage contract.
  final AuthRepository repository;

  /// Signs in and returns the Firestore user profile.
  Future<Map<String, dynamic>> login(String email, String password) =>
      repository.signIn(email.trim(), password);

  /// Registers a donor or NGO account.
  Future<void> register(Map<String, dynamic> profile, String password) =>
      repository.register(profile, password);

  /// Signs out the current session.
  Future<void> logout() => repository.signOut();
}
