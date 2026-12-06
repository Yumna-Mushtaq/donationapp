import 'package:flutter/foundation.dart';
import '../repositories/tracking_repository.dart';

/// Observable notification loading and mark-read service.
class NotificationService extends ChangeNotifier {
  /// Creates the service with an injected repository.
  NotificationService(this.repository);
  /// Notification storage contract.
  final TrackingRepository repository;
  /// Loads a user's notifications.
  Future<List<Map<String, dynamic>>> load(String uid) => repository.notifications(uid);
  /// Marks every notification read and notifies listeners.
  Future<void> markAllRead(String uid) async {
    await repository.markRead(uid);
    notifyListeners();
  }
}
