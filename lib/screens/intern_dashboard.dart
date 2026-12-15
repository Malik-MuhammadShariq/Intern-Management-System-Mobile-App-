import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../models/task_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/animated_progress_bar.dart';
import '../widgets/custom_button.dart';
import 'task_detail_screen.dart';

/// Intern dashboard: welcome message, overall progress ring, and the list
/// of tasks assigned to the signed-in intern.
class InternDashboard extends StatefulWidget {
  const InternDashboard({super.key});

  @override
  State<InternDashboard> createState() => _InternDashboardState();
}

class _InternDashboardState extends State<InternDashboard> {
  late Future<UserModel> _userFuture;
  late Future<List<TaskModel>> _tasksFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    // AuthGate only shows this screen when a user is signed in.
    final uid = context.read<AuthService>().currentUser!.uid;
    final service = context.read<FirestoreService>();
    _userFuture = service.getUser(uid);
    _tasksFuture = service.getInternTasks(uid);
  }

  Future<void> _refresh() async {
    final uid = context.read<AuthService>().currentUser!.uid;
    final service = context.read<FirestoreService>();
    setState(() {
      _userFuture = service.getUser(uid);
      _tasksFuture = service.getInternTasks(uid);
    });
    await Future.wait([_userFuture, _tasksFuture]);
  }

  Future<void> _logout() async {
    await context.read<AuthService>().signOut();
  }

  /// Opens the task detail screen and reloads when we come back, so a
  /// status change made on that screen is reflected here immediately.
  Future<void> _openTask(TaskModel task) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TaskDetailScreen(task: task)),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: FutureBuilder<UserModel>(
        future: _userFuture,
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (userSnapshot.hasError) {
            return _MessageView(
              icon: Icons.error_outline,
              title: 'Could not load your profile',
              subtitle: 'Please check your connection and try again.',
              onRetry: _refresh,
            );
          }
          final user = userSnapshot.data!;

          return FutureBuilder<List<TaskModel>>(
            future: _tasksFuture,
            builder: (context, taskSnapshot) {
              if (taskSnapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (taskSnapshot.hasError) {
                return _MessageView(
                  icon: Icons.error_outline,
                  title: 'Could not load your tasks',
                  subtitle: 'Please check your connection and try again.',
                  onRetry: _refresh,
                );
              }

              final tasks = taskSnapshot.data ?? [];
              final completed = tasks.where((t) => t.isCompleted).length;

              // Progress is calculated from the live task list, which is
              // always more accurate than a stored number.
              final progress =
                  tasks.isEmpty ? 0.0 : (completed / tasks.length) * 100;

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _WelcomeCard(
                      name: user.name,
                      progress: progress,
                      completed: completed,
                      total: tasks.length,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'My Tasks',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (tasks.isEmpty)
                      const _MessageView(
                        icon: Icons.assignment_outlined,
                        title: 'No tasks yet',
                        subtitle: 'Tasks assigned by your admin will appear here.',
                      )
                    else
                      ...List.generate(tasks.length, (index) {
                        final task = tasks[index];
                        return _TaskTile(
                          task: task,
                          onTap: () => _openTask(task),
                        )
                            .animate()
                            .fadeIn(duration: 350.ms, delay: (index * 40).ms)
                            .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: 350.ms,
                              delay: (index * 40).ms,
                            );
                      }),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// The card at the top with the welcome message and progress ring.
class _WelcomeCard extends StatelessWidget {
  final String name;
  final double progress;
  final int completed;
  final int total;

  const _WelcomeCard({
    required this.name,
    required this.progress,
    required this.completed,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Welcome, $name!',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Here is your overall progress',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            AnimatedProgressBar(percentage: progress),
            const SizedBox(height: 16),
            Text(
              '$completed of $total tasks completed',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 500.ms)
        .slideY(begin: 0.1, end: 0, duration: 500.ms, curve: Curves.easeOutCubic);
  }
}

/// A single task row, with an animated status chip.
class _TaskTile extends StatelessWidget {
  final TaskModel task;
  final VoidCallback onTap;

  const _TaskTile({required this.task, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final completed = task.isCompleted;
    final theme = Theme.of(context);

    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          completed ? Icons.check_circle : Icons.assignment,
          color: completed ? Colors.green : theme.colorScheme.primary,
        ),
        title: Text(
          task.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          task.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: AnimatedContainer(
          // Color animates smoothly when the status changes.
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: completed ? Colors.green.shade50 : Colors.orange.shade50,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            task.status,
            style: TextStyle(
              color: completed ? Colors.green.shade700 : Colors.orange.shade700,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Simple centered message used for empty and error states.
class _MessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  const _MessageView({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              CustomButton(label: 'Retry', onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}
