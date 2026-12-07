import 'package:flutter/material.dart';
import '../../core/state/app_state.dart';
import '../../data/models/book.dart';
import '../auth/login_page.dart';
import '../reader/epub_reader_page.dart';
import '../subscription/pricing_page.dart';

/// The Free vs Premium gate.
///   free book      -> allowed
///   premium book   -> login (if needed) -> pricing (if needed) -> allowed
/// Returns true when the user may read / download this book.
Future<bool> ensureAccess(BuildContext context, Book book) async {
  if (!book.isPremium) return true;
  if (!appAuth.isLoggedIn) {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (ok != true || !context.mounted) return false;
  }
  if (appAuth.useServer && !appAuth.isPremium) {
    await appAuth.refreshSubscription(); // maybe a payment was confirmed meanwhile
  }
  if (!appAuth.isPremium) {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PricingPage()),
    );
    if (ok != true || !context.mounted) return false;
  }
  return true;
}

/// Every "read" button calls this.
Future<void> openBook(BuildContext context, Book book) async {
  if (!await ensureAccess(context, book)) return;
  if (!context.mounted) return;
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => EpubReaderPage(book: book)),
  );
}
