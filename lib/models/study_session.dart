import 'package:cloud_firestore/cloud_firestore.dart';

class StudySession {
  final String id;
  final String userId;
  final String subject;
  final Duration duration;
  final DateTime startTime;
  final DateTime endTime;

  StudySession({
    required this.id,
    required this.userId,
    required this.subject,
    required this.duration,
    required this.startTime,
    required this.endTime,
  });

  factory StudySession.fromMap(Map<String, dynamic> map, String id) {
    return StudySession(
      id: id,
      userId: map['userId'] ?? '',
      subject: map['subject'] ?? '',
      duration: Duration(seconds: map['durationSeconds'] ?? 0),
      startTime: (map['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (map['endTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'durationSeconds': duration.inSeconds,
      'startTime': startTime,
      'endTime': endTime,
    };
  }
}