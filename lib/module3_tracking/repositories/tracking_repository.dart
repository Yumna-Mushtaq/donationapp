import 'package:cloud_firestore/cloud_firestore.dart';

/// Report and notification persistence contract.
abstract class TrackingRepository {
  /// Reads utilization reports for an NGO.
  Future<List<Map<String, dynamic>>> reports(String ngoId);
  /// Creates an NGO utilization report.
  Future<void> addReport(String ngoId, Map<String, dynamic> report);
  /// Reads a user's notifications.
  Future<List<Map<String, dynamic>>> notifications(String uid);
  /// Marks all notifications for a user as read.
  Future<void> markRead(String uid);
  /// Creates a notification for a user.
  Future<void> addNotification(String uid, Map<String, dynamic> notification);
}
/// Firestore report and notification implementation.
class FirestoreTrackingRepository implements TrackingRepository {
  /// Creates a repository with an optional Firestore instance.
  FirestoreTrackingRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  Future<List<Map<String, dynamic>>> _read(Query<Map<String, dynamic>> query) async =>
      (await query.get()).docs.map((d) => {...d.data(), 'id': d.id}).toList();
  @override
  Future<List<Map<String, dynamic>>> reports(String ngoId) =>
      _read(_db.collection('reports').where('ngoId', isEqualTo: ngoId));
  @override
  Future<void> addReport(String ngoId, Map<String, dynamic> report) =>
      _db.collection('reports').add({...report, 'ngoId': ngoId, 'createdAt': DateTime.now().toIso8601String()});
  @override
  Future<List<Map<String, dynamic>>> notifications(String uid) =>
      _read(_db.collection('notifications').where('userId', isEqualTo: uid));
  @override
  Future<void> markRead(String uid) async {
    final docs = await _db.collection('notifications').where('userId', isEqualTo: uid).get();
    for (final doc in docs.docs) { await doc.reference.update({'read': true}); }
  }
  @override
  Future<void> addNotification(String uid, Map<String, dynamic> notification) =>
      _db.collection('notifications').add({...notification, 'userId': uid, 'read': false,
        'createdAt': DateTime.now().toIso8601String()});
}
