import '../../../core/exceptions.dart';
import '../repositories/auth_repository.dart';

/// Authentication use cases.
class AuthService {
  /// Creates a service with an injected repository.
  AuthService(this.repository);
  /// Authentication storage contract.
  final AuthRepository repository;
  /// Signs in and returns the Firestore role/profile.
  Future<Map<String, dynamic>> login(String email, String password) =>
      repository.signIn(email.trim(), password);
  /// Registers a donor or NGO account.
  Future<void> register(Map<String, dynamic> profile, String password) =>
      repository.register(profile, password);
  /// Signs out the current user.
  Future<void> logout() => repository.signOut();
}
