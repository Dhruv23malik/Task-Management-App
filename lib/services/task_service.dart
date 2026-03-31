import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';

class TaskService {
  static const String boxName = 'tasks_box';

  static Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(TaskAdapter());
    await Hive.openBox<Task>(boxName);
  }

  Box<Task> get _box => Hive.box<Task>(boxName);

  List<Task> getAllTasks() {
    return _box.values.toList();
  }

  Future<void> addTask(Task task) async {
    await Future.delayed(const Duration(seconds: 2)); // Simulated delay
    await _box.put(task.id, task);
  }

  Future<void> updateTask(Task task) async {
    await Future.delayed(const Duration(seconds: 2)); // Simulated delay
    await _box.put(task.id, task);
  }

  Future<void> deleteTask(String id) async {
    await _box.delete(id);
  }

  Task? getTaskById(String id) {
    return _box.get(id);
  }
}
