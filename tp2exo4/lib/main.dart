import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const TaskApp());
}

class Task {
  Task(this.title, {this.isCompleted = false});

  final String title;
  bool isCompleted;
}

class TaskApp extends StatelessWidget {
  const TaskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tasks',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 74, 146, 110)),
        scaffoldBackgroundColor: const Color.fromARGB(255, 245, 242, 228),
        useMaterial3: true,
      ),
      home: const TaskListScreen(),
    );
  }
}

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final List<Task> _tasks = [
    Task('Read course'),
    Task('Build app'),
    Task('Test app'),
  ];

  int get _completedCount => _tasks.where((task) => task.isCompleted).length;

  void _toggleTask(Task task, bool isCompleted) {
    setState(() {
      task.isCompleted = isCompleted;
    });
  }

  Future<void> _openAddTask() async {
    final title = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(builder: (_) => const AddTaskScreen()),
    );

    if (title != null && title.trim().isNotEmpty) {
      setState(() {
        _tasks.add(Task(title.trim()));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tasks'), centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text('Done: $_completedCount / ${_tasks.length}'),
            const SizedBox(height: 8),
            ..._tasks.map(
              (task) => CheckboxListTile(
                value: task.isCompleted,
                onChanged: (value) => _toggleTask(task, value ?? false),
                title: Text(
                  task.title,
                  style: TextStyle(
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 40,
              child: FilledButton(
                onPressed: _openAddTask,
                child: const Text('Add task'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _taskController = TextEditingController();

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  void _addTask() {
    final title = _taskController.text.trim();
    if (title.isNotEmpty) {
      Navigator.pop(context, title);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New task'), centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            TextField(
              controller: _taskController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Task title',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _addTask(),
            ),
            const SizedBox(height: 42),
            SizedBox(
              height: 40,
              child: FilledButton(
                onPressed: _addTask,
                child: const Text('Add'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
