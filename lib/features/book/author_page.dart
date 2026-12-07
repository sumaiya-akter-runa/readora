import 'package:flutter/material.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../data/repositories/book_repository.dart';
import '../../shared/widgets/book_grid.dart';

/// All books by one author.
class AuthorPage extends StatelessWidget {
  const AuthorPage({super.key, required this.author});
  final String author;

  @override
  Widget build(BuildContext context) {
    final books =
        BookRepository.instance.books.where((b) => b.author == author).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('books_by').replaceAll('{name}', author)),
      ),
      body: ListenableBuilder(
        listenable: appProgress,
        builder: (context, _) => BookGrid(books: books),
      ),
    );
  }
}
