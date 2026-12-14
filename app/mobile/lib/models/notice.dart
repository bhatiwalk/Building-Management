class Notice {
  const Notice({
    required this.id,
    required this.title,
    required this.content,
    required this.isPinned,
    required this.date,
  });

  final String id;
  final String title;
  final String content;
  final bool isPinned;
  final String date;

  factory Notice.fromJson(Map<String, dynamic> json) => Notice(
        id: '${json['id'] ?? ''}',
        title: '${json['title'] ?? ''}',
        content: '${json['content'] ?? ''}',
        isPinned: json['isPinned'] == true,
        date: '${json['date'] ?? ''}',
      );
}
