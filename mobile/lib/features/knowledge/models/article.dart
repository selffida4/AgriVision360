class Article {
  const Article({
    required this.id,
    required this.title,
    required this.crop,
    required this.topic,
    required this.language,
    required this.reviewed,
    required this.languages,
    this.body,
    this.source,
  });
  final int id;
  final String title, crop, topic, language;
  final DateTime reviewed;
  final List<String> languages;
  final String? body, source;
}

typedef KnowledgePage = ({
  List<Article> items,
  List<String> crops,
  List<String> topics,
  int last,
});
typedef Reading = ({Article? article, List<String> languages});
