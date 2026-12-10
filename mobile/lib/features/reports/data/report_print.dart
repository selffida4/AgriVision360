import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';

typedef ReportLine = ({String label, String value, double? fraction});
typedef ReportGroup = ({String title, List<ReportLine> rows});

class ReportPreview extends StatefulWidget {
  const ReportPreview({required this.title, required this.groups, super.key});
  final String title;
  final List<ReportGroup> groups;
  @override
  State<ReportPreview> createState() => _PreviewState();
}

class _PreviewState extends State<ReportPreview> {
  bool busy = false;
  String? feedback;
  Future<void> printReport() async {
    final l = AppLocalizations.of(context),
        locale = Localizations.localeOf(context).languageCode;
    final escape = const HtmlEscape().convert;
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(DateTime.now());
    final html =
        '<!doctype html><html lang="$locale" dir="${locale == 'ur' ? 'rtl' : 'ltr'}"><meta charset="utf-8"><style>@page{margin:14mm}body{font:14px sans-serif;line-height:1.7;color:#173d29}h2{break-after:avoid}p{break-inside:avoid;border-bottom:1px solid #dedede}bdi{unicode-bidi:isolate}</style><h1>AgriVision360</h1><h2>${escape(widget.title)}</h2><p>${escape(date)}</p>${widget.groups.map((g) => '<h2>${escape(g.title)}</h2>${g.rows.map((r) => '<p>${escape(r.label)} · <bdi>${escape(r.value)}</bdi></p>').join()}').join()}</html>';
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      await const MethodChannel('agrivision360/reports')
          .invokeMethod<void>('print', {'html': html, 'title': widget.title});
      if (mounted) setState(() => feedback = l.printDialogOpened);
    } on PlatformException {
      if (mounted) setState(() => feedback = l.printUnavailable);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: farmBar(context, l.reportPrintPreview),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('AgriVision360', style: Theme.of(context).textTheme.titleLarge),
          Text(widget.title),
          Text(
            MaterialLocalizations.of(context).formatMediumDate(DateTime.now()),
          ),
          for (final g in widget.groups) ...[
            Text(g.title, style: Theme.of(context).textTheme.titleMedium),
            for (final r in g.rows) Text('${r.label} · ${r.value}'),
          ],
          if (feedback != null) Text(feedback!),
          FilledButton.icon(
            onPressed: busy ? null : printReport,
            icon: const Icon(Icons.print),
            label: Text(l.printSave),
          ),
        ],
      ),
    );
  }
}
