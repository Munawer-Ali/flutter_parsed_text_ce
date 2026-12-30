part of '../flutter_parsed_text.dart';

/// Parse text and make them into multiple Flutter Text widgets
class ParsedText extends StatefulWidget {
  /// If non-null, the style to use for the global text.
  ///
  /// It takes a [TextStyle] object as it's property to style all the non links text objects.
  final TextStyle? style;

  /// Takes a list of [MatchText] object.
  ///
  /// This list is used to find patterns in the String and assign onTap [Function] when its
  /// tapped and also to provide custom styling to the linkify text
  final List<MatchText> parse;

  /// Text that is rendered
  ///
  /// Takes a [String]
  final String text;

  /// A text alignment property used to align the the text enclosed
  ///
  /// Uses a [TextAlign] object and default value is [TextAlign.start]
  final TextAlign alignment;

  /// A text alignment property used to align the the text enclosed
  ///
  /// Uses a [TextDirection] object and default value is [TextDirection.start]
  final TextDirection? textDirection;

  /// Whether the text should break at soft line breaks.
  ///
  ///If false, the glyphs in the text will be positioned as if there was unlimited horizontal space.
  final bool softWrap;

  /// How visual overflow should be handled.
  final TextOverflow overflow;

  /// The number of font pixels for each logical pixel.
  ///
  /// For example, if the text scale factor is 1.5, text will be 50% larger than
  /// the specified font size.
  @Deprecated('Use textScaler instead')
  final double? textScaleFactor;

  /// The font scaling strategy to use. Defaults to the [MediaQuery] text
  /// scaler, so the system font size is respected.
  final TextScaler? textScaler;

  /// An optional maximum number of lines for the text to span, wrapping if necessary.
  /// If the text exceeds the given number of lines, it will be truncated according
  /// to [overflow].
  ///
  /// If this is 1, text will not wrap. Otherwise, text will be wrapped at the
  /// edge of the box.
  final int? maxLines;

  /// {@macro flutter.painting.textPainter.strutStyle}
  final StrutStyle? strutStyle;

  /// {@macro flutter.widgets.text.DefaultTextStyle.textWidthBasis}
  final TextWidthBasis textWidthBasis;

  /// Make this text selectable.
  ///
  /// SelectableText does not support softwrap, overflow, textScaleFactor
  final bool selectable;

  /// onTap function for the whole widget
  final Function? onTap;

  /// Global regex options for the whole string,
  ///
  /// Note: Removed support for regexOptions for MatchText and now it uses global regex options.
  final RegexOptions regexOptions;

  /// Creates a parsedText widget
  ///
  /// [text] paramtere should not be null and is always required.
  /// If the [style] argument is null, the text will use the style from the
  /// closest enclosing [DefaultTextStyle].
  const ParsedText({
    Key? key,
    required this.text,
    this.parse = const <MatchText>[],
    this.style,
    this.alignment = TextAlign.start,
    this.textDirection,
    this.softWrap = true,
    this.overflow = TextOverflow.clip,
    @Deprecated('Use textScaler instead') this.textScaleFactor,
    this.textScaler,
    this.strutStyle,
    this.textWidthBasis = TextWidthBasis.parent,
    this.maxLines,
    this.onTap,
    this.selectable = false,
    this.regexOptions = const RegexOptions(),
  }) : super(key: key);

  @override
  State<ParsedText> createState() => _ParsedTextState();
}

class _ParsedTextState extends State<ParsedText> {
  final List<TapGestureRecognizer> _recognizers = [];

