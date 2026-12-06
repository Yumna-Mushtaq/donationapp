import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/app_config.dart';

/// NGO and cause persistence contract.
abstract class NgoRepository {
  /// Returns approved NGOs, filtered in memory to avoid composite indexes.
  Future<List<Map<String, dynamic>>> approved({String cause = '', String search = ''});
  /// Returns pending NGO profiles.
  Future<List<Map<String, dynamic>>> pending();
  /// Reads available causes.
  Future<List<String>> causes();
  /// Adds a cause to Firestore.
  Future<void> addCause(String cause);
  /// Removes a cause from Firestore.
  Future<void> removeCause(String cause);
  /// Sets NGO approval state.
  Future<void> setApproval(String uid, String status);
  /// Gets a single NGO profile.
  Future<Map<String, dynamic>?> getNgo(String uid);
  /// Saves editable organization profile fields.
  Future<void> updateProfile(String uid, Map<String, dynamic> fields);
}
/// Firestore implementation for NGOs and causes.
class FirestoreNgoRepository implements NgoRepository {
  /// Creates a repository with an optional Firestore instance.
  FirestoreNgoRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  Future<List<Map<String, dynamic>>> _read(Query<Map<String, dynamic>> query) async =>
      (await query.get()).docs.map((d) => {...d.data(), 'id': d.id}).toList();
  @override
  Future<List<Map<String, dynamic>>> approved({String cause = '', String search = ''}) async {
    var rows = await _read(_db.collection('ngos').where('status', isEqualTo: 'approved'));
    if (cause.isNotEmpty) rows = rows.where((n) => n['cause'] == cause).toList();
    if (search.isNotEmpty) rows = rows.where((n) =>
      '${n['name']} ${n['city']}'.toLowerCase().contains(search.toLowerCase())).toList();
    return rows;
  }
  @override
  Future<List<Map<String, dynamic>>> pending() =>
      _read(_db.collection('ngos').where('status', isEqualTo: 'pending'));
  @override
  Future<List<String>> causes() async {
    final rows = (await _db.collection('causes').get()).docs.map((d) => d.id).toList();
    return rows.isEmpty ? AppConfig.instance.defaultCauses : rows..sort();
  }
  @override
  Future<void> addCause(String cause) => _db.collection('causes').doc(cause).set({'name': cause});
  @override
  Future<void> removeCause(String cause) => _db.collection('causes').doc(cause).delete();
  @override
  Future<void> setApproval(String uid, String status) async {
    await _db.collection('ngos').doc(uid).update({'status': status});
    await _db.collection('users').doc(uid).update({'status': status});
  }
  @override
  Future<Map<String, dynamic>?> getNgo(String uid) async {
    final doc = await _db.collection('ngos').doc(uid).get();
    return doc.exists ? {...doc.data()!, 'id': uid} : null;
  }
  @override
  Future<void> updateProfile(String uid, Map<String, dynamic> fields) async {
    await _db.collection('ngos').doc(uid).update(fields);
    await _db.collection('users').doc(uid).update(fields);
  }
}
