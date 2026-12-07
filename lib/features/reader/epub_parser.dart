import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

/// Turns an .epub file into "virtual pages" of plain styled text.
/// An EPUB is a zip: container.xml -> .opf (reading order) -> xhtml chapters.
/// Runs in a background isolate so the UI does not freeze.

class TextRun {
  final String text;
  final bool bold;
  final bool italic;
  const TextRun(this.text, this.bold, this.italic);
}

class EpubBlock {
  final String kind; // 'h1' | 'h2' | 'p' | 'quote'
  final List<TextRun> runs;
  final String? chapterTitle; // set when a chapter starts at this block
  final String plain;
  EpubBlock(this.kind, this.runs, {this.chapterTitle})
      : plain = runs.map((r) => r.text).join();
}

class EpubPage {
  final List<EpubBlock> blocks;
  EpubPage(this.blocks);
}

class TocEntry {
  final String title;
  final int page; // 0-based
  const TocEntry(this.title, this.page);
}

class ParsedEpub {
  final List<EpubPage> pages;
  final List<TocEntry> toc;
  ParsedEpub(this.pages, this.toc);
}

Future<ParsedEpub> parseEpub(Uint8List bytes) => compute(_parseSync, bytes);

// characters per virtual page. A page is about 2 screens tall: scroll down to
// read it, then swipe left for the next one.
const int _pageChars = 3200;

const Set<String> _skip = {
  'script', 'style', 'img', 'svg', 'head', 'nav', 'title', 'meta', 'link',
  'image', 'audio', 'video',
};
const Set<String> _leaf = {
  'p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'li', 'pre', 'dt', 'dd',
  'figcaption', 'caption',
};
const Set<String> _container = {
  'div', 'section', 'article', 'body', 'ul', 'ol', 'dl', 'main', 'aside',
  'header', 'footer', 'figure', 'table', 'tbody', 'thead', 'tfoot', 'tr',
  'td', 'th', 'center', 'blockquote', 'form', 'fieldset', 'details',
  'summary', 'address',
};

class _Ctx {
  final Map<String, String> wanted; // element id -> chapter title
  String? pending; // chapter title waiting for the next block
  _Ctx(this.wanted, this.pending);
}

String _dec(String s) {
  try {
    return Uri.decodeFull(s);
  } catch (_) {
    return s;
  }
}

String _join(String baseDir, String rel) {
  final parts = <String>[
    if (baseDir.isNotEmpty) ...baseDir.split('/'),
  ];
  for (final seg in rel.split('/')) {
    if (seg == '..') {
      if (parts.isNotEmpty) parts.removeLast();
    } else if (seg != '.' && seg.isNotEmpty) {
      parts.add(seg);
    }
  }
  return parts.join('/');
}

String _collapse(String s) => s.replaceAll(RegExp(r'\s+'), ' ');

ParsedEpub _parseSync(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final files = <String, ArchiveFile>{};
  for (final f in archive.files) {
    if (f.isFile) files[f.name] = f;
  }

  String? readText(String path) {
    final f = files[path] ?? files[_dec(path)];
    if (f == null) return null;
    var text = utf8.decode(f.content as List<int>, allowMalformed: true);
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    return text;
  }

  // 1. container.xml -> path of the .opf file
  final container = readText('META-INF/container.xml');
  if (container == null) {
    throw const FormatException('Not a valid EPUB (container.xml missing)');
  }
  final opfPath =
      html_parser.parse(container).querySelector('rootfile')?.attributes['full-path'];
  if (opfPath == null) {
    throw const FormatException('Not a valid EPUB (no package file)');
  }
  final opfDir =
      opfPath.contains('/') ? opfPath.substring(0, opfPath.lastIndexOf('/')) : '';
  final opf = html_parser.parse(readText(opfPath) ?? '');

  // 2. manifest (id -> item) and spine (reading order)
  final manifest = <String, dom.Element>{};
  for (final it in opf.querySelectorAll('item')) {
    final id = it.attributes['id'];
    if (id != null) manifest[id] = it;
  }
  final spine = <String>[];
  for (final r in opf.querySelectorAll('itemref')) {
    final item = manifest[r.attributes['idref']];
    final href = item?.attributes['href'];
    if (href != null) spine.add(href);
  }

  // 3. table of contents: 'path' or 'path#fragment' -> title
  final toc = <String, String>{};
  void addToc(String tocDir, String? src, String? title) {
    if (src == null || title == null) return;
    final t = _collapse(title).trim();
    if (t.isEmpty) return;
    final hash = src.indexOf('#');
    final pathPart = hash >= 0 ? src.substring(0, hash) : src;
    final frag = hash >= 0 ? src.substring(hash + 1) : '';
    final full = _join(tocDir, _dec(pathPart));
    toc.putIfAbsent(frag.isEmpty ? full : '$full#$frag', () => t);
  }

  String dirOf(String path) =>
      path.contains('/') ? path.substring(0, path.lastIndexOf('/')) : '';

  for (final it in manifest.values) {
    final props = (it.attributes['properties'] ?? '').split(' ');
    final href = it.attributes['href'];
    if (href == null || !props.contains('nav')) continue;
    final navPath = _join(opfDir, _dec(href));
    final text = readText(navPath);
    if (text == null) continue;
    final navs = html_parser.parse(text).querySelectorAll('nav');
    dom.Element? tocNav;
    for (final n in navs) {
      if ((n.attributes['epub:type'] ?? '').contains('toc')) tocNav = n;
    }
    tocNav ??= navs.isNotEmpty ? navs.first : null;
    if (tocNav != null) {
      for (final a in tocNav.querySelectorAll('a')) {
        addToc(dirOf(navPath), a.attributes['href'], a.text);
      }
    }
  }
  if (toc.isEmpty) {
    for (final it in manifest.values) {
      final href = it.attributes['href'];
      if (href == null ||
          it.attributes['media-type'] != 'application/x-dtbncx+xml') {
        continue;
      }
      final ncxPath = _join(opfDir, _dec(href));
      final text = readText(ncxPath);
      if (text == null) continue;
      for (final np in html_parser.parse(text).querySelectorAll('navpoint')) {
        addToc(
          dirOf(ncxPath),
          np.querySelector('content')?.attributes['src'],
          np.querySelector('navlabel')?.text,
        );
      }
    }
  }

  // 4. read every file in reading order -> blocks -> pages
  final pages = <EpubPage>[];
  final tocEntries = <TocEntry>[];

  for (final href in spine) {
    final path = _join(opfDir, _dec(href));
    final text = readText(path);
    if (text == null) continue;

    final wanted = <String, String>{};
    String? fileTitle;
    toc.forEach((key, value) {
      if (key == path) {
        fileTitle = value;
      } else if (key.startsWith('$path#')) {
        wanted[key.substring(path.length + 1)] = value;
      }
    });

    final body = html_parser.parse(text).body;
    if (body == null) continue;
    final blocks = <EpubBlock>[];
    _collect(body, blocks, _Ctx(wanted, fileTitle), 'p');
    if (blocks.isEmpty) continue;

    var cur = <EpubBlock>[];
    var count = 0;
    void flush() {
      if (cur.isNotEmpty) {
        pages.add(EpubPage(cur));
        cur = <EpubBlock>[];
        count = 0;
      }
    }

    for (final b in blocks) {
      if (b.chapterTitle != null) {
        flush();
        tocEntries.add(TocEntry(b.chapterTitle!, pages.length));
      } else if (cur.isNotEmpty && count + b.plain.length > _pageChars) {
        flush();
      }
      cur.add(b);
      count += b.plain.length;
    }
    flush();
  }

  if (pages.isEmpty) {
    throw const FormatException('This EPUB has no readable text');
  }
  if (tocEntries.isEmpty) tocEntries.add(const TocEntry('Start', 0));
  return ParsedEpub(pages, tocEntries);
}

