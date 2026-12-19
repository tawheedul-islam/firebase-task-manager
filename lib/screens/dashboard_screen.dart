
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/auth_service.dart';
import '../services/task_service.dart';
import 'login_screen.dart';
import 'add_task_screen.dart';
import 'task_details_screen.dart';

const Color primaryColor = Color(0xFF5B5FEF);
const Color backgroundColor = Color(0xFFF7F8FC);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TaskService _taskService = TaskService();
  final AuthService _authService = AuthService();

  final TextEditingController _searchController =
  TextEditingController();

  String _selectedFilter = 'All';

  String _formatDateTime(DateTime dateTime) {
    final date =
        '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.year}';

    final hour = dateTime.hour % 12 == 0
        ? 12
        : dateTime.hour % 12;

    final minute = dateTime.minute.toString().padLeft(2, '0');

    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$date  $hour:$minute $period';
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'High':
        return Colors.red;
      case 'Low':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  Future<void> _showTaskDialog(
      BuildContext context, {
        String? taskId,
        String title = '',
        String description = '',
        DateTime? dueDate,
        String priority = 'Medium',
      }) async {
    final titleController = TextEditingController(text: title);
    final descriptionController =
    TextEditingController(text: description);

    DateTime? selectedDueDateTime = dueDate;
    String selectedPriority =
    ['High', 'Medium', 'Low'].contains(priority)
        ? priority
        : 'Medium';

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickDueDateTime() async {
              final now = DateTime.now();

              final initialDate =
              selectedDueDateTime != null &&
                  selectedDueDateTime!.isAfter(now)
                  ? selectedDueDateTime!
                  : now;

              final pickedDate = await showDatePicker(
                context: dialogContext,
                initialDate: initialDate,
                firstDate: DateTime(
                  now.year,
                  now.month,
                  now.day,
                ),
                lastDate: DateTime(now.year + 10),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: primaryColor,
                      ),
                    ),
                    child: child!,
                  );
                },
              );

              if (pickedDate == null ||
                  !dialogContext.mounted) {
                return;
              }

              final pickedTime = await showTimePicker(
                context: dialogContext,
                initialTime: selectedDueDateTime != null
                    ? TimeOfDay.fromDateTime(
                  selectedDueDateTime!,
                )
                    : TimeOfDay.fromDateTime(
                  now.add(const Duration(hours: 1)),
                ),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: primaryColor,
                      ),
                    ),
                    child: child!,
                  );
                },
              );

              if (pickedTime == null ||
                  !dialogContext.mounted) {
                return;
              }

              final newDateTime = DateTime(
                pickedDate.year,
                pickedDate.month,
                pickedDate.day,
                pickedTime.hour,
                pickedTime.minute,
              );

              if (!newDateTime.isAfter(DateTime.now())) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Please select a future date and time.',
                    ),
                  ),
                );
                return;
              }

              setDialogState(() {
                selectedDueDateTime = newDateTime;
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                taskId == null ? 'Add New Task' : 'Edit Task',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      textCapitalization:
                      TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Task Title',
                        prefixIcon: Icon(Icons.task_alt),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        prefixIcon: Icon(Icons.notes),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Priority Selection
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Task Priority',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedPriority,
                          isExpanded: true,
                          items: ['High', 'Medium', 'Low'].map(
                                (value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.flag_rounded,
                                      color: _priorityColor(value),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(value),
                                  ],
                                ),
                              );
                            },
                          ).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() {
                                selectedPriority = value;
                              });
                            }
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Due Date & Reminder',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.notifications_active_outlined,
                                color: primaryColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  selectedDueDateTime == null
                                      ? 'No deadline selected'
                                      : _formatDateTime(
                                    selectedDueDateTime!,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: pickDueDateTime,
                              icon: const Icon(
                                Icons.calendar_month,
                              ),
                              label: const Text(
                                'Change Date & Time',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: primaryColor,
                              ),
                            ),
                          ),

                          if (selectedDueDateTime != null)
                            SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: () {
                                  setDialogState(() {
                                    selectedDueDateTime = null;
                                  });
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Remove Deadline',
                                  style: TextStyle(
                                    color: Colors.red,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (titleController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(dialogContext)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Task title is required',
                          ),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save Task'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      try {
        if (taskId == null) {
          await _taskService.addTask(
            title: titleController.text.trim(),
            description: descriptionController.text.trim(),
            dueDate: selectedDueDateTime,
            priority: selectedPriority,
          );
        } else {
          await _taskService.updateTask(
            taskId: taskId,
            title: titleController.text.trim(),
            description: descriptionController.text.trim(),
            dueDate: selectedDueDateTime,
            priority: selectedPriority,
          );
        }

        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              taskId == null
                  ? 'Task added successfully!'
                  : 'Task updated successfully!',
            ),
          ),
        );
      } catch (e) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }

    titleController.dispose();
    descriptionController.dispose();
  }

  Future<void> _deleteTask(
      BuildContext context,
      String taskId,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Delete Task?'),
        content: const Text(
          'Are you sure you want to delete this task?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _taskService.deleteTask(taskId);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task deleted!')),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  Future<void> _toggleTask(
      BuildContext context,
      String taskId,
      bool isCompleted,
      ) async {
    try {
      await _taskService.toggleTask(
        taskId: taskId,
        isCompleted: isCompleted,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.logout,
              color: primaryColor,
            ),
            SizedBox(width: 10),
            Text('Logout?'),
          ],
        ),
        content: const Text(
          'Are you sure you want to log out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    // Cancel করলে logout হবে না
    if (confirm != true) return;

    try {
      await _authService.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildSummaryCard(
      String label,
      int count,
      IconData icon,
      Color color,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 10,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 9),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilter(String label) {
    final selected = _selectedFilter == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected ? primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black54,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final task = document.data();

    final title = task['title']?.toString() ?? '';
    final description = task['description']?.toString() ?? '';
    final isCompleted = task['isCompleted'] == true;

    final priority = ['High', 'Medium', 'Low'].contains(
      task['priority'],
    )
        ? task['priority'] as String
        : 'Medium';

    final dueDateValue = task['dueDate'];

    final DateTime? dueDate = dueDateValue is Timestamp
        ? dueDateValue.toDate()
        : null;

    final isOverdue = !isCompleted &&
        dueDate != null &&
        dueDate.isBefore(DateTime.now());

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TaskDetailsScreen(
              title: title,
              description: description,
              isCompleted: isCompleted,
              priority: priority,
              dueDate: dueDate,

              onToggle: (newStatus) async {
                await _taskService.toggleTask(
                  taskId: document.id,
                  isCompleted: !newStatus,
                );
              },

              onUpdate: ({
                required String title,
                required String description,
                required String priority,
                DateTime? dueDate,
              }) async {
                await _taskService.updateTask(
                  taskId: document.id,
                  title: title,
                  description: description,
                  priority: priority,
                  dueDate: dueDate,
                );
              },
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Checkbox(
              value: isCompleted,
              activeColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              onChanged: (_) {
                _toggleTask(
                  context,
                  document.id,
                  isCompleted,
                );
              },
            ),

            const SizedBox(width: 5),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                      color: isCompleted
                          ? Colors.grey
                          : const Color(0xFF25253A),
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    description.isEmpty
                        ? 'No description'
                        : description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),

                  if (dueDate != null) ...[
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: isOverdue
                              ? Colors.red
                              : Colors.blueGrey,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _formatDateTime(dueDate),
                            style: TextStyle(
                              fontSize: 11,
                              color: isOverdue
                                  ? Colors.red
                                  : Colors.blueGrey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 9),

                  Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    children: [
                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? Colors.green.withValues(alpha: 0.1)
                              : primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isCompleted ? 'Completed' : 'Pending',
                          style: TextStyle(
                            color: isCompleted
                                ? Colors.green
                                : primaryColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      // Priority Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _priorityColor(priority)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$priority Priority',
                          style: TextStyle(
                            color: _priorityColor(priority),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      if (isOverdue)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Overdue',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert,
                color: Colors.grey,
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  _showTaskDialog(
                    context,
                    taskId: document.id,
                    title: title,
                    description: description,
                    dueDate: dueDate,
                    priority: priority,
                  );
                } else if (value == 'delete') {
                  _deleteTask(context, document.id);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 18),
                      SizedBox(width: 10),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Text('Delete'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        title: const Text(
          'Task Manager',
          style: TextStyle(
            color: Color(0xFF25253A),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(
              Icons.logout,
              color: primaryColor,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _taskService.getTasks(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          final total = documents.length;

          final completed = documents.where(
                (doc) => doc.data()['isCompleted'] == true,
          ).length;

          final pending = total - completed;

          final query = _searchController.text.toLowerCase();

          final filteredDocuments = documents.where((doc) {
            final data = doc.data();

            final title =
            (data['title'] ?? '').toString().toLowerCase();

            final description =
            (data['description'] ?? '').toString().toLowerCase();

            final isCompleted = data['isCompleted'] == true;

            final matchesSearch =
                title.contains(query) ||
                    description.contains(query);

            final matchesFilter =
                _selectedFilter == 'All' ||
                    (_selectedFilter == 'Pending' && !isCompleted) ||
                    (_selectedFilter == 'Completed' && isCompleted);

            return matchesSearch && matchesFilter;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
            children: [
              const Text(
                'Hello there! 👋',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF25253A),
                ),
              ),

              const SizedBox(height: 7),

              Text(
                user?.email ?? 'Welcome back!',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Your Overview',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 13),

              Row(
                children: [
                  _buildSummaryCard(
                    'Total',
                    total,
                    Icons.list_alt,
                    primaryColor,
                  ),
                  const SizedBox(width: 10),
                  _buildSummaryCard(
                    'Pending',
                    pending,
                    Icons.pending_actions,
                    Colors.orange,
                  ),
                  const SizedBox(width: 10),
                  _buildSummaryCard(
                    'Completed',
                    completed,
                    Icons.check_circle_outline,
                    Colors.green,
                  ),
                ],
              ),

              const SizedBox(height: 26),

              const Text(
                'My Tasks',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 13),

              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search your tasks...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: primaryColor,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilter('All'),
                    const SizedBox(width: 8),
                    _buildFilter('Pending'),
                    const SizedBox(width: 8),
                    _buildFilter('Completed'),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              if (filteredDocuments.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 45),
                  child: Column(
                    children: [
                      Icon(
                        Icons.task_alt,
                        size: 55,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        documents.isEmpty
                            ? 'No tasks yet!'
                            : 'No matching tasks found.',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Add a task and stay productive.',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...filteredDocuments.map(
                      (document) => _buildTaskCard(
                    context,
                    document,
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddTaskScreen(),
            ),
          );
        },
        backgroundColor: primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Task',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
