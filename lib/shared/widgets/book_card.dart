import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/book.dart';
import '../../features/book/book_details_page.dart';
import 'book_cover.dart';

/// Cover + title + author.
///  - fill: false -> fixed [width] (used in horizontal lists)
///  - fill: true  -> fills the grid cell height (used in the Explore grid)
class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    this.width = 132,
    this.fill = false,
  });

  final Book book;
  final double width;
  final bool fill;

  static const double _ratio = 0.68; // cover width / height

  @override
  Widget build(BuildContext context) {
    final Widget cover;
    if (fill) {
      cover = Expanded(
        child: LayoutBuilder(
          builder: (context, box) {
            final w = math.min(box.maxWidth, box.maxHeight * _ratio);
            return Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: w,
                height: w / _ratio,
                child: BookCover(book: book),
              ),
            );
          },
        ),
      );
    } else {
      cover = SizedBox(
        width: width,
        height: width / _ratio,
        child: BookCover(book: book),
      );
    }

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        cover,
        const SizedBox(height: 8),
        Text(
          book.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600, height: 1.25),
        ),
        const SizedBox(height: 2),
        Text(
          book.author,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: context.muted),
        ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BookDetailsPage(book: book)),
      ),
      child: fill ? column : SizedBox(width: width, child: column),
    );
  }
}