void _checkId(dom.Element el, _Ctx ctx) {
  final id = el.attributes['id'];
  if (id == null) return;
  final t = ctx.wanted[id];
  if (t != null) ctx.pending = t;
}

List<TextRun> _clean(List<TextRun> runs) {
  final out = <TextRun>[
    for (final r in runs)
      if (r.text.isNotEmpty) r,
  ];
  if (out.isEmpty) return out;
  final first = out.first;
  out[0] = TextRun(first.text.replaceFirst(RegExp(r'^\s+'), ''), first.bold, first.italic);
  final last = out.last;
  out[out.length - 1] =
      TextRun(last.text.replaceFirst(RegExp(r'\s+$'), ''), last.bold, last.italic);
  out.removeWhere((r) => r.text.isEmpty);
  return out;
}

void _addBlock(String kind, List<TextRun> runs, List<EpubBlock> out, _Ctx ctx) {
  final cleaned = _clean(runs);
  if (cleaned.isEmpty) return; // keep ctx.pending for the next real block
  out.add(EpubBlock(kind, cleaned, chapterTitle: ctx.pending));
  ctx.pending = null;
}

void _collect(dom.Element el, List<EpubBlock> out, _Ctx ctx, String kind) {
  var pending = <TextRun>[];
  void flush() {
    _addBlock(kind, pending, out, ctx);
    pending = <TextRun>[];
  }

  for (final n in el.nodes) {
    if (n is dom.Text) {
      pending.add(TextRun(_collapse(n.text), false, false));
      continue;
    }
    if (n is! dom.Element) continue;
    final t = n.localName ?? '';
    if (_skip.contains(t)) continue;

    final id = n.attributes['id'];
    final anchor = id == null ? null : ctx.wanted[id];

    if (_leaf.contains(t) || _container.contains(t)) {
      flush();
      if (anchor != null) ctx.pending = anchor;
      if (_leaf.contains(t)) {
        final runs = <TextRun>[];
        if (t == 'li') runs.add(const TextRun('• ', false, false));
        _inline(n, runs, false, false, ctx);
        final k = (t == 'h1' || t == 'h2')
            ? 'h1'
            : (t == 'h3' || t == 'h4' || t == 'h5' || t == 'h6')
                ? 'h2'
                : 'p';
        _addBlock(k, runs, out, ctx);
      } else {
        _collect(n, out, ctx, t == 'blockquote' ? 'quote' : kind);
      }
    } else {
      if (anchor != null) {
        flush();
        ctx.pending = anchor;
      }
      _inline(n, pending, false, false, ctx);
    }
  }
  flush();
}

void _inline(dom.Node node, List<TextRun> runs, bool bold, bool italic, _Ctx ctx) {
  for (final c in node.nodes) {
    if (c is dom.Text) {
      runs.add(TextRun(_collapse(c.text), bold, italic));
    } else if (c is dom.Element) {
      final t = c.localName ?? '';
      if (_skip.contains(t)) continue;
      _checkId(c, ctx);
      if (t == 'br') {
        runs.add(const TextRun('\n', false, false));
        continue;
      }
      final b = bold || t == 'b' || t == 'strong';
      final i = italic || t == 'i' || t == 'em' || t == 'cite' || t == 'dfn';
      _inline(c, runs, b, i, ctx);
      if (_container.contains(t) || _leaf.contains(t)) {
        runs.add(const TextRun(' ', false, false));
      }
    }
  }
}
