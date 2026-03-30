import 'package:flutter/material.dart';
import 'task.dart';

class AddTaskScreen extends StatefulWidget {
  final Function(Task) onAdd;
  final Task? existingTask;

  const AddTaskScreen({super.key, required this.onAdd, this.existingTask});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final titleController = TextEditingController();
  final descController = TextEditingController();

  TaskStatus selectedStatus = TaskStatus.todo;
  DateTime? selectedDate;

  @override
  void initState() {
    super.initState();

    if (widget.existingTask != null) {
      titleController.text = widget.existingTask!.title;
      descController.text = widget.existingTask!.description;
      selectedStatus = widget.existingTask!.status;
      selectedDate = widget.existingTask!.dueDate;
    }
  }

  void saveTask() {
    if (titleController.text.isEmpty) return;

    final task = Task(
      id: widget.existingTask?.id ?? DateTime.now().toString(),
      title: titleController.text,
      description: descController.text,
      status: selectedStatus,
      dueDate: selectedDate,
    );

    widget.onAdd(task);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Task")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: "Title",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: descController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: "Description",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<TaskStatus>(
              value: selectedStatus,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => selectedStatus = v!),
              items: TaskStatus.values.map((e) {
                return DropdownMenuItem(
                  value: e,
                  child: Text(e.name),
                );
              }).toList(),
            ),

            const SizedBox(height: 12),

            ListTile(
              title: Text(selectedDate == null
                  ? "No due date"
                  : "Due: ${selectedDate!.toLocal().toString().split(' ')[0]}"),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                );

                if (picked != null) {
                  setState(() => selectedDate = picked);
                }
              },
            ),

            const Spacer(),

            ElevatedButton(
              onPressed: saveTask,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text("Save Task"),
            )
          ],
        ),
      ),
    );
  }
}