/// 正文 HTML → 纯文本（保留段落边界，供阅读器与段评定位）
class ContentParser {
  /// 返回按段落切分的文本；段落顺序与 `idx` 对应
  static List<String> paragraphs(String html) {
    if (html.isEmpty) return const [];
    // <p idx="n">…</p> 取文本
    final out = <String>[];
    final re = RegExp(r'<p[^>]*>(.*?)</p>', dotAll: true, caseSensitive: false);
    for (final m in re.allMatches(html)) {
      final t = _strip(m.group(1) ?? '');
      if (t.trim().isNotEmpty) out.add(t.trim());
    }
    if (out.isNotEmpty) return out;
    final t = _strip(html);
    return t
        .split(RegExp(r'\n+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static String plain(String html) => paragraphs(html).join('\n');

  static String _strip(String s) {
    var t = s
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '');
    const entities = {
      '&nbsp;': ' ',
      '&amp;': '&',
      '&lt;': '<',
      '&gt;': '>',
      '&quot;': '"',
      '&#39;': "'",
      '&ldquo;': '“',
      '&rdquo;': '”',
    };
    entities.forEach((k, v) => t = t.replaceAll(k, v));
    t = t.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final code = int.tryParse(m.group(1) ?? '');
      return code == null ? '' : String.fromCharCode(code);
    });
    return t.replaceAll(RegExp(r'[ \t]+'), ' ');
  }
}
