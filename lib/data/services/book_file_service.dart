import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import '../../core/network_error.dart';
import '../../core/state/app_state.dart';
import '../models/book.dart';

/// Gets the book file: from the phone if downloaded, otherwise from the internet.
class BookFileService {
  BookFileService._();
  static final BookFileService instance = BookFileService._();

  final Map<String, Uint8List> _cache = {}; // in memory until the app closes

  /// A premium book needs an active subscription, also for copies already on the phone.
  void _checkAccess(Book book) {
    if (book.isPremium && appAuth.useServer && !appAuth.isPremium) {
      throw const PremiumRequiredException();
    }
  }

  Future<Uint8List> fetch(Book book) async {
    _checkAccess(book);
    final local = await appDownloads.read(book.id);
    if (local != null) return local;
    return _fromNetwork(book);
  }

  /// Saves the book on the phone for offline reading.
  Future<void> download(Book book) async {
    _checkAccess(book);
    appDownloads.markBusy(book.id, true);
    try {
      final bytes = await _fromNetwork(book);
      await appDownloads.save(book.id, bytes);
    } finally {
      appDownloads.markBusy(book.id, false);
    }
  }

  /// Where the file is. With Supabase the `book_files` table decides (its security rule
  /// only returns premium rows to subscribers) and a private-storage file gets a
  /// one-hour signed link. Premium books never fall back to a link kept in the app.
  Future<String> _resolveUrl(Book book) async {
    if (!appAuth.useServer) return book.fileUrl;
    try {
      final client = Supabase.instance.client;
      final row = await client
          .from('book_files')
          .select('epub_url,epub_path')
          .eq('book_id', book.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));
      if (row != null) {
        final path = row['epub_path'] as String?;
        if (path != null && path.isNotEmpty) {
          return await client.storage.from('epubs').createSignedUrl(path, 3600);
        }
        final url = row['epub_url'] as String?;
        if (url != null && url.isNotEmpty) return url;
      }
    } catch (_) {
      if (book.isPremium) rethrow; // offline / server problem: show the real reason
    }
    if (book.isPremium) throw const PremiumRequiredException();
    return book.fileUrl; // free books keep the built-in link as an offline-safe fallback
  }

  Future<Uint8List> _fromNetwork(Book book) async {
    final hit = _cache[book.id];
    if (hit != null) return hit;
    final url = await _resolveUrl(book);
    final res = await http
        .get(Uri.parse(url), headers: {'User-Agent': 'Readora/1.0'})
        .timeout(const Duration(seconds: 60));
    if (res.statusCode != 200) {
      throw Exception('Download failed (HTTP ${res.statusCode})');
    }
    _cache[book.id] = res.bodyBytes;
    return res.bodyBytes;
  }

  /// Forget books kept in memory (called on log out).
  void clearCache() => _cache.clear();
}
