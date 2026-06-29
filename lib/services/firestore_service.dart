import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class Task {
  final String id;
  final String title;
  final String description;
  final Timestamp? createdAt;

  Task({
    required this.id,
    required this.title,
    required this.description,
    this.createdAt,
  });

  factory Task.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final task = Task(
      id: doc.id,
      title: (data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      createdAt: data['createdAt'] is Timestamp ? data['createdAt'] : null,
    );
    // Debug print — shows in VS Code's "Debug Console" tab while app runs
    debugPrint('Loaded task: id=${task.id}, title="${task.title}", desc="${task.description}"');
    return task;
  }
}

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference _taskCollection(String userId) {
    return _db.collection('users').doc(userId).collection('tasks');
  }

  Future<void> addTask(String userId, String title, String description) async {
    await _taskCollection(userId).add({
      'title': title,
      'description': description,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Task>> getTasks(String userId) {
    return _taskCollection(userId).snapshots().map((snapshot) {
      debugPrint('Firestore snapshot received: ${snapshot.docs.length} doc(s)');
      final tasks =
          snapshot.docs.map((doc) => Task.fromFirestore(doc)).toList();

      tasks.sort((a, b) {
        final aTime = a.createdAt?.toDate();
        final bTime = b.createdAt?.toDate();
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });

      return tasks;
    });
  }

  Future<void> updateTask(
      String userId, String taskId, String title, String description) async {
    await _taskCollection(userId).doc(taskId).update({
      'title': title,
      'description': description,
    });
  }

  Future<void> deleteTask(String userId, String taskId) async {
    await _taskCollection(userId).doc(taskId).delete();
  }
}