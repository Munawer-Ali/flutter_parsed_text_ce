import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_parsed_text_ce/flutter_parsed_text.dart';
import 'package:flutter_test/flutter_test.dart';

List<TextSpan> _spans(WidgetTester tester) {
  final paragraph =
      tester.renderObject<RenderParagraph>(find.byType(RichText).first);
  final result = <TextSpan>[];
  paragraph.text.visitChildren((span) {
    if (span is TextSpan && span.text != null && span.text!.isNotEmpty) {
      result.add(span);
    }
    return true;
  });
  return result;
}

void main() {
  testWidgets('styles matched emails and urls', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ParsedText(
        text: 'Mail me@example.com or see https://example.com',
        parse: [
          MatchText(
              type: ParsedType.EMAIL,
              style: const TextStyle(color: Colors.red)),
          MatchText(
              type: ParsedType.URL, style: const TextStyle(color: Colors.blue)),
        ],
      ),
    ));
    final spans = _spans(tester);
    expect(spans.firstWhere((s) => s.text == 'me@example.com').style!.color,
        Colors.red);
    expect(
        spans.firstWhere((s) => s.text == 'https://example.com').style!.color,
        Colors.blue);
  });

  testWidgets('renderText shows display and passes value to onTap',
      (tester) async {
    String? tapped;
    await tester.pumpWidget(MaterialApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: ParsedText(
          text: 'Hi [@michel:42]',
          parse: [
            MatchText(
              pattern: r'\[(@[^:]+):([^\]]+)\]',
              renderText: ({required String str, required String pattern}) {
                final m = RegExp(r'\[(@[^:]+):([^\]]+)\]').firstMatch(str)!;
                return {'display': m.group(1)!, 'value': m.group(2)!};
              },
              onTap: (v) => tapped = v,
            ),
          ],
        ),
      ),
    ));
    expect(_spans(tester).map((s) => s.text), contains('@michel'));
    await tester.tapOnText(find.textRange.ofSubstring('@michel'));
    expect(tapped, '42');
  });

  testWidgets('renderText without display falls back to the match',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ParsedText(
        text: 'tag #flutter',
        parse: [
          MatchText(
            pattern: r'#\w+',
            renderText: ({required String str, required String pattern}) =>
                {'value': str},
          ),
        ],
      ),
    ));
    final texts = _spans(tester).map((s) => s.text).toList();
    expect(texts, contains('#flutter'));
    expect(texts, isNot(contains('null')));
  });

  testWidgets('follows the system text scale by default', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(2)),
        child: ParsedText(text: 'hello'),
      ),
    ));
    final paragraph =
        tester.renderObject<RenderParagraph>(find.byType(RichText).first);
    expect(paragraph.textScaler, const TextScaler.linear(2));
  });

  testWidgets('rebuilding and removing does not throw', (tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pumpWidget(MaterialApp(
        home: ParsedText(
          text: 'call 555-123-4567 #$i',
          parse: [MatchText(type: ParsedType.PHONE, onTap: (_) {})],
        ),
      ));
    }
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
