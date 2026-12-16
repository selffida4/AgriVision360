import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/knowledge_repository.dart';
import '../models/article.dart';

class KnowledgeViewModel extends ChangeNotifier {
  KnowledgeViewModel(this.repository, this.language, this.onFailure, {this.id});
  final KnowledgeRepository repository;
  final Future<void> Function(ApiFailure) onFailure;
  final int? id;
  String language;
  String query = '';
  String? crop, topic;
  List<String> crops = [], topics = [];
  List<Article> items = [];
  Reading? reading;
  bool busy = false, more = false;
  int _generation = 0, _page = 0;
  ApiFailure? error;
  bool get filtered => query.isNotEmpty || crop != null || topic != null;

  Future<void> load({bool append = false, bool refresh = false}) async {
    if (append && (busy || !more)) return;
    final request = ++_generation;
    busy = true;
    error = null;
    reading = null;
    if (!append && !refresh) {
      items = [];
      _page = 0;
      more = false;
    }
    notifyListeners();
    try {
      if (id != null) {
        final result = await repository.read(id!, language);
        if (request == _generation) reading = result;
      } else {
        final start = append ? _page + 1 : 1;
        final end = refresh && _page > 0 ? _page : start;
        final updated = append ? <Article>[...items] : <Article>[];
        for (int page = start; page <= end; page++) {
          final result = await repository.browse(
            language,
            query,
            crop,
            topic,
            page,
          );
          if (request != _generation) return;
          updated.addAll(result.items);
          crops = result.crops;
          topics = result.topics;
          more = page < result.last;
          _page = page;
          if (!more) break;
        }
        items = updated;
      }
    } on ApiFailure catch (failure) {
      if (request != _generation) return;
      error = failure;
      if (!append) items = [];
      await onFailure(failure);
    } catch (_) {
      if (request == _generation) {
        error = const ApiFailure(0);
        if (!append) items = [];
      }
    } finally {
      if (request == _generation) {
        busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }
}
