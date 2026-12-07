import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../core/network_error.dart';
import '../../data/services/translate_service.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/book.dart';
import '../../data/services/book_file_service.dart';
import '../../shared/widgets/common.dart';
import 'epub_parser.dart';

class _Palette {
  const _Palette(this.bg, this.bar, this.fg);
  final Color bg;
  final Color bar;
  final Color fg;
}

_Palette _palette(String mode) {
  switch (mode) {
    case 'dark':
      return const _Palette(Color(0xFF121212), Color(0xFF1B1B1B), Color(0xFFD9D9D9));
    case 'sepia':
      return const _Palette(
          AppColors.sepiaBackground, AppColors.sepiaBar, AppColors.sepiaText);
    default:
      return const _Palette(Colors.white, Color(0xFFF6F6F8), Color(0xFF1A1A1A));
  }
}

/// EPUB reader.
///  - swipe left/right to turn pages ("page 12 / 840" are virtual pages)
///  - text size, serif/sans, Light / Dark / Sepia
///  - contents, bookmarks, search in book
///  - saves the page you are on and resumes from it
class EpubReaderPage extends StatefulWidget {
  const EpubReaderPage({super.key, required this.book});
  final Book book;

  @override
  State<EpubReaderPage> createState() => _EpubReaderPageState();
}

