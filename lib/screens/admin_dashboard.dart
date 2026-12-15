import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/task_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/custom_button.dart';

/// The signed-in admin's data, loaded in one shot:
/// their profile, every intern, and every task.
typedef AdminData = ({
  UserModel admin,
  List<UserModel> interns,
  List<TaskModel> tasks,
});

/// Admin dashboard.
///
/// Shows a summary (interns / tasks / completion), the full list of interns
/// with per-intern progress, and lets the admin create interns and assign
/// tasks. All data comes from [FirestoreService].
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late Future<AdminData> _dataFuture;

  @override
  void initState() {
    super.initState();
    _dataFuture = _fetchData();
  }

  /// Loads everything the dashboard needs in parallel.
  Future<AdminData> _fetchData() {
    // AuthGate only shows this screen when a user is signed in.
    final uid = context.read<AuthService>().currentUser!.uid;
    final service = context.read<FirestoreService>();

    return () async {
      final admin = await service.getUser(uid);
      final interns = await service.getInterns();
      final tasks = await service.getAllTasks();
      return (admin: admin, interns: interns, tasks: tasks);
    }();
  }

  /// Re-reads everything from Firestore (pull-to-refresh and after edits).
  Future<void> _refresh() async {
    final future = _fetchData();
    setState(() => _dataFuture = future);
    await future;
  }

  Future<void> _logout() async {
    await context.read<AuthService>().signOut();
    // AuthGate listens to the auth stream and returns to the login screen.
  }

  /// Percentage of [intern]'s assigned tasks that are completed.
  double _progressFor(UserModel intern, List<TaskModel> tasks) {
    final mine = tasks.where((t) => t.assignedToUserId == intern.id).toList();
    if (mine.isEmpty) return 0;
    final done = mine.where((t) => t.isCompleted).length;
    return (done / mine.length) * 100;
  }

  // -------------------------------------------------------------------------
  // Add Intern bottom sheet
  // -------------------------------------------------------------------------

  Future<void> _openAddInternSheet() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscure = true;
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          // Keeps the sheet above the on-screen keyboard.
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: StatefulBuilder(
              builder: (sheetContext, setSheetState) {
                return SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHandle(),
                        const SizedBox(height: 12),
                        Text(
                          'Add New Intern',
                          style: Theme.of(sheetContext)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 20),

                        // --- Full name ---
                        TextFormField(
                          controller: nameController,
                          enabled: !submitting,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                                  ? 'Full name is required'
                                  : null,
                        ),
                        const SizedBox(height: 14),

                        // --- Email ---
                        TextFormField(
                          controller: emailController,
                          enabled: !submitting,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email is required';
                            }
                            if (!value.contains('@')) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // --- Password (with show/hide) ---
                        TextFormField(
                          controller: passwordController,
                          enabled: !submitting,
                          obscureText: obscure,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                obscure
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                              onPressed: () =>
                                  setSheetState(() => obscure = !obscure),
                            ),
                          ),
                          validator: (value) =>
                              (value == null || value.length < 6)
                                  ? 'At least 6 characters'
                                  : null,
                        ),
                        const SizedBox(height: 22),

                        // --- Actions ---
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: submitting
                                    ? null
                                    : () => Navigator.of(sheetContext).pop(),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: CustomButton(
                                label: 'Add Intern',
                                loading: submitting,
                                onPressed: () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setSheetState(() => submitting = true);
                                  try {
                                    await context
                                        .read<FirestoreService>()
                                        .addIntern(
                                          nameController.text.trim(),
                                          emailController.text.trim(),
                                          passwordController.text,
                                        );
                                    if (sheetContext.mounted) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content:
                                            Text('Intern added successfully'),
                                        backgroundColor: Colors.green,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    await _refresh();
                                  } catch (error) {
                                    setSheetState(() => submitting = false);
                                    if (sheetContext.mounted) {
                                      ScaffoldMessenger.of(sheetContext)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(_shortError(error)),
                                          backgroundColor: Colors.redAccent,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );

    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
  }

  // -------------------------------------------------------------------------
  // Assign Task bottom sheet
  // -------------------------------------------------------------------------

  Future<void> _openAssignTaskSheet(UserModel intern) async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: StatefulBuilder(
              builder: (sheetContext, setSheetState) {
                return SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHandle(),
                        const SizedBox(height: 12),
                        Text(
                          'Assign Task to ${intern.name}',
                          style: Theme.of(sheetContext)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 20),

                        // --- Title ---
                        TextFormField(
                          controller: titleController,
                          enabled: !submitting,
                          decoration: const InputDecoration(
                            labelText: 'Task Title',
                            prefixIcon: Icon(Icons.title),
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                                  ? 'Title is required'
                                  : null,
                        ),
                        const SizedBox(height: 14),

                        // --- Description (multiline) ---
                        TextFormField(
                          controller: descriptionController,
                          enabled: !submitting,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Task Description',
                            alignLabelWithHint: true,
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                                  ? 'Description is required'
                                  : null,
                        ),
                        const SizedBox(height: 22),

                        // --- Actions ---
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: submitting
                                    ? null
                                    : () => Navigator.of(sheetContext).pop(),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: CustomButton(
                                label: 'Assign Task',
                                loading: submitting,
                                onPressed: () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setSheetState(() => submitting = true);
                                  try {
                                    await context
                                        .read<FirestoreService>()
                                        .assignTask(
                                          titleController.text.trim(),
                                          descriptionController.text.trim(),
                                          intern.id,
                                        );
                                    if (sheetContext.mounted) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Task assigned to ${intern.name}'),
                                        backgroundColor: Colors.green,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    await _refresh();
                                  } catch (error) {
                                    setSheetState(() => submitting = false);
                                    if (sheetContext.mounted) {
                                      ScaffoldMessenger.of(sheetContext)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(_shortError(error)),
                                          backgroundColor: Colors.redAccent,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
  }

  /// The little drag handle at the top of a bottom sheet.
  Widget _buildHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  /// Firebase exceptions print as "FirebaseException(code, message)".
  /// This returns just the readable message.
  String _shortError(Object error) {
    final text = error.toString();
    final start = text.indexOf(', ');
    final end = text.lastIndexOf(')');
    if (start != -1 && end > start) return text.substring(start + 2, end);
    return text;
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      // The "+" button that creates a new intern. Scales in on load.
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddInternSheet,
        tooltip: 'Add Intern',
        child: const Icon(Icons.add),
      )
          .animate()
          .scale(
            begin: const Offset(0.4, 0.4),
            end: const Offset(1, 1),
            duration: 450.ms,
            curve: Curves.easeOutBack,
          )
          .fadeIn(duration: 300.ms),
      body: FutureBuilder<AdminData>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _MessageView(
              icon: Icons.error_outline,
              title: 'Could not load the dashboard',
              subtitle: 'Please check your connection and try again.',
              onRetry: _refresh,
            );
          }

          final data = snapshot.data!;
          final interns = data.interns;
          final tasks = data.tasks;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                // --- Summary card ---
                _SummaryCard(
                  adminName: data.admin.name,
                  interns: interns,
                  tasks: tasks,
                ),
                const SizedBox(height: 24),

                // --- Section header ---
                Text(
                  'All Interns',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                if (interns.isEmpty)
                  const _EmptyInterns()
                else
                  // Staggered entrance: each card starts 100ms after the last.
                  ...List.generate(interns.length, (index) {
                    final intern = interns[index];
                    return _InternCard(
                      intern: intern,
                      progress: _progressFor(intern, tasks),
                      onAssign: () => _openAssignTaskSheet(intern),
                    )
                        .animate()
                        .slideY(
                          begin: 0.15,
                          end: 0,
                          duration: 400.ms,
                          delay: (index * 100).ms,
                          curve: Curves.easeOutCubic,
                        )
                        .fadeIn(
                          duration: 400.ms,
                          delay: (index * 100).ms,
                        );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The top card: welcome message plus animated summary stats.
class _SummaryCard extends StatelessWidget {
  final String adminName;
  final List<UserModel> interns;
  final List<TaskModel> tasks;

  const _SummaryCard({
    required this.adminName,
    required this.interns,
    required this.tasks,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final totalTasks = tasks.length;
    final completedTasks = tasks.where((t) => t.isCompleted).length;
    final completion =
        totalTasks == 0 ? 0.0 : (completedTasks / totalTasks) * 100;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome, $adminName!',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Here is what is happening across your team.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Interns',
                    value: interns.length,
                    icon: Icons.people_outline,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    label: 'Tasks',
                    value: totalTasks,
                    icon: Icons.assignment_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CompletionTile(percent: completion),
                ),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 500.ms)
        .slideY(begin: 0.08, end: 0, duration: 500.ms, curve: Curves.easeOutCubic);
  }
}

/// One of the small animated number tiles in the summary card.
class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1FB),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 6),
          // Counts up from 0 to the real value.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: 800.ms,
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              '${v.round()}',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

/// The third summary tile: overall completion percentage.
class _CompletionTile extends StatelessWidget {
  final double percent;

  const _CompletionTile({required this.percent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5EE),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_outline, size: 20, color: Colors.green),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: percent),
            duration: 800.ms,
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              '${v.round()}%',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Completion',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

/// A single intern row: avatar, name, email, progress ring, Assign button.
class _InternCard extends StatelessWidget {
  final UserModel intern;
  final double progress;
  final VoidCallback onAssign;

  const _InternCard({
    required this.intern,
    required this.progress,
    required this.onAssign,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = intern.name.isNotEmpty ? intern.name[0].toUpperCase() : '?';
    final clamped = progress.clamp(0.0, 100.0);

    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primary,
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    intern.name,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    intern.email,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          value: clamped / 100,
                          strokeWidth: 3,
                          backgroundColor: Colors.grey.shade300,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            clamped >= 100
                                ? Colors.green
                                : theme.colorScheme.primary,
                          ),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${clamped.round()}%',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onAssign,
              icon: const Icon(Icons.add_task, size: 16),
              label: const Text('Assign Task'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Friendly empty state shown when there are no interns yet.
class _EmptyInterns extends StatelessWidget {
  const _EmptyInterns();

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        child: Column(
          children: [
            Icon(Icons.person_add_alt_1, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'No interns yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Tap + to add one',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple centered message used for error states.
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
