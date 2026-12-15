import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/task_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';

/// Handles all reads/writes to Cloud Firestore.
///
/// The UI calls these methods and stays completely unaware of how the
/// data is stored. Errors are allowed to bubble up to the UI, which shows
/// a friendly message to the user.
class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService;

  FirestoreService(this._authService);

  // ---------------------------------------------------------------------------
  // Users
  // ---------------------------------------------------------------------------

  /// Returns the role (`'admin'` or `'intern'`) of the given user.
  ///
  /// Used right after login to decide which dashboard to open.
  Future<String> getUserRole(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();

    if (!doc.exists) return 'intern'; // safe default

    final data = doc.data();
    return (data?['role'] as String?) ?? 'intern';
  }

  /// Returns the full profile of a user.
  ///
  /// Used by the intern dashboard to show the user's name.
  Future<UserModel> getUser(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();

    if (!doc.exists) {
      throw Exception('Profile not found.');
    }

    return UserModel.fromJson(doc.data()!);
  }

  /// Returns every user whose role is `'intern'`.
  ///
  /// Needed by the admin dashboard so it can show the list of interns.
  Future<List<UserModel>> getInterns() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'intern')
        .get();

    return snapshot.docs
        .map((doc) => UserModel.fromJson(doc.data()))
        .toList();
  }

  /// Creates a new intern: a Firebase Auth account **and** a profile
  /// document in the `users` collection with `role: 'intern'`.
  ///
  /// The actual account creation lives in [AuthService.signUp]; this method
  /// is the admin-facing wrapper that fixes the role to `'intern'`.
  Future<void> addIntern(String name, String email, String password) async {
    await _authService.signUp(email, password, name, 'intern');
  }

  // ---------------------------------------------------------------------------
  // Tasks
  // ---------------------------------------------------------------------------

  /// Returns all tasks assigned to a specific intern.
  Future<List<TaskModel>> getInternTasks(String userId) async {
    final snapshot = await _firestore
        .collection('tasks')
        .where('assignedToUserId', isEqualTo: userId)
        .get();

    return snapshot.docs
        .map((doc) => TaskModel.fromJson(doc.data()))
        .toList();
  }

  /// Returns every task in the system.
  ///
  /// Used by the admin dashboard to show total-task stats and to calculate
  /// each intern's progress in a single read.
  Future<List<TaskModel>> getAllTasks() async {
    final snapshot = await _firestore.collection('tasks').get();

    return snapshot.docs
        .map((doc) => TaskModel.fromJson(doc.data()))
        .toList();
  }

  /// Creates a new task assigned to [assignedToUserId].
  ///
  /// The task starts life as `'Pending'`. We generate the document id
  /// ourselves and store it inside the document too, so the `id` field in
  /// [TaskModel] always matches the Firestore document id.
  Future<void> assignTask(
    String title,
    String description,
    String assignedToUserId,
  ) async {
    final taskRef = _firestore.collection('tasks').doc(); // auto-generated id

    await taskRef.set({
      'id': taskRef.id,
      'title': title.trim(),
      'description': description.trim(),
      'status': 'Pending',
      'assignedToUserId': assignedToUserId,
    });
  }

  /// Updates only the `status` field of a task (e.g. to `'Completed'`).
  Future<void> updateTaskStatus(String taskId, String newStatus) async {
    await _firestore
        .collection('tasks')
        .doc(taskId)
        .update({'status': newStatus});
  }
}
