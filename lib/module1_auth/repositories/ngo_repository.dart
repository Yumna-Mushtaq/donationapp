import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/app_config.dart';

/// Persistence contract for NGO profiles and causes.
abstract class NgoRepository {
  /// Returns approved NGOs with in-memory filters.
  Future<List<Map<String, dynamic>>> approved({String cause = '', String search = ''});
  /// Returns pending NGO profiles.
  Future<List<Map<String, dynamic>>> pending();
  /// Reads cause names, using defaults when the collection is empty.
  Future<List<String>> causes();
  /// Adds a cause.
  Future<void> addCause(String cause);
  /// Removes a cause.
  Future<void> removeCause(String cause);
  /// Updates an NGO approval status.
  Future<void> setApproval(String uid, String status);
  /// Reads one NGO profile.
  Future<Map<String, dynamic>?> getNgo(String uid);
  /// Updates profile fields in both NGO and user documents.
  Future<void> updateProfile(String uid, Map<String, dynamic> fields);
}

/// Firestore implementation of NGO persistence.
class FirestoreNgoRepository implements NgoRepository {
  /// Creates the repository with an optional Firestore instance.
  FirestoreNgoRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<List<Map<String, dynamic>>> _read(Query<Map<String, dynamic>> query) async {
    final docs = await query.get();
    return docs.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> approved({String cause = '', String search = ''}) async {
    var rows = await _read(_db.collection('ngos').where('status', isEqualTo: 'approved'));
    if (cause.isNotEmpty) rows = rows.where((row) => row['cause'] == cause).toList();
    final term = search.toLowerCase();
    if (term.isNotEmpty) {
      rows = rows.where((row) => '${row['name']} ${row['city']}'.toLowerCase().contains(term)).toList();
    }
    return rows;
  }

  @override
  Future<List<Map<String, dynamic>>> pending() =>
      _read(_db.collection('ngos').where('status', isEqualTo: 'pending'));

  @override
  Future<List<String>> causes() async {
    final rows = (await _db.collection('causes').get()).docs.map((doc) => doc.id).toList();
    if (rows.isEmpty) return AppConfig.instance.defaultCauses;
    rows.sort();
    return rows;
  }

  @override
  Future<void> addCause(String cause) =>
      _db.collection('causes').doc(cause).set({'name': cause});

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
