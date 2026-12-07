import 'package:flutter/material.dart';
import '../../data/models/book.dart';
import 'book_card.dart';

/// 2-column grid of books (Library, Author page).
class BookGrid extends StatelessWidget {
  const BookGrid({super.key, required this.books});
  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 18,
        crossAxisSpacing: 16,
        mainAxisExtent: 300,
      ),
      itemCount: books.length,
      itemBuilder: (context, i) => BookCard(book: books[i], fill: true),
    );
  }
}
