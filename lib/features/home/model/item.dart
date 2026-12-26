final class WorkspaceItem {
  const WorkspaceItem({
    required this.id,
    required this.title,
    required this.category,
    required this.done,
    required this.createdAt,
  });

  factory WorkspaceItem.fromJson(Map<String, dynamic> json) {
    final status = json['status']?.toString();
    final done = json['done'] == true || status == 'done';
    return WorkspaceItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      done: done,
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }

  final String id;
  final String title;
  final String category;
  final bool done;
  final String createdAt;

  WorkspaceItem copyWith({
    String? id,
    String? title,
    String? category,
    bool? done,
    String? createdAt,
  }) {
    return WorkspaceItem(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      done: done ?? this.done,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
