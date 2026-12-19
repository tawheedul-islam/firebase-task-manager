
import 'package:flutter/material.dart';

class TaskDetailsScreen extends StatefulWidget {
  final String title;
  final String description;
  final bool isCompleted;
  final Future<void> Function(bool newStatus) onToggle;

  const TaskDetailsScreen({
    super.key,
    required this.title,
    required this.description,
    required this.isCompleted,
    required this.onToggle,
  });

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  static const Color primaryColor = Color(0xFF5B5FEF);

  late bool _isCompleted;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.isCompleted;
  }

  Future<void> _changeStatus(bool newStatus) async {
    if (_isUpdating) return;

    final oldStatus = _isCompleted;

    // Instant UI update
    setState(() {
      _isCompleted = newStatus;
      _isUpdating = true;
    });

    try {
      await widget.onToggle(newStatus);
    } catch (e) {
      if (!mounted) return;

      // Restore previous status if Firebase update fails
      setState(() {
        _isCompleted = oldStatus;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update status: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8FC),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Task Details',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  color: primaryColor,
                  size: 34,
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Task Title',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),

              const SizedBox(height: 8),

              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF252545),
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'Description',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),

              const SizedBox(height: 10),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  widget.description.isEmpty
                      ? 'No description provided.'
                      : widget.description,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: Color(0xFF44445A),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Task Status',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isCompleted
                          ? Icons.check_circle
                          : Icons.pending_actions,
                      color: _isCompleted ? Colors.green : Colors.orange,
                      size: 25,
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: Text(
                        _isCompleted ? 'Completed' : 'Pending',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    Switch(
                      value: _isCompleted,
                      activeThumbColor: primaryColor,
                      onChanged: _isUpdating ? null : _changeStatus,
                    ),
                  ],
                ),
              ),

              if (_isUpdating)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Saving status...',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
