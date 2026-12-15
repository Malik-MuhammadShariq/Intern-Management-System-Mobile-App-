/// Represents a task that an admin assigns to an intern.
///
/// Like [UserModel], this is a plain data class with no Firebase imports.
class TaskModel {
  final String id;
  final String title;
  final String description;

  /// Either 'Pending' or 'Completed'.
  final String status;

  /// The uid of the intern this task is assigned to.
  final String assignedToUserId;

  const TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.assignedToUserId,
  });

  /// Builds a [TaskModel] from a Firestore document's data map.
  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'Pending',
      assignedToUserId: json['assignedToUserId'] as String? ?? '',
    );
  }

  /// Converts this model into a map that can be written to Firestore.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'status': status,
      'assignedToUserId': assignedToUserId,
    };
  }

  /// Convenience getter so the UI can check completion without
  /// remembering the exact status string.
  bool get isCompleted => status.toLowerCase() == 'completed';

  /// Creates a copy of this task with only the given fields replaced.
  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    String? status,
    String? assignedToUserId,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      assignedToUserId: assignedToUserId ?? this.assignedToUserId,
    );
  }
}
