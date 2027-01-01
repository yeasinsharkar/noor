import 'package:flutter/material.dart';

/// Bilingual helper. Default mode 'both': Bangla primary, English
/// secondary (e.g. "সালাত · Prayer"). 'bn' / 'en' show one language.
class L {
  final String mode;
  const L(this.mode);

  bool get both => mode == 'both';
  bool get bn => mode != 'en';
  bool get en => mode != 'bn';

  /// Short label: "বাংলা · English" in both-mode.
  String t(String bnText, String enText) =>
      both ? '$bnText · $enText' : (mode == 'bn' ? bnText : enText);
}

/// Body text showing Bangla and/or English according to language mode.
/// In both-mode Bangla is primary (full size), English secondary below.
class BiText extends StatelessWidget {
  final L l;
  final String bnText;
  final String enText;
  final TextStyle? style;
  const BiText(this.l, this.bnText, this.enText, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium;
    if (!l.both) {
      return Text(l.mode == 'bn' ? bnText : enText, style: base);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(bnText, style: base),
        if (enText.isNotEmpty && enText != bnText) ...[
          const SizedBox(height: 4),
          Text(enText,
              style: base?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: (base.fontSize ?? 14) * 0.92)),
        ],
      ],
    );
  }
}

/// Arabic text, always RTL and large.
class ArabicText extends StatelessWidget {
  final String text;
  final double fontSize;
  const ArabicText(this.text, {super.key, this.fontSize = 26});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Text(
        text,
        textAlign: TextAlign.right,
        style: TextStyle(fontSize: fontSize, height: 1.9),
      ),
    );
  }
}
