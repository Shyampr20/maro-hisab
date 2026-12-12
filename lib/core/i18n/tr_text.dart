import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import 'translations.dart';

/// Drop-in replacement for Flutter's Text that translates Gujarati source
/// text into the selected language. It depends on the app locale, so every
/// Text rebuilds automatically when the language changes.
class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return m.Text(
      L.tr(data, lang),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }
}

extension TrContext on BuildContext {
  String tr(String s) => L.tr(s, Localizations.localeOf(this).languageCode);
}
