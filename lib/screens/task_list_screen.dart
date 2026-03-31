import 'dart:async';
import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/task_service.dart';
import 'add_edit_task_screen.dart';
import '../widgets/task_list_tile.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TaskService _taskService = TaskService();

  String _searchQuery = '';
  String _filterStatus = 'All';
  final List<String> _statusOptions = ['All', 'To-Do', 'In Progress', 'Done'];

  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  List<Task> get _filteredTasks {
    final tasks = _taskService.getAllTasks();
    return tasks.where((task) {
      final matchesSearch = task.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesStatus = _filterStatus == 'All' || task.status == _filterStatus;
      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _navigateToAddEdit({Task? task}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditTaskScreen(existingTask: task),
      ),
    );
    setState(() {}); // Refresh list
  }

  bool _isTaskBlocked(Task task) {
    if (task.blockedBy == null || task.blockedBy!.isEmpty) return false;
    final blockingTask = _taskService.getTaskById(task.blockedBy!);
    if (blockingTask == null) return false;
    return blockingTask.status != 'Done';
  }

  Future<void> _toggleTaskStatus(Task task) async {
    // Quick status loop: To-Do -> In Progress -> Done -> To-Do
    String newStatus;
    if (task.status == 'To-Do') {
      newStatus = 'In Progress';
    } else if (task.status == 'In Progress') {
      newStatus = 'Done';
    } else {
      newStatus = 'To-Do';
    }

    if (_isTaskBlocked(task) && task.status == 'To-Do') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot start a blocked task until dependency is Done.')),
      );
      return;
    }

    final updatedTask = task.copyWith(status: newStatus);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    await _taskService.updateTask(updatedTask);

    if (mounted) {
      Navigator.pop(context);
      setState(() {});
    }
  }

  Future<void> _deleteTask(Task task) async {
    await _taskService.deleteTask(task.id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _filteredTasks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _filterStatus,
              icon: const Icon(Icons.filter_list, color: Colors.black87),
              items: _statusOptions.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newValue) {
                if (newValue != null) {
                  setState(() => _filterStatus = newValue);
                }
              },
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search tasks...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (value) {
                if (_debounce?.isActive ?? false) _debounce!.cancel();
                _debounce = Timer(const Duration(milliseconds: 300), () {
                  if (mounted) {
                    setState(() => _searchQuery = value);
                  }
                });
              },
            ),
          ),
          Expanded(
            child: tasks.isEmpty
                ? const Center(child: Text('No tasks found.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      final isBlocked = _isTaskBlocked(task);
                      return TaskListTile(
                        task: task,
                        isBlocked: isBlocked,
                        onTap: () => _navigateToAddEdit(task: task),
                        onToggleStatus: () => _toggleTaskStatus(task),
                        onDelete: () => _deleteTask(task),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddEdit(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
