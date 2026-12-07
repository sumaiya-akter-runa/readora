import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/network_error.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/book.dart';
import '../../data/services/book_file_service.dart';
import '../../data/repositories/book_repository.dart';
import '../../shared/widgets/book_card.dart';
import '../../shared/widgets/book_cover.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/gradient_progress_bar.dart';
import 'author_page.dart';
import 'open_book.dart';

class BookDetailsPage extends StatelessWidget {
  const BookDetailsPage({super.key, required this.book});
  final Book book;

  String _buttonLabel(BuildContext context, ReadingProgress? p) {
    if (book.isPremium && !appAuth.isLoggedIn) return context.tr('login_to_read');
    if (book.isPremium && !appAuth.isPremium) return context.tr('subscribe_to_read');
    if (p != null && !p.finished) return context.tr('continue_btn');
    return context.tr('read_now');
  }

  void _snack(BuildContext context, String key) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.tr(key))));
  }

  Future<void> _toggleWishlist(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final had = appWishlist.has(book.id);
    await appWishlist.toggle(book.id);
    if (context.mounted) {
      _snack(context, had ? 'wishlist_removed' : 'wishlist_added');
    }
  }

  Future<void> _onDownload(BuildContext context) async {
    if (appDownloads.has(book.id)) {
      await appDownloads.remove(book.id);
      if (context.mounted) _snack(context, 'download_removed');
      return;
    }
    if (!await ensureAccess(context, book)) return;
    if (!context.mounted) return;
    try {
      await BookFileService.instance.download(book);
      if (context.mounted) _snack(context, 'download_done');
    } catch (e) {
      if (context.mounted) {
        _snack(context,
            classifyError(e) == NetIssue.offline ? 'net_offline_snack' : 'download_failed');
      }
    }
  }

  Future<void> _editReview(BuildContext context) async {
    final existing = appReviews.of(book.id);
    final controller = TextEditingController(text: existing?.text ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr(existing == null ? 'write_review' : 'edit_review')),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 5,
          minLines: 3,
          decoration: appInput(ctx, label: ctx.tr('review_hint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('save')),
          ),
        ],
      ),
    );
    final text = controller.text;
    controller.dispose();
    if (ok == true) {
      await appReviews.save(book.id, existing?.stars ?? 0, text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [appAuth, appProgress, appWishlist, appDownloads, appReviews]),
      builder: (context, _) {
        final p = appProgress.of(book.id);
        final total = p?.totalPages ?? 0;
        final wished = appWishlist.has(book.id);
        final review = appReviews.of(book.id);
        final stars = review?.stars ?? 0;
        final similar = BookRepository.instance.books
            .where((b) => b.category == book.category && b.id != book.id)
            .take(8)
            .toList();

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: context.tr('tab_wishlist'),
                icon: Icon(wished ? Icons.favorite : Icons.favorite_border,
                    color: wished ? Colors.pinkAccent : Colors.white),
                onPressed: () => _toggleWishlist(context),
              ),
              if (appDownloads.available)
                appDownloads.isBusy(book.id)
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        ),
                      )
                    : IconButton(
                        tooltip: context.tr(appDownloads.has(book.id)
                            ? 'downloaded'
                            : 'download'),
                        icon: Icon(appDownloads.has(book.id)
                            ? Icons.download_done
                            : Icons.download_outlined),
                        onPressed: () => _onDownload(context),
                      ),
            ],
          ),
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: EdgeInsets.fromLTRB(
                  0,
                  MediaQuery.of(context).padding.top + kToolbarHeight,
                  0,
                  28,
                ),
                decoration: BoxDecoration(
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(32)),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [book.colors.first, book.colors.last],
                  ),
                ),
                child: Center(
                  child: SizedBox(
                    width: 150,
                    height: 220,
                    child: BookCover(
                      book: book,
                      titleSize: 18,
                      showProgress: false,
                      radius: 14,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => AuthorPage(author: book.author)),
                      ),
                      child: Text(
                        book.author,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: context.isDark
                                  ? AppColors.lavender
                                  : AppColors.violet,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Tag(
                          icon: Icons.translate,
                          text: context.tr(
                              book.language == 'bn' ? 'lang_bn' : 'lang_en'),
                        ),
                        _Tag(
                          icon: Icons.category_outlined,
                          text: context.tr('cat_${book.category}'),
                        ),
                        if (total > 0)
                          _Tag(
                            icon: Icons.menu_book_outlined,
                            text:
                                '${context.digits(total)} ${context.tr('pages')}',
                          ),
                        if (book.isPremium)
                          GoldBadge(label: context.tr('premium'))
                        else
                          _Tag(
                            icon: Icons.lock_open,
                            text: context.tr('free'),
                          ),
                      ],
                    ),
                    if (context.isBn && book.language == 'en') ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.cs.primary.withOpacity(0.09),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline,
                                size: 18, color: context.cs.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.tr('book_in_english'),
                                style: const TextStyle(fontSize: 13, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (p != null) ...[
                      const SizedBox(height: 24),
                      Text(
                        context.tr('your_progress'),
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      GradientProgressBar(value: p.percent),
                      const SizedBox(height: 6),
                      Text(
                        p.finished
                            ? context.tr('finished')
                            : '${context.tr('page')} ${context.digits(p.currentPage)} / ${context.digits(p.totalPages)}  •  ${context.digits((p.percent * 100).round())}%',
                        style: TextStyle(color: context.muted, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      context.tr('about_book'),
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      book.description,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(height: 1.6, color: context.muted),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      context.tr('rate_book'),
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          GestureDetector(
                            onTap: () => appReviews.save(
                                book.id, i == stars ? 0 : i, review?.text ?? ''),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Icon(
                                i <= stars ? Icons.star : Icons.star_border,
                                size: 34,
                                color: AppColors.premiumGold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (review != null && review.text.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(review.text, style: const TextStyle(height: 1.5)),
                    ],
                    TextButton(
                      onPressed: () => _editReview(context),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      child: Text(context.tr(
                          review == null || review.text.isEmpty
                              ? 'write_review'
                              : 'edit_review')),
                    ),
                    Text(
                      context.tr('review_note'),
                      style: TextStyle(color: context.muted, fontSize: 11.5),
                    ),
                    if (similar.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      Text(
                        context.tr('more_like_this'),
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 290,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: similar.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 14),
                          itemBuilder: (context, i) =>
                              BookCard(book: similar[i], width: 132),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: ElevatedButton.icon(
                onPressed: () => openBook(context, book),
                icon: Icon(
                  book.isPremium && !appAuth.isPremium
                      ? Icons.lock_outline
                      : Icons.menu_book,
                  size: 20,
                ),
                label: Text(_buttonLabel(context, p)),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: context.isDark ? AppColors.darkCard2 : AppColors.chipBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.cs.primary),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12.5)),
        ],
      ),
    );
  }
}