  TapGestureRecognizer _recognizer(VoidCallback onTap) {
    final recognizer = TapGestureRecognizer()..onTap = onTap;
    _recognizers.add(recognizer);
    return recognizer;
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  TextScaler? get _textScaler {
    if (widget.textScaler != null) return widget.textScaler;
    // ignore: deprecated_member_use_from_same_package
    final factor = widget.textScaleFactor;
    return factor == null ? null : TextScaler.linear(factor);
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final text = widget.text;
    final parse = widget.parse;
    final style = widget.style;
    final regexOptions = widget.regexOptions;
    // Seperate each word and create a new Array
    String newString = text;

    Map<String, MatchText> _mapping = Map<String, MatchText>();

    parse.forEach((e) {
      if (e.type == ParsedType.EMAIL) {
        _mapping[emailPattern] = e;
      } else if (e.type == ParsedType.PHONE) {
        _mapping[phonePattern] = e;
      } else if (e.type == ParsedType.URL) {
        _mapping[urlPattern] = e;
      } else {
        _mapping[e.pattern!] = e;
      }
    });

    final pattern = '(${_mapping.keys.toList().join('|')})';

    List<InlineSpan> widgets = [];

    newString.splitMapJoin(
      RegExp(
        pattern,
        multiLine: regexOptions.multiLine,
        caseSensitive: regexOptions.caseSensitive,
        dotAll: regexOptions.dotAll,
        unicode: regexOptions.unicode,
      ),
      onMatch: (Match match) {
        final matchText = match[0];

        final mapping = _mapping[matchText!] ??
            _mapping[_mapping.keys.firstWhere((element) {
              final reg = RegExp(
                element,
                multiLine: regexOptions.multiLine,
                caseSensitive: regexOptions.caseSensitive,
                dotAll: regexOptions.dotAll,
                unicode: regexOptions.unicode,
              );
              return reg.hasMatch(matchText);
            }, orElse: () {
              return '';
            })];

        InlineSpan widget;

        if (mapping != null) {
          if (mapping.renderText != null) {
            Map<String, String> result =
                mapping.renderText!(str: matchText, pattern: pattern);

            TapGestureRecognizer? recognizer;

            if (mapping.onTap != null) {
              recognizer = _recognizer(() {
                final value = result['value'] ?? matchText;
                mapping.onTap?.call(value);
              });
            }

            widget = TextSpan(
              text: result['display'] ?? matchText,
              style: mapping.style != null ? mapping.style : style,
              recognizer: recognizer,
            );
          } else if (mapping.renderWidget != null) {
            Widget child = mapping.renderWidget!(
                text: matchText, pattern: mapping.pattern!);

            if (mapping.onTap != null) {
              child = GestureDetector(
                onTap: () => mapping.onTap!(matchText),
                child: child,
              );
            }

            widget = WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: child,
            );
          } else {
            TapGestureRecognizer? recognizer;

            if (mapping.onTap != null) {
              recognizer = _recognizer(() => mapping.onTap!(matchText));
            }

            widget = TextSpan(
              text: "$matchText",
              style: mapping.style != null ? mapping.style : style,
              recognizer: recognizer,
            );
          }
        } else {
          widget = TextSpan(
            text: "$matchText",
            style: style,
          );
        }

        widgets.add(widget);

        return '';
      },
      onNonMatch: (String text) {
        widgets.add(TextSpan(
          text: "$text",
          style: style,
        ));

        return '';
      },
    );

    if (widget.selectable) {
      return SelectableText.rich(
        TextSpan(children: <InlineSpan>[...widgets], style: style),
        maxLines: widget.maxLines,
        strutStyle: widget.strutStyle,
        textWidthBasis: widget.textWidthBasis,
        textAlign: widget.alignment,
        textDirection: widget.textDirection,
        textScaler: _textScaler,
        onTap: widget.onTap == null ? null : () => widget.onTap!(),
      );
    }

    return Text.rich(
      softWrap: widget.softWrap,
      overflow: widget.overflow,
      textScaler: _textScaler,
      maxLines: widget.maxLines,
      strutStyle: widget.strutStyle,
      textWidthBasis: widget.textWidthBasis,
      textAlign: widget.alignment,
      textDirection: widget.textDirection,
      TextSpan(
        text: '',
        children: <InlineSpan>[...widgets],
        style: style,
      ),
    );
  }
}
