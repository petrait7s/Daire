import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class HarperCheckScreen extends StatefulWidget {
  const HarperCheckScreen({required this.initialText, super.key});
  final String initialText;

  @override
  State<HarperCheckScreen> createState() => _HarperCheckScreenState();
}

class _HarperCheckScreenState extends State<HarperCheckScreen> {
  late final WebViewController webView;
  late String workingText;
  List<_HarperIssue> issues = const [];
  bool ready = false;
  bool checking = false;
  String? error;

  @override
  void initState() {
    super.initState();
    workingText = widget.initialText;
    webView = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('HarperBridge', onMessageReceived: _onMessage)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(NavigationDelegate(onPageFinished: (_) => _requestCheck()))
      ..loadFlutterAsset('assets/harper/index.html');
  }

  void _onMessage(JavaScriptMessage message) {
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      if (data['type'] == 'ready') {
        setState(() => ready = true);
        _requestCheck();
      } else if (data['type'] == 'results') {
        final raw = data['issues'] as List<dynamic>? ?? const [];
        setState(() {
          issues = raw.whereType<Map<String, dynamic>>().map(_HarperIssue.fromJson).toList();
          checking = false;
          error = null;
        });
      } else if (data['type'] == 'error') {
        setState(() {
          checking = false;
          error = data['message']?.toString() ?? 'Harper could not check this text.';
        });
      }
    } catch (_) {
      setState(() {
        checking = false;
        error = 'Could not read Harper response.';
      });
    }
  }

  Future<void> _requestCheck() async {
    if (!ready) return;
    setState(() => checking = true);
    final encoded = jsonEncode(workingText);
    await webView.runJavaScript('window.checkText($encoded);');
  }

  int _scalarToUtf16Offset(String text, int scalarOffset) {
    if (scalarOffset <= 0) return 0;
    var utf16Offset = 0;
    var scalarCount = 0;
    for (final rune in text.runes) {
      if (scalarCount >= scalarOffset) break;
      utf16Offset += rune > 0xFFFF ? 2 : 1;
      scalarCount++;
    }
    return utf16Offset;
  }

  void _apply(_HarperIssue issue, String replacement) {
    final start = _scalarToUtf16Offset(workingText, issue.start);
    final end = _scalarToUtf16Offset(workingText, issue.end);
    if (start < 0 || end > workingText.length || start > end) return;
    setState(() {
      workingText = workingText.replaceRange(start, end, replacement);
      issues = const [];
    });
    _requestCheck();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Offline grammar check'),
          actions: [TextButton(onPressed: () => Navigator.pop(context, workingText), child: const Text('Apply & return'))],
        ),
        body: Column(children: [
          SizedBox(height: 1, child: WebViewWidget(controller: webView)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(children: [
              const Icon(Icons.offline_bolt_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text(ready ? 'Harper is running on this device' : 'Loading Harper grammar engine…')),
              if (checking) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              IconButton(onPressed: ready && !checking ? _requestCheck : null, tooltip: 'Check again', icon: const Icon(Icons.refresh)),
            ]),
          ),
          if (error != null) Padding(padding: const EdgeInsets.all(16), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          if (!checking && error == null && issues.isEmpty && ready)
            const Padding(padding: EdgeInsets.all(24), child: Text('No issues found. Or Harper did not detect any rule-based corrections.')),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: issues.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final issue = issues[index];
                return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(issue.message, style: Theme.of(context).textTheme.titleSmall),
                  if (issue.suggestions.isEmpty) const Padding(padding: EdgeInsets.only(top: 6), child: Text('No automatic replacement available.')),
                  if (issue.suggestions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    for (final suggestion in issue.suggestions)
                      Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => _apply(issue, suggestion), icon: const Icon(Icons.check), label: Text('Apply: ${suggestion.isEmpty ? 'remove' : suggestion}'))),
                  ],
                ])));
              },
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: Text('English only · Offline · No text is sent to a server', style: Theme.of(context).textTheme.bodySmall)),
        ]),
      );
}

class _HarperIssue {
  const _HarperIssue({required this.message, required this.start, required this.end, required this.suggestions});

  final String message;
  final int start;
  final int end;
  final List<String> suggestions;

  factory _HarperIssue.fromJson(Map<String, dynamic> json) => _HarperIssue(
        message: json['message']?.toString() ?? 'Writing issue',
        start: (json['start'] as num?)?.toInt() ?? 0,
        end: (json['end'] as num?)?.toInt() ?? 0,
        suggestions: (json['suggestions'] as List<dynamic>? ?? const []).map((value) => value.toString()).toList(),
      );
}
