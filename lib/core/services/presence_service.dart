import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PresenceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static final PresenceService _instance = PresenceService._internal();
  factory PresenceService() => _instance;
  PresenceService._internal();

  /// Call this when the app starts or user logs in, and handle app lifecycle
  void setOnlineStatus(bool isOnline) async {
    final user = _auth.currentUser;
    if (user != null) {
      final userRef = _firestore.collection('users').doc(user.uid);
      try {
        await userRef.set({
          'isOnline': isOnline,
          'lastSeen': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error updating presence: $e');
      }
    }
  }

  /// Listen to a specific user's status
  Stream<DocumentSnapshot> getUserPresence(String userId) {
    return _firestore.collection('users').doc(userId).snapshots();
  }
}
