import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../models/task_model.dart';
import '../services/firestore_service.dart';
import '../widgets/custom_button.dart';

/// Shows the full details of one task and lets an intern mark it as
/// completed.
///
/// The [TaskModel] is passed in directly from the dashboard list, so this
/// screen needs no async lookup just to display the task.
class TaskDetailScreen extends StatefulWidget {
  final TaskModel task;

  const TaskDetailScreen({super.key, required this.task});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _loading = false;

  // Local copy of the status so the UI updates the moment we save.
  late String _status = widget.task.status;

  bool get _completed => _status.toLowerCase() == 'completed';

  Future<void> _markCompleted() async {
    setState(() => _loading = true);

    try {
      await context
          .read<FirestoreService>()
          .updateTaskStatus(widget.task.id, 'Completed');

      if (!mounted) return;
      setState(() => _status = 'Completed');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task marked as completed.'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Give the checkmark animation a moment to play before going back.
      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update the task: $error'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Task Details')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Animated status chip ---
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _completed ? Colors.green.shade50 : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _completed ? Icons.check_circle : Icons.hourglass_empty,
                    size: 16,
                    color: _completed ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _status,
                    style: TextStyle(
                      color: _completed
                          ? Colors.green.shade700
                          : Colors.orange.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // --- Title ---
            Text(
              widget.task.title,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // --- Description ---
            Text(
              widget.task.description,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
            const Spacer(),

            // --- Bottom section: button OR completed banner ---
            if (!_completed)
              CustomButton(
                label: 'Mark as Completed',
                loading: _loading,
                onPressed: _markCompleted,
              )
            else
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 80,
                      color: Colors.green,
                    )
                        .animate()
                        .scale(
                          duration: 500.ms,
                          curve: Curves.easeOutBack,
                        )
                        .fadeIn(duration: 200.ms),
                    const SizedBox(height: 12),
                    Text(
                      'Nice work!',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      )
          // Entry animation for the whole detail view.
          .animate()
          .slideY(begin: 0.08, end: 0, duration: 450.ms, curve: Curves.easeOutCubic)
          .fadeIn(duration: 450.ms),
    );
  }
}
