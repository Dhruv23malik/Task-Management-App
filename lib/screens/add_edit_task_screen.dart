import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../services/task_service.dart';

class AddEditTaskScreen extends StatefulWidget {
  final Task? existingTask;

  const AddEditTaskScreen({super.key, this.existingTask});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  DateTime? _selectedDate;
  String _selectedStatus = 'To-Do';
  String? _selectedBlockedBy;

  bool _isLoading = false;
  final TaskService _taskService = TaskService();

  List<Task> _availableBlockingTasks = [];

  @override
  void initState() {
    super.initState();
    _loadAvailableBlockingTasks();

    if (widget.existingTask != null) {
      final task = widget.existingTask!;
      _titleController.text = task.title;
      _descriptionController.text = task.description;
      _selectedDate = task.dueDate;
      _selectedStatus = task.status;
      
      if (task.blockedBy != null && _availableBlockingTasks.any((t) => t.id == task.blockedBy)) {
        _selectedBlockedBy = task.blockedBy;
      }
    } else {
      _loadDraft();
    }
  }

  void _loadAvailableBlockingTasks() {
    final allTasks = _taskService.getAllTasks();
    if (widget.existingTask != null) {
      _availableBlockingTasks = allTasks.where((t) => t.id != widget.existingTask!.id).toList();
    } else {
      _availableBlockingTasks = allTasks;
    }
  }

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _titleController.text = prefs.getString('draft_title') ?? '';
      _descriptionController.text = prefs.getString('draft_desc') ?? '';
      _selectedStatus = prefs.getString('draft_status') ?? 'To-Do';
    });
  }

  Future<void> _saveDraft() async {
    if (widget.existingTask == null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('draft_title', _titleController.text);
      await prefs.setString('draft_desc', _descriptionController.text);
      await prefs.setString('draft_status', _selectedStatus);
    }
  }

  Future<void> _clearDraft() async {
    if (widget.existingTask == null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('draft_title');
      await prefs.remove('draft_desc');
      await prefs.remove('draft_status');
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _saveDraft();
    }
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final isNewTask = widget.existingTask == null;
    final task = Task(
      id: isNewTask ? const Uuid().v4() : widget.existingTask!.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dueDate: _selectedDate,
      status: _selectedStatus,
      blockedBy: _selectedBlockedBy,
    );

    if (isNewTask) {
      await _taskService.addTask(task);
      await _clearDraft();
    } else {
      await _taskService.updateTask(task);
    }

    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingTask == null ? 'Add Task' : 'Edit Task'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          onChanged: _saveDraft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                enabled: !_isLoading,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                enabled: !_isLoading,
              ),
              const SizedBox(height: 16),
              
              DropdownButtonFormField<String>(
                value: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: ['To-Do', 'In Progress', 'Done']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: _isLoading ? null : (val) {
                  setState(() => _selectedStatus = val!);
                  _saveDraft();
                },
              ),
              const SizedBox(height: 16),

              InkWell(
                onTap: _isLoading ? null : _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Due Date',
                    border: OutlineInputBorder(),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_selectedDate == null 
                          ? 'Not set' 
                          : DateFormat.yMMMd().format(_selectedDate!)),
                      const Icon(Icons.calendar_today, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              DropdownButtonFormField<String?>(
                value: _selectedBlockedBy,
                decoration: const InputDecoration(
                  labelText: 'Blocked By (Optional)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('None')),
                  ..._availableBlockingTasks.map((t) => 
                     DropdownMenuItem<String?>(value: t.id, child: Text(t.title))
                  ),
                ],
                onChanged: _isLoading ? null : (val) {
                  setState(() => _selectedBlockedBy = val);
                  _saveDraft();
                },
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isLoading ? null : _saveTask,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading 
                    ? const SizedBox(
                        height: 20, width: 20, 
                        child: CircularProgressIndicator(strokeWidth: 2)
                      )
                    : const Text('Save Task', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
