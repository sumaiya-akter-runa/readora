import 'package:flutter/material.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/book.dart';
import '../../data/repositories/book_repository.dart';
import '../../shared/widgets/book_grid.dart';

/// My books: Reading / Finished / Wishlist / Downloads.
class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  List<Book> _fromIds(Iterable<String> ids) {
    final repo = BookRepository.instance;
    return [
      for (final id in ids)
        if (repo.byId(id) != null) repo.byId(id)!,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('nav_library')),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: context.tr('tab_reading')),
              Tab(text: context.tr('tab_finished')),
              Tab(text: context.tr('tab_wishlist')),
              Tab(text: context.tr('tab_downloads')),
            ],
          ),
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([appProgress, appWishlist, appDownloads]),
          builder: (context, _) {
            final reading =
                _fromIds(appProgress.continueReading.map((p) => p.bookId));
            final finished = _fromIds(
              appProgress.history.where((p) => p.finished).map((p) => p.bookId),
            );
            final wish = _fromIds(appWishlist.ids);
            final downloads = _fromIds(appDownloads.ids);

            return TabBarView(
              children: [
                _Tab(books: reading, icon: Icons.menu_book_outlined, emptyKey: 'empty_reading'),
                _Tab(books: finished, icon: Icons.check_circle_outline, emptyKey: 'empty_finished'),
                _Tab(books: wish, icon: Icons.favorite_border, emptyKey: 'empty_wishlist'),
                _Tab(books: downloads, icon: Icons.download_outlined, emptyKey: 'empty_downloads'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.books, required this.icon, required this.emptyKey});
  final List<Book> books;
  final IconData icon;
  final String emptyKey;

  @override
  Widget build(BuildContext context) {
    if (books.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: context.muted),
              const SizedBox(height: 12),
              Text(
                context.tr(emptyKey),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted),
              ),
            ],
          ),
        ),
      );
    }
    return BookGrid(books: books);
  }
}
