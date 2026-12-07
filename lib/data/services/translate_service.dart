import 'dart:convert';
import 'package:http/http.dart' as http;

/// Free English -> Bangla machine translation (MyMemory). No API key needed,
/// but it has a daily limit. Later this moves to a Supabase Edge Function with
/// a proper model, so the key and the limit stay on the server.
class TranslateLimitException implements Exception {
  const TranslateLimitException();
  @override
  String toString() => 'Translate limit reached';
}

class TranslateResult {
  final String text;
  final bool truncated;
  const TranslateResult(this.text, this.truncated);
}

class TranslateService {
  TranslateService._();
  static const int _chunk = 450; // service accepts about 500 characters
  static const int _maxChunks = 3; // keeps the daily limit usable

  static List<String> _split(String text) {
    final out = <String>[];
    var cur = '';
    for (final raw in text.split(RegExp(r'(?<=[.!?])\s+'))) {
      var s = raw;
      while (s.length > _chunk) {
        if (cur.isNotEmpty) {
          out.add(cur);
          cur = '';
        }
        out.add(s.substring(0, _chunk));
        s = s.substring(_chunk);
      }
      if (cur.isEmpty) {
        cur = s;
      } else if (cur.length + 1 + s.length <= _chunk) {
        cur = '$cur $s';
      } else {
        out.add(cur);
        cur = s;
      }
    }
    if (cur.trim().isNotEmpty) out.add(cur);
    return out;
  }

  static String _unescape(String s) => s
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  static Future<String> _one(String q) async {
    final res = await http
        .get(Uri.https('api.mymemory.translated.net', '/get',
            {'q': q, 'langpair': 'en|bn'}))
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 429) throw const TranslateLimitException();
    if (res.statusCode != 200) {
      throw Exception('Translate HTTP ${res.statusCode}');
    }
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final status = int.tryParse('${j['responseStatus']}') ?? 200;
    final text = ((j['responseData'] as Map?)?['translatedText'] ?? '') as String;
    if (status == 429 || text.toUpperCase().startsWith('MYMEMORY WARNING')) {
      throw const TranslateLimitException();
    }
    if (status != 200) throw Exception('Translate HTTP $status');
    return _unescape(text);
  }

  static Future<TranslateResult> translate(String text) async {
    final parts = _split(text.trim());
    final used = parts.take(_maxChunks).toList();
    final out = <String>[];
    for (final p in used) {
      out.add(await _one(p));
    }
    return TranslateResult(out.join(' '), parts.length > used.length);
  }
}
