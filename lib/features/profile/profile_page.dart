import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/book_repository.dart';
import '../../shared/widgets/animated_gradient_box.dart';
import '../../shared/widgets/book_cover.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/goal_card.dart';
import '../../shared/widgets/gradient_progress_bar.dart';
import '../auth/login_page.dart';
import '../book/open_book.dart';
import '../settings/settings_page.dart';
import '../subscription/pricing_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appAuth, appProgress]),
      builder: (context, _) {
        final user = appAuth.user;
        final history = appProgress.history;
        final until = appAuth.premiumUntil;

        return ListView(
          padding: EdgeInsets.zero,
          children: [
            AnimatedGradientBox(
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(28)),
              padding: EdgeInsets.fromLTRB(
                  24, MediaQuery.of(context).padding.top + 24, 24, 28),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: Colors.white,
                    child: Text(
                      (user?.name.isNotEmpty ?? false)
                          ? user!.name.substring(0, 1).toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? context.tr('guest'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? context.tr('login_for_more'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        if (appAuth.isPremium) ...[
                          const SizedBox(height: 8),
                          GoldBadge(label: context.tr('premium')),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _Stat(
                      value: context.digits(appProgress.started),
                      label: context.tr('books_started'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Stat(
                      value: context.digits(appProgress.finishedCount),
                      label: context.tr('books_finished'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Stat(
                      value: context.digits(appProgress.pagesRead),
                      label: context.tr('pages_read'),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: GoalCard(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.cs.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.hairline),
                ),
                child: Row(
                  children: [
                    Icon(
                      appAuth.isPremium
                          ? Icons.workspace_premium
                          : Icons.lock_open,
                      color: appAuth.isPremium
                          ? AppColors.premiumGold
                          : context.muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('subscription'),
                            style: TextStyle(color: context.muted, fontSize: 12),
                          ),
                          Text(
                            appAuth.isPremium
                                ? '${context.tr('premium_plan')} • ${context.tr('valid_until')} ${context.digits(until!.day)}/${context.digits(until.month)}/${context.digits(until.year)}'
                                : context.tr('free_plan'),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    if (!appAuth.isPremium)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const PricingPage()),
                        ),
                        child: Text(context.tr('go_premium')),
                      ),
                  ],
                ),
              ),
            ),
            SectionTitle(title: context.tr('reading_history')),
            if (history.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  context.tr('no_history'),
                  style: TextStyle(color: context.muted),
                ),
              )
            else
              for (final p in history)
                _HistoryTile(progress: p),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.settings_outlined,
                    label: context.tr('settings'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsPage()),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (appAuth.isPremium) ...[
                    _MenuTile(
                      icon: Icons.cancel_outlined,
                      label: context.tr('cancel_subscription'),
                      onTap: () async {
                        if (appAuth.useServer) {
                          // a real subscription is stopped in the store where it was bought
                          await showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              content: Text(ctx.tr('sub_manage_note')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(ctx.tr('sub_ok')),
                                ),
                              ],
                            ),
                          );
                          return;
                        }
                        final ok = await confirmDialog(
                          context,
                          message: context.tr('cancel_sub_q'),
                          confirmLabel: context.tr('confirm'),
                        );
                        if (ok) await appAuth.cancelSubscription();
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (user == null)
                    _MenuTile(
                      icon: Icons.login,
                      label: context.tr('login'),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                      ),
                    )
                  else ...[
                    _MenuTile(
                      icon: Icons.logout,
                      label: context.tr('logout'),
                      onTap: appAuth.logout,
                    ),
                    const SizedBox(height: 10),
                    _MenuTile(
                      icon: Icons.delete_outline,
                      label: context.tr('delete_account'),
                      onTap: () async {
                        final ok = await confirmDialog(
                          context,
                          message: context.tr('delete_q'),
                          confirmLabel: context.tr('delete'),
                          danger: true,
                        );
                        if (!ok) return;
                        try {
                          await deleteAccountAndData();
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(context.tr('delete_failed'))),
                            );
                          }
                          return;
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(context.tr('account_deleted'))),
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: context.cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.hairline),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.progress});
  final ReadingProgress progress;

  @override
  Widget build(BuildContext context) {
    final book = BookRepository.instance.byId(progress.bookId);
    if (book == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: GestureDetector(
        onTap: () => openBook(context, book),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.hairline),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 46,
                height: 66,
                child: BookCover(
                  book: book,
                  showProgress: false,
                  radius: 8,
                  titleSize: 6,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    GradientProgressBar(value: progress.percent, height: 6),
                    const SizedBox(height: 4),
                    Text(
                      progress.finished
                          ? context.tr('finished')
                          : '${context.tr('page')} ${context.digits(progress.currentPage)} / ${context.digits(progress.totalPages)}',
                      style: TextStyle(color: context.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: context.cs.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.hairline),
        ),
        child: Row(
          children: [
            Icon(icon, color: context.cs.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            Icon(Icons.chevron_right, color: context.muted),
          ],
        ),
      ),
    );
  }
}
