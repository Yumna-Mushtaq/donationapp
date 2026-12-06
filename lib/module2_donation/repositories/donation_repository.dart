import 'package:cloud_firestore/cloud_firestore.dart';

/// Donation and recurring-plan persistence contract.
abstract class DonationRepository {
  /// Saves a donation and returns its document ID.
  Future<String> createDonation(Map<String, dynamic> donation);
  /// Reads a donor's donations.
  Future<List<Map<String, dynamic>>> donorDonations(String uid);
  /// Reads a donor's recurring plans.
  Future<List<Map<String, dynamic>>> plans(String uid);
  /// Reads every donation for administration.
  Future<List<Map<String, dynamic>>> allDonations();
  /// Creates a recurring plan and returns its ID.
  Future<String> createPlan(Map<String, dynamic> plan);
  /// Updates plan fields.
  Future<void> updatePlan(String id, Map<String, dynamic> fields);
  /// Updates a donation status.
  Future<void> updateStatus(String id, String status);
}
/// Firestore donation implementation.
class FirestoreDonationRepository implements DonationRepository {
  /// Creates a repository with an optional Firestore instance.
  FirestoreDonationRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  Future<List<Map<String, dynamic>>> _read(Query<Map<String, dynamic>> query) async =>
      (await query.get()).docs.map((d) => {...d.data(), 'id': d.id}).toList();
  @override
  Future<String> createDonation(Map<String, dynamic> donation) async =>
      (await _db.collection('donations').add(donation)).id;
  @override
  Future<List<Map<String, dynamic>>> donorDonations(String uid) =>
      _read(_db.collection('donations').where('donorId', isEqualTo: uid));
  @override
  Future<List<Map<String, dynamic>>> plans(String uid) =>
      _read(_db.collection('recurringPlans').where('donorId', isEqualTo: uid));
  @override
  Future<List<Map<String, dynamic>>> allDonations() => _read(_db.collection('donations'));
  @override
  Future<String> createPlan(Map<String, dynamic> plan) async =>
      (await _db.collection('recurringPlans').add(plan)).id;
  @override
  Future<void> updatePlan(String id, Map<String, dynamic> fields) =>
      _db.collection('recurringPlans').doc(id).update(fields);
  @override
  Future<void> updateStatus(String id, String status) =>
      _db.collection('donations').doc(id).update({'status': status});
}
