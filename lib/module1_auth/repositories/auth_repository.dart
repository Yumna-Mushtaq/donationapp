import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Authentication persistence contract.
abstract class AuthRepository {
  /// Signs in and returns the Firestore user profile.
  Future<Map<String, dynamic>> signIn(String email, String password);
  /// Creates an account and its profile document.
  Future<void> register(Map<String, dynamic> profile, String password);
  /// Ends the current Firebase session.
  Future<void> signOut();
}
/// Firebase Authentication and Firestore implementation.
class FirestoreAuthRepository implements AuthRepository {
  /// Creates a Firebase-backed repository.
  FirestoreAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  @override
  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final doc = await _db.collection('users').doc(result.user!.uid).get();
    if (!doc.exists) throw Exception('User profile was not found.');
    return {...doc.data()!, 'uid': result.user!.uid};
  }
  @override
  Future<void> register(Map<String, dynamic> profile, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: profile['email'] as String, password: password);
    final uid = credential.user!.uid;
    await _db.collection('users').doc(uid).set({...profile, 'uid': uid});
    if (profile['role'] == 'ngo') {
      await _db.collection('ngos').doc(uid).set({...profile, 'uid': uid, 'status': 'pending'});
    }
  }
  @override
  Future<void> signOut() => _auth.signOut();
}