class _EpubReaderPageState extends State<EpubReaderPage>
    with WidgetsBindingObserver {
  ParsedEpub? _epub;
  Object? _error;
  PageController? _pc;
  final ItemScrollController _sc = ItemScrollController(); // scroll mode
  final ItemPositionsListener _pos = ItemPositionsListener.create();
  int _page = 0;
  double? _drag;
  Timer? _saveTimer;
  List<String>? _texts;
  static bool _hintShown = false; // the Bangla hint shows once per app start
  Timer? _tick; // adds reading time to the daily goal + streak
  DateTime _lastActive = DateTime.now();
  bool _foreground = true;
  bool _bars = true; // tap the middle of a page to hide / show the bars
  List<int> _cum = []; // characters before each page (for "min left")

  int get _total => _epub?.pages.length ?? 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable().catchError((_) {}); // screen stays on while reading
    // every 10 s: count reading time, only if the app is open and you scrolled or
    // tapped in the last 90 s (so leaving the phone on the table does not count)
    _tick = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_epub != null &&
          _foreground &&
          DateTime.now().difference(_lastActive).inSeconds < 90) {
        appGoals.addSeconds(10);
      }
    });
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    _saveTimer?.cancel();
    _pos.itemPositions.removeListener(_onScrollPos);
    _pc?.dispose();
    WakelockPlus.disable().catchError((_) {});
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.paused) _saveNow();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _epub = null;
    });
    try {
      final bytes = await BookFileService.instance.fetch(widget.book);
      final parsed = await parseEpub(bytes);
      if (!mounted) return;
      final saved = appProgress.of(widget.book.id);
      var start = (saved == null || saved.finished) ? 0 : saved.currentPage - 1;
      start = start.clamp(0, parsed.pages.length - 1).toInt();
      _pc?.dispose();
      var run = 0;
      _cum = [
        for (final pg in parsed.pages)
          () {
            final before = run;
            run += pg.blocks.fold<int>(0, (a, b) => a + b.plain.length);
            return before;
          }(),
        run, // last item = total characters
      ];
      setState(() {
        _epub = parsed;
        _page = start;
        _pc = PageController(initialPage: start);
      });
      _pos.itemPositions.removeListener(_onScrollPos);
      _pos.itemPositions.addListener(_onScrollPos);
      if (appSettings.lang == 'bn' && widget.book.language == 'en' && !_hintShown) {
        _hintShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr('book_in_english')),
            duration: const Duration(seconds: 6),
          ));
        });
      }
      if (saved == null) _saveNow(); // shows in Continue reading before the first swipe
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  /// Scroll mode: the page at the top of the screen is the current page.
  void _onScrollPos() {
    _lastActive = DateTime.now();
    if (!appSettings.scrollMode || _epub == null) return;
    final visible = _pos.itemPositions.value
        .where((p) => p.itemTrailingEdge > 0.08)
        .toList();
    if (visible.isEmpty) return;
    final top = visible.reduce((a, b) => a.index < b.index ? a : b).index;
    if (top == _page) return;
    setState(() => _page = top);
    _scheduleSave();
  }

  void _setScrollMode(bool v) {
    if (v == appSettings.scrollMode) return;
    _pc?.dispose();
    _pc = PageController(initialPage: _page); // swipe mode starts where you are
    appSettings.setScrollMode(v);
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), _saveNow);
  }

  void _saveNow() {
    _saveTimer?.cancel();
    if (_epub == null) return;
    appProgress.update(widget.book.id, _page + 1, _total);
  }

  void _jumpTo(int page) {
    if (appSettings.scrollMode) {
      if (_sc.isAttached) _sc.jumpTo(index: page.clamp(0, _total - 1).toInt());
      return;
    }
    final c = _pc;
    if (c == null || !c.hasClients) return;
    c.jumpToPage(page.clamp(0, _total - 1).toInt());
  }

  // ------------------------------------------------------------ text styles
  TextStyle _baseStyle(_Palette pal) {
    final s = TextStyle(
      fontSize: appSettings.fontSize,
      height: appSettings.lineHeight,
      color: pal.fg,
    );
    return appSettings.fontSerif ? GoogleFonts.lora(textStyle: s) : s;
  }

  Widget _plainBlock(EpubBlock b, TextStyle base) {
    final align = appSettings.justify ? TextAlign.justify : TextAlign.start;
    final spans = <InlineSpan>[
      for (final r in b.runs)
        TextSpan(
          text: r.text,
          style: TextStyle(
            fontWeight: r.bold ? FontWeight.w700 : null,
            fontStyle: r.italic ? FontStyle.italic : null,
          ),
        ),
    ];
    final size = base.fontSize ?? 18;
    switch (b.kind) {
      case 'h1':
        return Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 18),
          child: Text.rich(TextSpan(
            style: base.copyWith(
                fontSize: size * 1.45, fontWeight: FontWeight.w700, height: 1.3),
            children: spans,
          )),
        );
      case 'h2':
        return Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 14),
          child: Text.rich(TextSpan(
            style: base.copyWith(
                fontSize: size * 1.2, fontWeight: FontWeight.w700, height: 1.35),
            children: spans,
          )),
        );
      case 'quote':
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: (base.color ?? Colors.grey).withOpacity(0.3), width: 3),
            ),
          ),
          child: Text.rich(
            TextSpan(
              style: base.copyWith(fontStyle: FontStyle.italic),
              children: spans,
            ),
            textAlign: align,
          ),
        );
      default:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text.rich(TextSpan(style: base, children: spans), textAlign: align),
        );
    }
  }

  /// Block + long-press menu (highlight / note / look up) + highlight colour.
  Widget _blockWidget(EpubBlock b, TextStyle base, int page, int idx) {
    final mark = appHighlights.get(widget.book.id, page, idx);
    Widget w = _plainBlock(b, base);
    if (mark != null) {
      w = Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        decoration: BoxDecoration(
          color: mark.highlight
              ? AppColors.goldLight.withOpacity(0.35)
              : null,
          borderRadius: BorderRadius.circular(8),
          border: mark.note.isNotEmpty
              ? Border(left: BorderSide(color: AppColors.violet, width: 3))
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            w,
            if (mark.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '✎ ${mark.note}',
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: AppColors.violet,
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () => _blockMenu(page, idx),
      child: w,
    );
  }

  void _blockMenu(int page, int idx) {
    final id = widget.book.id;
    final mark = appHighlights.get(id, page, idx);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.highlight,
                  color: (mark?.highlight ?? false) ? AppColors.premiumGold : null),
              title: Text(ctx.tr((mark?.highlight ?? false)
                  ? 'remove_highlight'
                  : 'highlight')),
              onTap: () {
                Navigator.pop(ctx);
                appHighlights.set(id, page, idx,
                    highlight: !(mark?.highlight ?? false));
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text(ctx.tr((mark?.note.isNotEmpty ?? false)
                  ? 'edit_note'
                  : 'add_note')),
              onTap: () {
                Navigator.pop(ctx);
                _editNote(page, idx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.g_translate),
              title: Text(ctx.tr('translate_bn')),
              onTap: () {
                Navigator.pop(ctx);
                final blocks = _epub?.pages[page].blocks;
                if (blocks != null && idx < blocks.length) {
                  _openTranslate(blocks[idx].plain);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text(ctx.tr('define_word')),
              onTap: () {
                Navigator.pop(ctx);
                _openDefine();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editNote(int page, int idx) async {
    final id = widget.book.id;
    final c = TextEditingController(
        text: appHighlights.get(id, page, idx)?.note ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('add_note')),
        content: TextField(
          controller: c,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          decoration: appInput(ctx, label: ctx.tr('note_hint')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('save'))),
        ],
      ),
    );
    final text = c.text.trim();
    c.dispose();
    if (ok == true) await appHighlights.set(id, page, idx, note: text);
  }

  void _openTranslate(String text) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TranslateSheet(text: text),
    );
  }

  void _openDefine() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _DefineSheet(),
    );
  }

  // ---------------------------------------------------------------- sheets
  void _openContents() {
    final epub = _epub;
    if (epub == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.7,
        child: DefaultTabController(
          length: 3,
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: ctx.tr('contents')),
                  Tab(text: ctx.tr('bookmarks')),
                  Tab(text: ctx.tr('highlights')),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    ListView.builder(
                      itemCount: epub.toc.length,
                      itemBuilder: (_, i) {
                        final e = epub.toc[i];
                        return ListTile(
                          title: Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                          trailing: Text(
                            ctx.digits(e.page + 1),
                            style: TextStyle(color: ctx.muted),
                          ),
                          selected: _page >= e.page &&
                              (i == epub.toc.length - 1 || _page < epub.toc[i + 1].page),
                          onTap: () {
                            Navigator.pop(ctx);
                            _jumpTo(e.page);
                          },
                        );
                      },
                    ),
                    ListenableBuilder(
                      listenable: appBookmarks,
                      builder: (context, _) {
                        final marks = appBookmarks.of(widget.book.id);
                        if (marks.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                context.tr('no_bookmarks'),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: context.muted),
                              ),
                            ),
                          );
                        }
                        return ListView(
                          children: [
                            for (final m in marks)
                              ListTile(
                                leading: const Icon(Icons.bookmark, color: AppColors.violet),
                                title: Text('${context.tr('page')} ${context.digits(m + 1)}'),
                                subtitle: Text(
                                  m < epub.pages.length
                                      ? epub.pages[m].blocks.first.plain
                                      : '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () =>
                                      appBookmarks.toggle(widget.book.id, m),
                                ),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  _jumpTo(m);
                                },
                              ),
                          ],
                        );
                      },
                    ),
                    ListenableBuilder(
                      listenable: appHighlights,
                      builder: (context, _) {
                        final marks = appHighlights.of(widget.book.id);
                        if (marks.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                context.tr('no_highlights'),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: context.muted),
                              ),
                            ),
                          );
                        }
                        return ListView(
                          children: [
                            for (final e in marks)
                              Builder(builder: (_) {
                                final parts = e.key.split(':');
                                final pg = int.tryParse(parts[0]) ?? 0;
                                final bi = int.tryParse(parts[1]) ?? 0;
                                final ok = pg < epub.pages.length &&
                                    bi < epub.pages[pg].blocks.length;
                                return ListTile(
                                  leading: Icon(
                                    e.value.highlight
                                        ? Icons.highlight
                                        : Icons.edit_note,
                                    color: AppColors.premiumGold,
                                  ),
                                  title: Text(
                                    ok ? epub.pages[pg].blocks[bi].plain : '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    e.value.note.isEmpty
                                        ? '${context.tr('page')} ${context.digits(pg + 1)}'
                                        : '✎ ${e.value.note}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.close, size: 18),
                                    onPressed: () => appHighlights.set(
                                        widget.book.id, pg, bi,
                                        highlight: false, note: ''),
                                  ),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _jumpTo(pg);
                                  },
                                );
                              }),
                          ],
                        );
                      },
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

  void _openDisplay() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: appSettings,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: SingleChildScrollView(
           child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // live preview: shows exactly how the book text will look
              Builder(builder: (_) {
                final pal = _palette(appSettings.readerMode);
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: pal.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.hairline),
                  ),
                  child: Text(
                    context.tr('font_preview'),
                    textAlign:
                        appSettings.justify ? TextAlign.justify : TextAlign.start,
                    style: _baseStyle(pal),
                  ),
                );
              }),
              const SizedBox(height: 16),
              Text(
                  '${context.tr('font_size')}: ${context.digits(appSettings.fontSize.round())}'
                  '${(appSettings.fontSize - 18).abs() < 0.5 ? '  (${context.tr('rec_default')})' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final e in [
                    ('size_small', 16.0),
                    ('size_medium', 18.0),
                    ('size_large', 21.0),
                    ('size_xl', 25.0),
                  ])
                    ChoiceChip(
                      label: Text(context.tr(e.$1)),
                      selected: (appSettings.fontSize - e.$2).abs() < 1,
                      onSelected: (_) => appSettings.setFontSize(e.$2),
                    ),
                ],
              ),
              Row(
                children: [
                  const Text('A', style: TextStyle(fontSize: 14)),
                  Expanded(
                    child: Slider(
                      min: 14,
                      max: 30,
                      divisions: 8,
                      value: appSettings.fontSize.clamp(14.0, 30.0).toDouble(),
                      onChanged: appSettings.setFontSize,
                    ),
                  ),
                  const Text('A', style: TextStyle(fontSize: 26)),
                ],
              ),
              const SizedBox(height: 8),
              Text(context.tr('font_style'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: true, label: Text(context.tr('serif'))),
                  ButtonSegment(value: false, label: Text(context.tr('sans'))),
                ],
                selected: {appSettings.fontSerif},
                onSelectionChanged: (s) => appSettings.setFontSerif(s.first),
              ),
              const SizedBox(height: 18),
              Text(context.tr('reading_mode'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 'light', label: Text(context.tr('mode_light'))),
                  ButtonSegment(value: 'dark', label: Text(context.tr('mode_dark'))),
                  ButtonSegment(value: 'sepia', label: Text(context.tr('mode_sepia'))),
                ],
                selected: {appSettings.readerMode},
                onSelectionChanged: (s) => appSettings.setReaderMode(s.first),
              ),
              const SizedBox(height: 18),
              Text(context.tr('line_spacing'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Slider(
                min: 1.3,
                max: 2.1,
                divisions: 8,
                value: appSettings.lineHeight.clamp(1.3, 2.1).toDouble(),
                onChanged: appSettings.setLineHeight,
              ),
              Text(context.tr('margins'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Slider(
                min: 12,
                max: 48,
                divisions: 9,
                value: appSettings.margin.clamp(12.0, 48.0).toDouble(),
                onChanged: appSettings.setMargin,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('justify_text')),
                value: appSettings.justify,
                onChanged: appSettings.setJustify,
              ),
              Text(context.tr('reader_hint'),
                  style: TextStyle(color: context.muted, fontSize: 12)),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: appSettings.resetReading,
                  icon: const Icon(Icons.restart_alt),
                  label: Text(context.tr('reset_reading')),
                ),
              ),
            ],
           ),
          ),
        ),
      ),
    );
  }

  void _openSearch() {
    final epub = _epub;
    if (epub == null) return;
    _texts ??= [
      for (final p in epub.pages) p.blocks.map((b) => b.plain).join(' '),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _SearchSheet(
        texts: _texts!,
        onPick: (i) {
          Navigator.pop(ctx);
          _jumpTo(i);
        },
      ),
    );
  }

  void _toggleBars() {
    _lastActive = DateTime.now();
    setState(() => _bars = !_bars);
    SystemChrome.setEnabledSystemUIMode(
        _bars ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  String _chapterAt(int page) {
    final toc = _epub?.toc ?? const <TocEntry>[];
    var title = '';
    for (final e in toc) {
      if (e.page <= page) title = e.title;
    }
    return title;
  }

  /// Rough reading time left at 200 words per minute (about 1140 characters).
  int _minutesLeft() {
    if (_cum.length < 2 || _page >= _cum.length - 1) return 0;
    final left = _cum.last - _cum[_page];
    return (left / 1140).ceil();
  }

  Future<void> _toggleBookmark() async {
    HapticFeedback.lightImpact();
    final had = appBookmarks.has(widget.book.id, _page);
    await appBookmarks.toggle(widget.book.id, _page);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 1),
        content: Text(context.tr(had ? 'bookmark_removed' : 'bookmark_added')),
      ));
  }

  // ----------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) _saveNow();
      },
      child: ListenableBuilder(
        listenable: Listenable.merge([appSettings, appBookmarks, appHighlights]),
        builder: (context, _) {
          final pal = _palette(appSettings.readerMode);
          final ready = _epub != null && _pc != null;
          final marked = appBookmarks.has(widget.book.id, _page);

          return Scaffold(
            backgroundColor: pal.bg,
            appBar: (ready && !_bars)
                ? null
                : AppBar(
              backgroundColor: pal.bar,
              foregroundColor: pal.fg,
              elevation: 0.5,
              title: Text(
                widget.book.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: pal.fg, fontSize: 16),
              ),
              actions: ready
                  ? [
                      IconButton(
                        tooltip: context.tr('search_in_book'),
                        icon: const Icon(Icons.search),
                        onPressed: _openSearch,
                      ),
                      IconButton(
                        tooltip: context.tr('bookmarks'),
                        icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border,
                            color: marked ? AppColors.premiumGold : null),
                        onPressed: _toggleBookmark,
                      ),
                      IconButton(
                        tooltip: context.tr('contents'),
                        icon: const Icon(Icons.list),
                        onPressed: _openContents,
                      ),
                      IconButton(
                        tooltip: context.tr('display_settings'),
                        icon: const Icon(Icons.text_fields),
                        onPressed: _openDisplay,
                      ),
                    ]
                  : null,
            ),
            body: _buildBody(context, pal),
            bottomNavigationBar: (ready && _bars) ? _bottomBar(context, pal) : null,
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, _Palette pal) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Builder(builder: (_) {
                final issue = classifyError(_error!);
                final offline =
                    issue == NetIssue.offline || issue == NetIssue.timeout;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      issue == NetIssue.premium
                          ? Icons.lock_outline_rounded
                          : offline
                              ? Icons.wifi_off_rounded
                              : Icons.error_outline_rounded,
                      size: 56,
                      color: pal.fg.withOpacity(0.55),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.tr(netTitleKey(issue)),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: pal.fg,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr(netMessageKey(issue)),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: pal.fg.withOpacity(0.7), height: 1.45),
                    ),
                    if (issue == NetIssue.offline) ...[
                      const SizedBox(height: 10),
                      Text(
                        context.tr('net_offline_tip'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: pal.fg.withOpacity(0.5),
                            fontSize: 12.5,
                            height: 1.4),
                      ),
                    ],
                  ],
                );
              }),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: const Size(160, 48)),
                onPressed: _load,
                child: Text(context.tr('retry')),
              ),
            ],
          ),
        ),
      );
    }
    final epub = _epub;
    final pc = _pc;
    if (epub == null || pc == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(context.tr('loading_book'), style: TextStyle(color: pal.fg)),
          ],
        ),
      );
    }

    final base = _baseStyle(pal);
    if (appSettings.scrollMode) {
      // one long scroll: the whole book from first to last page
      final last = epub.pages.length - 1;
      return ScrollablePositionedList.builder(
        key: const ValueKey('scroll'),
        itemScrollController: _sc,
        itemPositionsListener: _pos,
        initialScrollIndex: _page.clamp(0, last).toInt(),
        itemCount: epub.pages.length,
        itemBuilder: (context, i) => GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _toggleBars,
          child: Padding(
            padding: EdgeInsets.fromLTRB(appSettings.margin, i == 0 ? 20 : 0,
                appSettings.margin, i == last ? 72 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var k = 0; k < epub.pages[i].blocks.length; k++)
                  _blockWidget(epub.pages[i].blocks[k], base, i, k),
                if (i == last) ...[
                  const SizedBox(height: 28),
                  Center(
                    child: Text(
                      context.tr('the_end'),
                      style: TextStyle(
                          fontSize: 12.5, color: pal.fg.withOpacity(0.45)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return PageView.builder(
      key: const ValueKey('pages'),
      controller: pc,
      itemCount: epub.pages.length,
      onPageChanged: (i) {
        _lastActive = DateTime.now();
        setState(() => _page = i);
        _scheduleSave();
      },
      itemBuilder: (context, i) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _toggleBars,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(appSettings.margin, 20, appSettings.margin, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var k = 0; k < epub.pages[i].blocks.length; k++)
                _blockWidget(epub.pages[i].blocks[k], base, i, k),
              const SizedBox(height: 28),
              Center(
                child: Text(
                  i < epub.pages.length - 1
                      ? '${context.tr('swipe_next')}  →'
                      : context.tr('the_end'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: pal.fg.withOpacity(0.45),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar(BuildContext context, _Palette pal) {
    final max = _total > 1 ? (_total - 1).toDouble() : 1.0;
    final value = (_drag ?? _page.toDouble()).clamp(0.0, max).toDouble();
    final percent = _total == 0 ? 0 : (((_page + 1) / _total) * 100).round();
    return Container(
      color: pal.bar,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _chapterAt(_page),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: pal.fg.withOpacity(0.7), fontSize: 12),
                    ),
                  ),
                  Text(
                    '${context.digits(_minutesLeft())} ${context.tr('min_left')}',
                    style: TextStyle(
                        color: pal.fg.withOpacity(0.7), fontSize: 12),
                  ),
                ],
              ),
              Row(
            children: [
              Text(
                '${context.digits(_page + 1)} / ${context.digits(_total)}',
                style: TextStyle(
                    color: pal.fg, fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Expanded(
                child: Slider(
                  min: 0,
                  max: max,
                  value: value,
                  activeColor: AppColors.violet,
                  inactiveColor: pal.fg.withOpacity(0.2),
                  onChanged: _total > 1 ? (v) => setState(() => _drag = v) : null,
                  onChangeEnd: (v) {
                    setState(() => _drag = null);
                    _jumpTo(v.round());
                  },
                ),
              ),
              Text(
                '${context.digits(percent)}%',
                style: TextStyle(color: pal.fg.withOpacity(0.7), fontSize: 13),
              ),
            ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ dictionary
/// Word look-up with the free dictionaryapi.dev service (English words).
class _DefineSheet extends StatefulWidget {
  const _DefineSheet();

  @override
  State<_DefineSheet> createState() => _DefineSheetState();
}

class _DefineSheetState extends State<_DefineSheet> {
  final TextEditingController _c = TextEditingController();
  bool _busy = false;
  String? _result;
  String? _bn;
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _lookup(String raw) async {
    final w = raw.trim().toLowerCase();
    if (w.isEmpty) return;
    setState(() {
      _busy = true;
      _result = null;
      _bn = null;
      _error = null;
    });
    String? result;
    String? error;
    String? bnMeaning;
    try {
      final res = await http
          .get(Uri.parse(
              'https://api.dictionaryapi.dev/api/v2/entries/en/${Uri.encodeComponent(w)}'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 404) {
        error = 'no_definition';
      } else if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as List<dynamic>;
        final buf = StringBuffer();
        var shown = 0;
        for (final entry in data) {
          for (final m in (entry['meanings'] as List<dynamic>? ?? [])) {
            final defs = m['definitions'] as List<dynamic>? ?? [];
            if (defs.isEmpty || shown >= 4) continue;
            buf.writeln('${m['partOfSpeech']}: ${defs.first['definition']}');
            buf.writeln();
            shown++;
          }
        }
        result = buf.toString().trim();
        if (result.isEmpty) {
          error = 'no_definition';
        } else {
          try {
            final t = (await TranslateService.translate(w)).text.trim();
            if (t.isNotEmpty && t.toLowerCase() != w) bnMeaning = t;
          } catch (_) {} // the English meaning is still shown
        }
      } else {
        error = 'lookup_failed';
      }
    } catch (e) {
      error = classifyError(e) == NetIssue.offline
          ? 'net_offline_snack'
          : 'lookup_failed';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
      _bn = bnMeaning;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _c,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onSubmitted: _lookup,
            decoration: appInput(
              context,
              label: context.tr('word_hint'),
              icon: Icons.translate,
            ),
          ),
          const SizedBox(height: 16),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (_error != null)
            Text(context.tr(_error!), style: TextStyle(color: context.muted)),
          if (_bn != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '${context.tr('bangla_meaning')}: $_bn',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          if (_result != null)
            Flexible(
              child: SingleChildScrollView(
                child: Text(_result!, style: const TextStyle(height: 1.5)),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ search sheet
class _Hit {
  final int page;
  final String snippet;
  const _Hit(this.page, this.snippet);
}

class _SearchSheet extends StatefulWidget {
  const _SearchSheet({required this.texts, required this.onPick});
  final List<String> texts;
  final void Function(int page) onPick;

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  final TextEditingController _c = TextEditingController();
  List<_Hit>? _hits;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _run(String query) {
    final q = query.trim().toLowerCase();
    if (q.length < 2) {
      setState(() => _hits = null);
      return;
    }
    final hits = <_Hit>[];
    for (var i = 0; i < widget.texts.length && hits.length < 60; i++) {
      final t = widget.texts[i];
      final at = t.toLowerCase().indexOf(q);
      if (at < 0) continue;
      final from = (at - 40).clamp(0, t.length).toInt();
      final to = (at + q.length + 60).clamp(0, t.length).toInt();
      hits.add(_Hit(i, '${from > 0 ? '…' : ''}${t.substring(from, to)}…'));
    }
    setState(() => _hits = hits);
  }

  @override
  Widget build(BuildContext context) {
    final hits = _hits;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: TextField(
                controller: _c,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: _run,
                decoration: appInput(
                  context,
                  label: context.tr('search_in_book'),
                  icon: Icons.search,
                ),
              ),
            ),
            Expanded(
              child: hits == null
                  ? const SizedBox.shrink()
                  : hits.isEmpty
                      ? Center(child: Text(context.tr('no_matches')))
                      : ListView.separated(
                          itemCount: hits.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) => ListTile(
                            title: Text(
                              hits[i].snippet,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Text(
                              '${context.tr('page')} ${context.digits(hits[i].page + 1)}',
                              style: TextStyle(color: context.muted, fontSize: 12),
                            ),
                            onTap: () => widget.onPick(hits[i].page),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}


// ------------------------------------------------------------ translation
/// Shows a paragraph in Bangla (machine translation, approximate).
class _TranslateSheet extends StatefulWidget {
  const _TranslateSheet({required this.text});
  final String text;

  @override
  State<_TranslateSheet> createState() => _TranslateSheetState();
}

class _TranslateSheetState extends State<_TranslateSheet> {
  bool _busy = true;
  TranslateResult? _result;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    TranslateResult? r;
    String? err;
    try {
      r = await TranslateService.translate(widget.text);
    } on TranslateLimitException {
      err = 'translate_limit';
    } catch (e) {
      err = classifyError(e) == NetIssue.offline
          ? 'net_offline_snack'
          : 'net_other_msg';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = r;
      _errorKey = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_busy)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5)),
                        const SizedBox(width: 12),
                        Text(context.tr('translating')),
                      ],
                    ),
                  ),
                if (_errorKey != null) ...[
                  Text(context.tr(_errorKey!),
                      style: TextStyle(color: context.muted, height: 1.4)),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _run,
                    icon: const Icon(Icons.refresh),
                    label: Text(context.tr('retry')),
                  ),
                ],
                if (_result != null) ...[
                  SelectableText(
                    _result!.text,
                    style: const TextStyle(fontSize: 18, height: 1.7),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _result!.truncated
                        ? '${context.tr('translate_truncated')} ${context.tr('machine_translation_note')}'
                        : context.tr('machine_translation_note'),
                    style: TextStyle(color: context.muted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
