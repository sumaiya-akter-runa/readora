import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/book.dart';
import '../../data/repositories/book_repository.dart';
import '../../shared/widgets/animated_gradient_box.dart';
import '../../shared/widgets/book_card.dart';
import '../../shared/widgets/book_cover.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/goal_card.dart';
import '../../shared/widgets/gradient_progress_bar.dart';
import '../book/open_book.dart';
import '../subscription/pricing_page.dart';

const List<String> kCategories = [
  'novel',
  'science',
  'history',
  'selfhelp',
  'poetry',
  'philosophy',
  'children',
];

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onGoExplore});

  final void Function({String? category}) onGoExplore;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appAuth, appProgress, appGoals]),
      builder: (context, _) {
        final books = BookRepository.instance.books;
        final free = books.where((b) => !b.isPremium).toList();
        final premium = books.where((b) => b.isPremium).toList();
        final cont = appProgress.continueReading;

        // "Recommended": unread books in the categories you already read
        final started = appProgress.history.map((p) => p.bookId).toSet();
        final readCats = <String>{};
        for (final p in appProgress.history) {
          final b = BookRepository.instance.byId(p.bookId);
          if (b != null) readCats.add(b.category);
        }
        final recommended = books
            .where((b) => !started.contains(b.id) && readCats.contains(b.category))
            .take(8)
            .toList();

        return ListView(
          padding: EdgeInsets.zero,
          children: [
            _Header(onSearch: () => onGoExplore()),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: GoalCard(),
            ),
            if (cont.isNotEmpty) _ContinueCard(progress: cont.first),
            SectionTitle(title: context.tr('categories')),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: kCategories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) => AppChip(
                  label: context.tr('cat_${kCategories[i]}'),
                  selected: false,
                  onTap: () => onGoExplore(category: kCategories[i]),
                ),
              ),
            ),
            if (recommended.isNotEmpty) ...[
              SectionTitle(title: context.tr('recommended')),
              _BookRow(books: recommended),
            ],
            SectionTitle(title: context.tr('free_books')),
            _BookRow(books: free),
            SectionTitle(title: context.tr('premium_books')),
            _BookRow(books: premium),
            if (!appAuth.isPremium) const _PremiumPromo(),
            const SizedBox(height: 28),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSearch});
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final user = appAuth.user;
    final greeting = user == null
        ? context.tr('welcome')
        : '${context.tr('hi')}, ${user.name}';

    return AnimatedGradientBox(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 18,
        20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Readora',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (appAuth.isPremium) GoldBadge(label: context.tr('premium')),
            ],
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: onSearch,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.96),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, color: AppColors.iconGrey),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.tr('search_hint'),
                      style: const TextStyle(color: AppColors.hintText),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.progress});
  final ReadingProgress progress;

  @override
  Widget build(BuildContext context) {
    final book = BookRepository.instance.byId(progress.bookId);
    if (book == null) return const SizedBox.shrink();
    final pct = (progress.percent * 100).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('continue_reading'),
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => openBook(context, book),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.hairline),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 94,
                    child: BookCover(
                      book: book,
                      titleSize: 9,
                      showProgress: false,
                      radius: 8,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.muted),
                        ),
                        const SizedBox(height: 12),
                        GradientProgressBar(value: progress.percent),
                        const SizedBox(height: 6),
                        Text(
                          '${context.tr('page')} ${context.digits(progress.currentPage)} / ${context.digits(progress.totalPages)}  •  ${context.digits(pct)}% ${context.tr('read_percent')}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.play_circle_fill,
                      size: 38, color: AppColors.violet),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookRow extends StatelessWidget {
  const _BookRow({required this.books});
  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 290,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: books.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, i) => BookCard(book: books[i], width: 132),
      ),
    );
  }
}

class _PremiumPromo extends StatelessWidget {
  const _PremiumPromo();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
      child: AnimatedGradientBox(
        colors: AppColors.brandGradient,
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(Icons.workspace_premium,
                size: 44, color: AppColors.goldLight),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('unlock_all'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr('pricing_sub'),
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PricingPage()),
              ),
              child: Text(context.tr('go_premium'),
                  style: const TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
