import '../../../core/network/api_client.dart';
import '../models/article.dart';

class KnowledgeRepository {
  KnowledgeRepository(this.api);
  final ApiClient api;
  static const path = '/knowledge/articles';

  Article _article(Map v, List<String> languages) => Article(
    id: v['id'] as int,
    title: v['title'] as String,
    crop: v['crop'] as String,
    topic: v['topic'] as String,
    language: v['language'] as String,
    reviewed: DateTime.parse(v['review_date'] as String),
    languages: languages,
    body: v['body'] as String?,
    source: v['source'] as String?,
  );

  Future<KnowledgePage> browse(
    String language,
    String query,
    String? crop,
    String? topic,
    int page,
  ) async {
    final data = await api.send(
      'GET',
      path,
      authenticated: true,
      query: {
        'language': language,
        'page': '$page',
        if (query.isNotEmpty) 'q': query,
        'crop': ?crop,
        'topic': ?topic,
      },
    ) as Map;
    return (
      items: [
        for (final row in data['items'] as List)
          _article(row as Map, List<String>.from(row['languages'] as List)),
      ],
      crops: List<String>.from(data['crops'] as List),
      topics: List<String>.from(data['topics'] as List),
      last: data['last_page'] as int,
    );
  }

  Future<Reading> read(int id, String language) async {
    final data = await api.send(
      'GET',
      '$path/$id',
      authenticated: true,
      query: {'language': language},
    ) as Map;
    final languages = List<String>.from(data['languages'] as List);
    return (
      article: data['article'] == null
          ? null
          : _article(data['article'] as Map, languages),
      languages: languages,
    );
  }
}
