import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/ui/farm_design.dart';
import '../../../core/device/article_source.dart';
import '../../../l10n/app_localizations.dart';
import '../models/article.dart';
import 'knowledge_view_model.dart';

String _language(String code) => code == 'ur' ? 'اردو' : 'English';

class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key});
  @override
  State<KnowledgeScreen> createState() => _KnowledgeState();
}

class _KnowledgeState extends State<KnowledgeScreen>
    with WidgetsBindingObserver {
  final search = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      context.read<KnowledgeViewModel>().load(refresh: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<KnowledgeViewModel>();
    final l = AppLocalizations.of(context);
    if (vm.id != null) {
      return Scaffold(
        appBar: farmBar(context, l.knowledge),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (vm.busy)
              const LinearProgressIndicator()
            else if (vm.error != null)
              _failure(vm, l)
            else if (vm.reading != null) ...[
              if (vm.reading!.article == null)
                FarmNotice(l.libraryLanguage, icon: Icons.translate),
              Wrap(
                spacing: 8,
                children: [
                  for (final code in vm.reading!.languages)
                    ChoiceChip(
                      label: Text(_language(code)),
                      selected: code == vm.reading!.article?.language,
                      onSelected: (_) {
                        vm.language = code;
                        vm.load();
                      },
                    ),
                ],
              ),
              if (vm.reading!.article case final article?)
                _ArticleBody(article),
            ],
          ],
        ),
      );
    }
    void submit() {
      vm.query = search.text.trim();
      vm.load();
    }

    Widget filter(
      String label,
      List<String> choices,
      String? selected,
      ValueChanged<String?> set,
    ) {
      return DropdownButtonFormField<String>(
        key: ValueKey((label, selected)),
        isExpanded: true,
        initialValue: choices.contains(selected) ? selected : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: [
          for (final item in {'', ...choices, ?selected})
            DropdownMenuItem(
              value: item,
              child: Text(
                item.isEmpty ? label : item,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (value) {
          set(value == '' ? null : value);
          submit();
        },
      );
    }

    return ColoredBox(
      color: FieldPalette.canvas,
      child: RefreshIndicator(
        onRefresh: () => vm.load(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            FarmPanel(
              child: Column(
                children: [
                  TextField(
                    controller: search,
                    maxLength: 255,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(
                      labelText: l.librarySearch,
                      counterText: '',
                      suffixIcon: IconButton(
                        tooltip: l.libraryFind,
                        icon: const Icon(Icons.search),
                        onPressed: submit,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final crop = filter(
                        l.libraryCrop,
                        vm.crops,
                        vm.crop,
                        (v) => vm.crop = v,
                      );
                      final topic = filter(
                        l.libraryTopic,
                        vm.topics,
                        vm.topic,
                        (v) => vm.topic = v,
                      );
                      if (bounds.maxWidth < 300 ||
                          MediaQuery.textScalerOf(context).scale(14) > 18) {
                        return Column(
                          children: [crop, const SizedBox(height: 16), topic],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: crop),
                          const SizedBox(width: 12),
                          Expanded(child: topic),
                        ],
                      );
                    },
                  ),
                  if (vm.filtered)
                    TextButton.icon(
                      onPressed: () {
                        search.clear();
                        vm.crop = null;
                        vm.topic = null;
                        submit();
                      },
                      icon: const Icon(Icons.clear_all),
                      label: Text(l.libraryClear),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final article in vm.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: FieldPalette.line),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      await context.push('/knowledge/${article.id}');
                      if (context.mounted) vm.load(refresh: true);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.menu_book_outlined,
                                color: FieldPalette.action,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${article.crop} · ${article.topic}',
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            article.title,
                            textDirection: article.language == 'ur'
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${article.languages.map(_language).join(' / ')}  ·  ${_review(article, l)}',
                            style: const TextStyle(color: FieldPalette.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (vm.busy)
              const LinearProgressIndicator()
            else if (vm.error != null)
              _failure(vm, l)
            else if (vm.items.isEmpty)
              FarmNotice(
                vm.filtered ? l.libraryNone : l.libraryEmpty,
                icon: Icons.menu_book_outlined,
              )
            else if (vm.more)
              OutlinedButton(
                onPressed: () => vm.load(append: true),
                child: Text(l.libraryMore),
              ),
          ],
        ),
      ),
    );
  }

  Widget _failure(KnowledgeViewModel vm, AppLocalizations l) {
    if (vm.error?.status == 404) {
      return FarmNotice(l.libraryGone, icon: Icons.info_outline);
    }
    return FarmNotice(
      l.libraryFailed,
      icon: Icons.cloud_off_outlined,
      action: l.retry,
      onAction: () => vm.load(append: vm.items.isNotEmpty),
    );
  }
}

String _review(Article a, AppLocalizations l) =>
    '${l.libraryReview} · ${DateFormat.yMMMd(l.localeName).format(a.reviewed)}';

class _ArticleBody extends StatelessWidget {
  const _ArticleBody(this.article);
  final Article article;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final source = article.source!;
    final styles = Theme.of(context).textTheme;
    final direction = article.language == 'ur'
        ? TextDirection.rtl
        : TextDirection.ltr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FarmPanel(
          highlight: true,
          child: Directionality(
            textDirection: direction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${article.crop} · ${article.topic}',
                  style: const TextStyle(color: FieldPalette.badge),
                ),
                const SizedBox(height: 10),
                Text(
                  article.title,
                  style: styles.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(_review(article, l)),
        ),
        FarmPanel(
          child: Directionality(
            textDirection: direction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in article.body!.split('\n'))
                  _paragraph(line, styles),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l.librarySource, style: styles.titleMedium),
        if (ArticleSource.isLink(source))
          TextButton.icon(
            icon: const Icon(Icons.open_in_new),
            label: Text(source, textDirection: TextDirection.ltr),
            onPressed: () async {
              if (!await ArticleSource.open(source) && context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l.librarySourceError)));
              }
            },
          )
        else
          SelectableText(source),
        const SizedBox(height: 16),
        FarmNotice(l.libraryNote, icon: Icons.info_outline),
      ],
    );
  }

  Widget _paragraph(String text, TextTheme styles) {
    final heading = RegExp(r'^#{1,3}\s+');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SelectableText(
        text.replaceFirst(heading, '').replaceFirst(RegExp(r'^[-*]\s+'), '• '),
        style: heading.hasMatch(text)
            ? styles.titleLarge
            : styles.bodyLarge?.copyWith(height: 1.65),
      ),
    );
  }
}
