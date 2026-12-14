import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/study_session.dart';

class FirestoreService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId => _auth.currentUser?.uid ?? '';

  // ========== USERS ==========

  Future<List<Map<String, dynamic>>> getUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      print('📋 Total users in Firestore: ${snapshot.docs.length}');
      return snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();
    } catch (e) {
      print('Error getting users: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getUser(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> updateUserRole(String uid, String newRole) async {
    await _firestore.collection('users').doc(uid).update({
      'role': newRole,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteUser(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
  }

  Future<int> getUserCount() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // ========== STUDY SESSIONS ==========

  Future<void> saveStudySession(StudySession session) async {
    await _firestore.collection('study_sessions').add(session.toMap());
    notifyListeners();
  }

  Stream<List<StudySession>> getStudySessions() {
    return _firestore
        .collection('study_sessions')
        .where('userId', isEqualTo: currentUserId)
        .orderBy('startTime', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return StudySession.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Stream<List<StudySession>> getAllStudySessions() {
    return _firestore
        .collection('study_sessions')
        .orderBy('startTime', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return StudySession.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Future<int> getTotalSessions() async {
    try {
      final snapshot = await _firestore.collection('study_sessions').get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // ========== SUBJECTS ==========

  Future<void> addSubject(String name, String description) async {
    await _firestore.collection('subjects').add({
      'name': name,
      'description': description,
      'createdAt': FieldValue.serverTimestamp(),
    });
    notifyListeners();
  }

  Stream<List<Map<String, dynamic>>> getSubjects() {
    return _firestore
        .collection('subjects')
        .orderBy('name')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();
    });
  }

  Future<int> getSubjectCount() async {
    try {
      final snapshot = await _firestore.collection('subjects').get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  Future<void> deleteSubject(String subjectId) async {
    await _firestore.collection('subjects').doc(subjectId).delete();
    notifyListeners();
  }

  Future<void> updateSubject(String subjectId, String name, String description) async {
    await _firestore.collection('subjects').doc(subjectId).update({
      'name': name,
      'description': description,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    notifyListeners();
  }

  // ========== STATISTICS ==========

  Future<Duration> getTotalStudyTime(String userId) async {
    final snapshot = await _firestore
        .collection('study_sessions')
        .where('userId', isEqualTo: userId)
        .get();

    Duration total = Duration.zero;
    for (var doc in snapshot.docs) {
      final data = doc.data();
      final durationSeconds = data['durationSeconds'] as int? ?? 0;
      total = total + Duration(seconds: durationSeconds);
    }
    return total;
  }

  Future<Map<String, dynamic>> getStudyStats(String userId) async {
    final sessions = await _firestore
        .collection('study_sessions')
        .where('userId', isEqualTo: userId)
        .get();

    int totalSessions = sessions.docs.length;
    int totalSeconds = 0;
    Map<String, int> subjectStats = {};

    for (var doc in sessions.docs) {
      final data = doc.data();
      final durationSeconds = data['durationSeconds'] as int? ?? 0;
      totalSeconds += durationSeconds;

      final subject = data['subject'] as String? ?? 'Unknown';
      subjectStats[subject] = (subjectStats[subject] ?? 0) + durationSeconds;
    }

    return {
      'totalSessions': totalSessions,
      'totalHours': Duration(seconds: totalSeconds).inHours,
      'totalMinutes': Duration(seconds: totalSeconds).inMinutes,
      'subjectStats': subjectStats,
    };
  }

  // ========== DASHBOARD STATS ==========

  Future<Map<String, dynamic>> getDashboardStats() async {
    final userCount = await getUserCount();
    final subjectCount = await getSubjectCount();
    final sessionCount = await getTotalSessions();

    final sessions = await _firestore.collection('study_sessions').get();
    int totalSeconds = 0;
    for (var doc in sessions.docs) {
      final data = doc.data();
      totalSeconds += data['durationSeconds'] as int? ?? 0;
    }

    return {
      'totalStudents': userCount,
      'totalSubjects': subjectCount,
      'totalSessions': sessionCount,
      'totalHours': (totalSeconds / 3600).floor(),
      'totalMinutes': (totalSeconds / 60).floor(),
    };
  }

  // ========== REPORTS & ANALYTICS ==========

  Future<Map<String, int>> getSubjectStats() async {
    final sessions = await _firestore.collection('study_sessions').get();
    Map<String, int> subjectStats = {};

    for (var doc in sessions.docs) {
      final data = doc.data();
      final subject = data['subject'] as String? ?? 'Unknown';
      final duration = data['durationSeconds'] as int? ?? 0;
      subjectStats[subject] = (subjectStats[subject] ?? 0) + duration;
    }

    return subjectStats;
  }

  Future<List<Map<String, dynamic>>> getRecentActivity({int limit = 10}) async {
    try {
      final snapshot = await _firestore
          .collection('study_sessions')
          .orderBy('startTime', descending: true)
          .limit(limit)
          .get();

      List<Map<String, dynamic>> activities = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final userId = data['userId'] ?? '';
        final userName = await _getUserName(userId);
        activities.add({
          'id': doc.id,
          'userName': userName,
          'subject': data['subject'] ?? 'Unknown',
          'duration': data['durationSeconds'] ?? 0,
          'time': data['startTime']?.toDate() ?? DateTime.now(),
        });
      }
      return activities;
    } catch (e) {
      return [];
    }
  }

  Future<String> _getUserName(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.get('name') ?? 'User';
      }
      return 'User';
    } catch (e) {
      return 'User';
    }
  }
}