import 'package:flutter/material.dart';
import 'task.dart';
import 'add_task_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:ui';

void main() {
  runApp(const TaskApp());
}

class TaskApp extends StatefulWidget {
  const TaskApp({super.key});

  @override
  State<TaskApp> createState() => _TaskAppState();
}

class _TaskAppState extends State<TaskApp> {
  bool isDark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: isDark ? ThemeData.dark() : ThemeData.light(),
      home: TaskListScreen(
        toggleTheme: () => setState(() => isDark = !isDark),
      ),
    );
  }
}

class TaskListScreen extends StatefulWidget {
  final VoidCallback toggleTheme;

  const TaskListScreen({super.key, required this.toggleTheme});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  List<Task> tasks = [];
  String searchQuery = "";
  TaskStatus? selectedFilter;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    loadTasks();
  }

  Future<void> saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final data = tasks.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList('tasks', data);
  }

  Future<void> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('tasks');

    if (data != null) {
      setState(() {
        tasks = data.map((e) => Task.fromJson(jsonDecode(e))).toList();
      });
    }
  }

  void addOrUpdate(Task task) {
    final index = tasks.indexWhere((t) => t.id == task.id);

    setState(() {
      if (index >= 0) {
        tasks[index] = task;
      } else {
        tasks.add(task);
      }
    });

    saveTasks();
  }

  void deleteTask(int index) {
    setState(() => tasks.removeAt(index));
    saveTasks();
  }

  List<TextSpan> highlight(String text, String query) {
    if (query.isEmpty) return [TextSpan(text: text)];

    final lower = text.toLowerCase();
    final q = query.toLowerCase();

    final spans = <TextSpan>[];
    int start = 0;

    while (true) {
      final i = lower.indexOf(q, start);
      if (i < 0) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }

      if (i > start) {
        spans.add(TextSpan(text: text.substring(start, i)));
      }

      spans.add(TextSpan(
        text: text.substring(i, i + q.length),
        style: const TextStyle(
          backgroundColor: Colors.yellow,
          fontWeight: FontWeight.bold,
        ),
      ));

      start = i + q.length;
    }

    return spans;
  }

  Widget filterChip(String label, TaskStatus? status) {
    final isSelected = selectedFilter == status;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) {
          setState(() => selectedFilter = status);
        },
        selectedColor: Colors.indigo,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.black,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = tasks.where((t) {
      final matchesSearch =
          t.title.toLowerCase().contains(searchQuery.toLowerCase());

      final matchesFilter =
          selectedFilter == null || t.status == selectedFilter;

      return matchesSearch && matchesFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Task Manager"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.dark_mode),
            onPressed: widget.toggleTheme,
          )
        ],
      ),

      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            // 🔍 SEARCH
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                decoration: InputDecoration(
                  hintText: "Search tasks...",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (value) {
                  if (_debounce?.isActive ?? false) _debounce!.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 300),
                    () => setState(() => searchQuery = value),
                  );
                },
              ),
            ),

            // 🎯 FILTER
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  filterChip("All", null),
                  filterChip("To-do", TaskStatus.todo),
                  filterChip("In Progress", TaskStatus.inProgress),
                  filterChip("Done", TaskStatus.done),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // 🔄 LIST
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: ReorderableListView(
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex--;
                      final item = tasks.removeAt(oldIndex);
                      tasks.insert(newIndex, item);
                    });
                    saveTasks();
                  },
                  children: [
                    for (final task in filtered)
                      Dismissible(
                        key: ValueKey(task.id),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) =>
                            deleteTask(tasks.indexOf(task)),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child:
                              const Icon(Icons.delete, color: Colors.white),
                        ),
                        child: buildTaskCard(task),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      floatingActionButton: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.indigo.withOpacity(0.6),
              blurRadius: 20,
              spreadRadius: 2,
            )
          ],
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.indigo,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddTaskScreen(onAdd: addOrUpdate),
              ),
            );
          },
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget buildTaskCard(Task task) {
    final index = tasks.indexWhere((t) => t.id == task.id);

    return Container(
      key: ValueKey(task.id),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: ListTile(
              contentPadding: EdgeInsets.zero,

              title: RichText(
                text: TextSpan(
                  children: highlight(task.title, searchQuery),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.description,
                      style: const TextStyle(color: Colors.white70)),
                  if (task.dueDate != null)
                    Text(
                      "📅 ${task.dueDate!.toLocal().toString().split(' ')[0]}",
                      style: const TextStyle(color: Colors.amber),
                    ),
                ],
              ),

              trailing: const Icon(Icons.drag_handle,
                  color: Colors.white70),

              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddTaskScreen(
                      onAdd: addOrUpdate,
                      existingTask: task,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}