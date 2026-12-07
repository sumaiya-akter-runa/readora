import 'package:flutter/material.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/book.dart';
import '../../data/repositories/book_repository.dart';
import '../../shared/widgets/book_card.dart';
import '../../shared/widgets/common.dart';
import '../home/home_page.dart' show kCategories;

/// Lets Home ask Explore to open with a category / search text.
class ExploreRequest {
  const ExploreRequest({this.category, this.query, this.id = 0});
  final String? category;
  final String? query;
  final int id;
}

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, this.request = const ExploreRequest()});
  final ExploreRequest request;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final TextEditingController _q = TextEditingController();
  String _lang = 'all'; // all | bn | en
  String _access = 'all'; // all | free | premium
  String _category = 'all';
  String _sort = 'default'; // default | title | author

  @override
  void initState() {
    super.initState();
    _applyRequest();
  }

  void _applyRequest() {
    _category = widget.request.category ?? 'all';
    if (widget.request.query != null) _q.text = widget.request.query!;
  }

  @override
  void didUpdateWidget(ExplorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.request.id != oldWidget.request.id) {
      setState(_applyRequest);
    }
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  List<Book> get _filtered {
    final q = _q.text.trim().toLowerCase();
    final list = BookRepository.instance.books.where((b) {
      if (_lang != 'all' && b.language != _lang) return false;
      if (_category != 'all' && b.category != _category) return false;
      if (_access == 'free' && b.isPremium) return false;
      if (_access == 'premium' && !b.isPremium) return false;
      if (q.isNotEmpty &&
          !(b.title.toLowerCase().contains(q) ||
              b.author.toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList();
    if (_sort == 'title') {
      list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (_sort == 'author') {
      list.sort((a, b) => a.author.toLowerCase().compareTo(b.author.toLowerCase()));
    }
    return list;
  }

  Widget _chipRow(List<Widget> chips) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => chips[i],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    final filters = <Widget>[
      AppChip(
        label: '${context.tr('language')}: ${context.tr('filter_all')}',
        selected: _lang == 'all',
        onTap: () => setState(() => _lang = 'all'),
      ),
      if (BookRepository.instance.books.any((b) => b.language == 'bn'))
        AppChip(
          label: context.tr('lang_bn'),
          selected: _lang == 'bn',
          onTap: () => setState(() => _lang = 'bn'),
        ),
      if (BookRepository.instance.books.any((b) => b.language == 'en'))
        AppChip(
          label: context.tr('lang_en'),
          selected: _lang == 'en',
          onTap: () => setState(() => _lang = 'en'),
        ),
      AppChip(
        label: context.tr('filter_free'),
        selected: _access == 'free',
        onTap: () =>
            setState(() => _access = _access == 'free' ? 'all' : 'free'),
      ),
      AppChip(
        label: context.tr('filter_premium'),
        selected: _access == 'premium',
        onTap: () =>
            setState(() => _access = _access == 'premium' ? 'all' : 'premium'),
      ),
    ];

    final cats = <Widget>[
      AppChip(
        label: context.tr('cat_all'),
        selected: _category == 'all',
        onTap: () => setState(() => _category = 'all'),
      ),
      for (final c in kCategories)
        AppChip(
          label: context.tr('cat_$c'),
          selected: _category == c,
          onTap: () => setState(() => _category = c),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('explore_title')),
        actions: [
          PopupMenuButton<String>(
            tooltip: context.tr('sort_by'),
            icon: const Icon(Icons.sort),
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (ctx) => [
              for (final k in const ['default', 'title', 'author'])
                CheckedPopupMenuItem<String>(
                  value: k,
                  checked: _sort == k,
                  child: Text(ctx.tr('sort_$k')),
                ),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: appProgress,
        builder: (context, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: TextField(
                controller: _q,
                onChanged: (_) => setState(() {}),
                decoration: appInput(
                  context,
                  label: context.tr('search_hint'),
                  icon: Icons.search,
                  suffix: _q.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(_q.clear),
                        ),
                ),
              ),
            ),
            _chipRow(filters),
            const SizedBox(height: 8),
            _chipRow(cats),
            const SizedBox(height: 8),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.search_off,
                                size: 56, color: context.muted),
                            const SizedBox(height: 12),
                            Text(
                              context.tr('no_results'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.tr('try_other'),
                              textAlign: TextAlign.center,
                              style: TextStyle(color: context.muted),
                            ),
                          ],
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 18,
                        crossAxisSpacing: 16,
                        mainAxisExtent: 300,
                      ),
                      itemCount: list.length,
                      itemBuilder: (context, i) =>
                          BookCard(book: list[i], fill: true),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
