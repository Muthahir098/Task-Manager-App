enum TaskStatus { todo, inProgress, done }

class Task {
  String id;
  String title;
  String description;
  TaskStatus status;
  DateTime? dueDate;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    this.dueDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'status': status.name,
        'dueDate': dueDate?.toIso8601String(),
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'],
        title: json['title'],
        description: json['description'] ?? "",
        status: TaskStatus.values.firstWhere(
          (e) => e.name == json['status'],
        ),
        dueDate: json['dueDate'] != null
            ? DateTime.parse(json['dueDate'])
            : null,
      );
}