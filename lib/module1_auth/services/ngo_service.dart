import '../../../core/exceptions.dart';
import '../repositories/ngo_repository.dart';

/// NGO approval and cause-management use cases.
class NgoService {
  /// Creates a service with an injected repository.
  NgoService(this.repository);
  /// NGO storage contract.
  final NgoRepository repository;
  /// Lists currently pending NGO accounts.
  Future<List<Map<String, dynamic>>> pending() => repository.pending();
  /// Gets the available causes.
  Future<List<String>> causes() => repository.causes();
  /// Approves or rejects a pending NGO.
  Future<void> decide(String uid, bool approve) =>
      repository.setApproval(uid, approve ? 'approved' : 'rejected');
  /// Saves a trimmed, non-empty cause.
  Future<void> addCause(String value) async {
    final cause = value.trim();
    if (cause.isEmpty) throw const AppException('Cause cannot be empty.');
    await repository.addCause(cause);
  }
  /// Removes a cause.
  Future<void> removeCause(String cause) => repository.removeCause(cause);
  /// Returns approved NGOs filtered by search and cause.
  Future<List<Map<String, dynamic>>> approved({String cause = '', String search = ''}) =>
      repository.approved(cause: cause, search: search);
}
