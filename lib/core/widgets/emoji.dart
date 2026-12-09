import 'package:material_ui/material_ui.dart';

import 'emoji_assets.g.dart';

String _key(String s) => s.runes.map((r) => r.toRadixString(16)).join('-');

/// Asset path of a bundled 3D emoji, or null when it isn't bundled.
String? emojiAsset(String emoji) {
  final e = emoji.trim();
  if (e.isEmpty) return null;
  for (final k in [_key(e), _key(e.replaceAll('️', '')), '${_key(e.replaceAll('️', ''))}-fe0f']) {
    if (kEmojiAssetKeys.contains(k)) return 'assets/emoji/$k.webp';
  }
  return null;
}

/// An emoji drawn as a glossy 3D image (same look on every phone); emoji
/// that aren't bundled (e.g. typed by the user) fall back to the system font.
class AppEmoji extends StatelessWidget {
  const AppEmoji(this.emoji, {super.key, this.size = 24, this.color});
  final String emoji;
  final double size;

  /// Only used for text fallbacks such as '+'.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final asset = emojiAsset(emoji);
    if (asset == null) {
      return Text(
        emoji,
        style: TextStyle(fontSize: size * 0.92, height: 1.15, color: color),
      );
    }
    return Image.asset(
      asset,
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(16, 256),
    );
  }
}

/// Inline span for an emoji inside running text.
InlineSpan emojiSpan(String emoji, double size) => WidgetSpan(
  alignment: PlaceholderAlignment.middle,
  child: AppEmoji(emoji, size: size),
);
