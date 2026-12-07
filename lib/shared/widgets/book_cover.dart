import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/state/app_state.dart';
import '../../data/models/book.dart';

/// Real cover image (book.coverUrl). While it loads, or if it fails, a
/// gradient cover with the title is shown. Fills whatever size the parent gives.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    this.titleSize = 13,
    this.showProgress = true,
    this.radius = 12,
  });

  final Book book;
  final double titleSize;
  final bool showProgress;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = showProgress ? appProgress.of(book.id) : null;
    return Semantics(
      label: book.title,
      image: true,
      child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: book.colors,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -24,
            bottom: -24,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Center(
              child: Text(
                book.title,
                textAlign: TextAlign.center,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: titleSize,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                ),
              ),
            ),
          ),
          if (book.coverUrl != null)
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: book.coverUrl!,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 300),
                placeholder: (_, __) => const _Pulse(),
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(width: 5, color: Colors.black.withOpacity(0.15)),
          ),
          if (book.isPremium)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: AppColors.goldGradient),
                ),
                child: const Icon(Icons.lock, size: 12, color: Colors.white),
              ),
            ),
          if (p != null && p.percent > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(
                value: p.percent,
                minHeight: 4,
                backgroundColor: Colors.black26,
                color: AppColors.goldLight,
              ),
            ),
        ],
      ),
      ),
    );
  }
}

/// Soft breathing shine shown while a cover loads (title stays visible).
class _Pulse extends StatefulWidget {
  const _Pulse();
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) =>
            ColoredBox(color: Colors.white.withOpacity(0.04 + 0.14 * _c.value)),
      );
}
