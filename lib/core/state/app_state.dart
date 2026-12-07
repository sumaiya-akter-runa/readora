import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// No `show` list on purpose: signInWithOAuth is an extension method and is only
// visible when the whole package is imported.
import 'package:supabase_flutter/supabase_flutter.dart';

/// App-wide state. Everything is saved on the phone with shared_preferences
/// (books for offline reading are files). When the Supabase backend is added,
/// only the "save/load" parts of these classes need to change.

// ---------------------------------------------------------------- settings
class SettingsController extends ChangeNotifier {
  SharedPreferences? _p;
  ThemeMode themeMode = ThemeMode.system;
  String lang = 'en'; // 'en' | 'bn'
  String readerMode = 'light'; // 'light' | 'dark' | 'sepia'
  bool onboardingSeen = false;
  double fontSize = 18; // EPUB reader text size
  bool fontSerif = true; // EPUB reader font: serif or sans
  double lineHeight = 1.65; // reader line spacing
  double margin = 24; // reader side margin
  bool justify = false; // reader text alignment
  bool scrollMode = true; // true = one long scroll, false = swipe pages

  void load(SharedPreferences p) {
    _p = p;
    final t = p.getString('themeMode');
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == t,
      orElse: () => ThemeMode.system,
    );
    lang = p.getString('lang') ?? 'en';
    readerMode = p.getString('readerMode') ?? 'light';
    onboardingSeen = p.getBool('onboardingSeen') ?? false;
    fontSize = p.getDouble('fontSize') ?? 18;
    fontSerif = p.getBool('fontSerif') ?? true;
    lineHeight = p.getDouble('lineHeight') ?? 1.65;
    margin = p.getDouble('margin') ?? 24;
    justify = p.getBool('justify') ?? false;
    scrollMode = true; // every book scrolls top to bottom (no sideways reading)
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode = m;
    notifyListeners();
    await _p?.setString('themeMode', m.name);
  }

  Future<void> setLang(String l) async {
    lang = l;
    notifyListeners();
    await _p?.setString('lang', l);
  }

  Future<void> toggleLang() => setLang(lang == 'en' ? 'bn' : 'en');

  Future<void> setReaderMode(String m) async {
    readerMode = m;
    notifyListeners();
    await _p?.setString('readerMode', m);
  }

  Future<void> setFontSize(double v) async {
    fontSize = v;
    notifyListeners();
    await _p?.setDouble('fontSize', v);
  }

  Future<void> setFontSerif(bool v) async {
    fontSerif = v;
    notifyListeners();
    await _p?.setBool('fontSerif', v);
  }

  Future<void> setLineHeight(double v) async {
    lineHeight = v;
    notifyListeners();
    await _p?.setDouble('lineHeight', v);
  }

  Future<void> setMargin(double v) async {
    margin = v;
    notifyListeners();
    await _p?.setDouble('margin', v);
  }

  /// One tap back to the recommended reading look.
  Future<void> resetReading() async {
    fontSize = 18;
    lineHeight = 1.65;
    margin = 24;
    justify = false;
    fontSerif = true;
    notifyListeners();
    await _p?.setDouble('fontSize', 18);
    await _p?.setDouble('lineHeight', 1.65);
    await _p?.setDouble('margin', 24);
    await _p?.setBool('justify', false);
    await _p?.setBool('fontSerif', true);
  }

  Future<void> setScrollMode(bool v) async {
    scrollMode = v;
    notifyListeners();
    await _p?.setBool('scrollMode', v);
  }

  Future<void> setJustify(bool v) async {
    justify = v;
    notifyListeners();
    await _p?.setBool('justify', v);
  }

  Future<void> markOnboardingSeen() async {
    onboardingSeen = true;
    await _p?.setBool('onboardingSeen', true);
  }
}

// -------------------------------------------------------------------- auth
class AppUser {
  final String name;
  final String email;
  const AppUser({required this.name, required this.email});
}

/// DEMO auth: no server, any email/password works.
class AuthController extends ChangeNotifier {
  SharedPreferences? _p;
  AppUser? user;
  DateTime? premiumUntil;

  bool get isLoggedIn => user != null;
  bool get isPremium =>
      premiumUntil != null && premiumUntil!.isAfter(DateTime.now());

  void load(SharedPreferences p) {
    _p = p;
    final email = p.getString('userEmail');
    if (email != null) {
      user = AppUser(name: p.getString('userName') ?? email, email: email);
      _loadPremium(email);
    }
  }

  void _loadPremium(String email) {
    // server mode: last known server answer (so reading works offline), then refresh
    final raw = _p?.getString(useServer ? 'premium_srv_$email' : 'premium_$email');
    premiumUntil = raw == null ? null : DateTime.tryParse(raw);
    if (useServer) refreshSubscription();
  }

  /// Plan status from the server: 'active', 'canceled' (paid until the end date) or null.
  String? subscriptionStatus;

  /// Asks Supabase whether this account has a paid subscription. Safe to call often.
  /// If the phone is offline, the last known answer stays.
  Future<void> refreshSubscription() async {
    final u = user;
    if (!useServer || u == null) return;
    try {
      final client = Supabase.instance.client;
      final uid = client.auth.currentUser?.id;
      if (uid == null) return;
      final row = await client
          .from('subscriptions')
          .select('status,current_period_end')
          .eq('user_id', uid)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));
      DateTime? until;
      String? status;
      if (row != null) {
        status = row['status'] as String?;
        final end = row['current_period_end'] as String?;
        final paid = status == 'active' || status == 'canceled';
        if (paid) {
          if (end != null) {
            until = DateTime.tryParse(end)?.toLocal();
          } else if (status == 'active') {
            until = DateTime(2100); // no end date = does not expire
          }
        }
      }
      subscriptionStatus = status;
      premiumUntil = until;
      notifyListeners();
      final key = 'premium_srv_${u.email}';
      if (until == null) {
        await _p?.remove(key);
      } else {
        await _p?.setString(key, until.toIso8601String());
      }
    } catch (_) {
      // offline or server problem: keep what we knew
    }
  }

  Future<void> _saveUser() async {
    await _p?.setString('userEmail', user!.email);
    await _p?.setString('userName', user!.name);
  }

  // ---- real accounts (Supabase Auth). Without keys the old demo login still works.
  bool useServer = false;
  StreamSubscription<dynamic>? _sub;

  /// Called from main() once Supabase is ready.
  void attachBackend() {
    useServer = true;
    final auth = Supabase.instance.client.auth;
    _applySession(auth.currentSession); // restores the login after an app restart
    _sub?.cancel();
    _sub = auth.onAuthStateChange.listen((e) => _applySession(e.session));
  }

  void _applySession(Session? s) {
    final u = s?.user;
    if (u == null) {
      if (user == null) return;
      user = null;
      premiumUntil = null;
      notifyListeners();
      _p?.remove('userEmail');
      _p?.remove('userName');
      return;
    }
    final email = u.email ?? '';
    // email sign-up stores display_name; Google stores full_name / name
    final md = u.userMetadata;
    final meta = ((md?['display_name'] ?? md?['full_name'] ?? md?['name'])
            as String?)
        ?.trim();
    user = AppUser(
      name: (meta != null && meta.isNotEmpty) ? meta : email.split('@').first,
      email: email,
    );
    _loadPremium(email);
    notifyListeners();
    _saveUser();
  }

  /// Returns true when the person is signed in. Returns false when the project
  /// asks for email confirmation first (the app then tells them to check email).
  Future<bool> signUp(String name, String email, String password) async {
    if (!useServer) {
      user = AppUser(name: name, email: email);
      _loadPremium(email);
      notifyListeners();
      await _saveUser();
      return true;
    }
    final res = await Supabase.instance.client.auth
        .signUp(email: email, password: password, data: {'display_name': name});
    if (res.session == null) return false;
    _applySession(res.session);
    return true;
  }

  Future<void> login(String email, String password) async {
    if (!useServer) {
      final savedName = (_p?.getString('userEmail') == email)
          ? _p?.getString('userName')
          : null;
      user = AppUser(name: savedName ?? email.split('@').first, email: email);
      _loadPremium(email);
      notifyListeners();
      await _saveUser();
      return;
    }
    final res = await Supabase.instance.client.auth
        .signInWithPassword(email: email, password: password);
    _applySession(res.session);
  }

  Future<void> logout() async {
    if (useServer) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {}
    }
    user = null;
    premiumUntil = null;
    notifyListeners();
    await _p?.remove('userEmail');
    await _p?.remove('userName');
  }

  /// Must match the Redirect URL in Supabase and the intent-filter in AndroidManifest.xml.
  static const String googleRedirect = 'io.supabase.readora://login-callback';

  /// Opens the Google sign-in page in the browser. The session comes back through
  /// the deep link and reaches [_applySession] by itself (see attachBackend).
  Future<void> signInWithGoogle() async {
    if (!useServer) throw StateError('Backend is not configured');
    await Supabase.instance.client.auth
        .signInWithOAuth(OAuthProvider.google, redirectTo: googleRedirect);
  }

  /// Password reset without deep links: the email carries a code
  /// (see supabase/README.md, "Reset password email").
  Future<void> sendResetCode(String email) =>
      Supabase.instance.client.auth.resetPasswordForEmail(email);

  Future<void> resetWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final auth = Supabase.instance.client.auth;
    final res =
        await auth.verifyOTP(email: email, token: code, type: OtpType.recovery);
    _applySession(res.session);
    await auth.updateUser(UserAttributes(password: newPassword));
  }

  /// DEMO: activates premium without any real payment.
  Future<void> subscribe({required int days}) async {
    if (user == null) return;
    premiumUntil = DateTime.now().add(Duration(days: days));
    notifyListeners();
    await _p?.setString(
        'premium_${user!.email}', premiumUntil!.toIso8601String());
  }

  /// DEMO: cancels premium on this phone.
  Future<void> cancelSubscription() async {
    if (useServer) return; // real subscriptions are cancelled where they were bought
    final email = user?.email;
    premiumUntil = null;
    notifyListeners();
    if (email != null) await _p?.remove('premium_$email');
  }

  /// Removes the account from this phone (see deleteAccountAndData).
  Future<void> deleteAccount() async {
    final email = user?.email;
    if (useServer && user != null) {
      // removes the account and all its rows on the server (throws if offline)
      await Supabase.instance.client.rpc('delete_my_account');
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {}
    }
    user = null;
    premiumUntil = null;
    notifyListeners();
    await _p?.remove('userEmail');
    await _p?.remove('userName');
    if (email != null) {
      await _p?.remove('premium_$email');
      await _p?.remove('premium_srv_$email');
    }
  }
}

// ---------------------------------------------------------------- progress
class ReadingProgress {
  final String bookId;
  final int currentPage;
  final int totalPages;
  final DateTime updatedAt;

  const ReadingProgress({
    required this.bookId,
    required this.currentPage,
    required this.totalPages,
    required this.updatedAt,
  });

  double get percent => totalPages <= 0
      ? 0.0
      : (currentPage / totalPages).clamp(0.0, 1.0).toDouble();
  bool get finished => totalPages > 0 && currentPage >= totalPages;

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'currentPage': currentPage,
        'totalPages': totalPages,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ReadingProgress.fromJson(Map<String, dynamic> j) => ReadingProgress(
        bookId: j['bookId'] as String,
        currentPage: j['currentPage'] as int,
        totalPages: j['totalPages'] as int,
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class ProgressController extends ChangeNotifier {
  SharedPreferences? _p;
  final Map<String, ReadingProgress> _items = {};

  void load(SharedPreferences p) {
    _p = p;
    final raw = p.getString('progress');
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map.forEach((k, v) {
        _items[k] = ReadingProgress.fromJson(v as Map<String, dynamic>);
      });
    } catch (_) {
      // corrupted data: start fresh
    }
  }

  ReadingProgress? of(String bookId) => _items[bookId];

  Future<void> update(String bookId, int page, int total) async {
    _items[bookId] = ReadingProgress(
      bookId: bookId,
      currentPage: page,
      totalPages: total,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    final encoded = jsonEncode(_items.map((k, v) => MapEntry(k, v.toJson())));
    await _p?.setString('progress', encoded);
  }

  Future<void> reset() async {
    _items.clear();
    notifyListeners();
    await _p?.remove('progress');
  }

  /// All books the user opened, newest first.
  List<ReadingProgress> get history {
    final list = _items.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  /// Opened but not finished, newest first.
  List<ReadingProgress> get continueReading =>
      history.where((p) => !p.finished).toList();

  int get started => _items.length;
  int get finishedCount => _items.values.where((p) => p.finished).length;
  int get pagesRead => _items.values.fold<int>(0, (s, p) => s + p.currentPage);
}

// --------------------------------------------------------------- bookmarks
/// Bookmarked pages per book (0-based page index).
class BookmarkController extends ChangeNotifier {
  SharedPreferences? _p;
  final Map<String, Set<int>> _items = {};

  void load(SharedPreferences p) {
    _p = p;
    for (final key in p.getKeys()) {
      if (!key.startsWith('bm_')) continue;
      _items[key.substring(3)] = (p.getStringList(key) ?? <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
    }
  }

  List<int> of(String bookId) {
    final list = (_items[bookId] ?? <int>{}).toList()..sort();
    return list;
  }

  bool has(String bookId, int page) => _items[bookId]?.contains(page) ?? false;

  Future<void> toggle(String bookId, int page) async {
    final set = _items.putIfAbsent(bookId, () => <int>{});
    if (!set.remove(page)) set.add(page);
    notifyListeners();
    await _p?.setStringList('bm_$bookId', set.map((e) => '$e').toList());
  }

  Future<void> reset() async {
    final keys = _items.keys.toList();
    _items.clear();
    notifyListeners();
    for (final k in keys) {
      await _p?.remove('bm_$k');
    }
  }
}

// -------------------------------------------------------------- highlights
/// A highlighted paragraph and/or a note. Key = "page:block" (0-based).
class Mark {
  final bool highlight;
  final String note;
  const Mark({required this.highlight, required this.note});
  bool get isEmpty => !highlight && note.isEmpty;
  Map<String, dynamic> toJson() => {'h': highlight, 'n': note};
  factory Mark.fromJson(Map<String, dynamic> j) =>
      Mark(highlight: (j['h'] as bool?) ?? false, note: (j['n'] as String?) ?? '');
}

class HighlightController extends ChangeNotifier {
  SharedPreferences? _p;
  final Map<String, Map<String, Mark>> _items = {};

  void load(SharedPreferences p) {
    _p = p;
    final raw = p.getString('marks');
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map.forEach((book, v) {
        _items[book] = (v as Map<String, dynamic>).map(
            (k, m) => MapEntry(k, Mark.fromJson(m as Map<String, dynamic>)));
      });
    } catch (_) {}
  }

  static String key(int page, int block) => '$page:$block';
  Mark? get(String bookId, int page, int block) =>
      _items[bookId]?[key(page, block)];

  /// All marks of a book, in reading order.
  List<MapEntry<String, Mark>> of(String bookId) {
    final list = (_items[bookId] ?? {}).entries.toList();
    int n(String k, int i) => int.tryParse(k.split(':')[i]) ?? 0;
    list.sort((a, b) {
      final c = n(a.key, 0).compareTo(n(b.key, 0));
      return c != 0 ? c : n(a.key, 1).compareTo(n(b.key, 1));
    });
    return list;
  }

  Future<void> set(String bookId, int page, int block,
      {bool? highlight, String? note}) async {
    final old = get(bookId, page, block);
    final m = Mark(
      highlight: highlight ?? old?.highlight ?? false,
      note: note ?? old?.note ?? '',
    );
    final book = _items.putIfAbsent(bookId, () => {});
    if (m.isEmpty) {
      book.remove(key(page, block));
    } else {
      book[key(page, block)] = m;
    }
    notifyListeners();
    await _save();
  }

  Future<void> _save() async => _p?.setString(
      'marks',
      jsonEncode(_items.map(
          (b, v) => MapEntry(b, v.map((k, m) => MapEntry(k, m.toJson()))))));

  Future<void> reset() async {
    _items.clear();
    notifyListeners();
    await _p?.remove('marks');
  }
}

// ---------------------------------------------------------------- wishlist
class WishlistController extends ChangeNotifier {
  SharedPreferences? _p;
  final Set<String> _ids = {};

  void load(SharedPreferences p) {
    _p = p;
    _ids.addAll(p.getStringList('wishlist') ?? <String>[]);
  }

  bool has(String id) => _ids.contains(id);
  List<String> get ids => _ids.toList();

  Future<void> toggle(String id) async {
    if (!_ids.remove(id)) _ids.add(id);
    notifyListeners();
    await _p?.setStringList('wishlist', _ids.toList());
  }

  Future<void> reset() async {
    _ids.clear();
    notifyListeners();
    await _p?.remove('wishlist');
  }
}

// ----------------------------------------------------------------- reviews
class Review {
  final int stars; // 0 = not rated yet
  final String text;
  final DateTime updatedAt;
  const Review({
    required this.stars,
    required this.text,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'stars': stars,
        'text': text,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Review.fromJson(Map<String, dynamic> j) => Review(
        stars: (j['stars'] as int?) ?? 0,
        text: (j['text'] as String?) ?? '',
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Your own rating/review per book. Saved on this phone only; other readers
/// can see reviews once the backend (Supabase `reviews` table) is connected.
class ReviewController extends ChangeNotifier {
  SharedPreferences? _p;
  final Map<String, Review> _items = {};

  void load(SharedPreferences p) {
    _p = p;
    final raw = p.getString('reviews');
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map.forEach(
          (k, v) => _items[k] = Review.fromJson(v as Map<String, dynamic>));
    } catch (_) {}
  }

  Review? of(String bookId) => _items[bookId];

  Future<void> save(String bookId, int stars, String text) async {
    _items[bookId] =
        Review(stars: stars, text: text.trim(), updatedAt: DateTime.now());
    notifyListeners();
    await _p?.setString(
        'reviews', jsonEncode(_items.map((k, v) => MapEntry(k, v.toJson()))));
  }

  Future<void> reset() async {
    _items.clear();
    notifyListeners();
    await _p?.remove('reviews');
  }
}

// ------------------------------------------------------------ goal + streak
/// Pages read per day, daily goal and reading streak.
class GoalController extends ChangeNotifier {
  SharedPreferences? _p;
  int dailyGoal = 10; // minutes per day
  final Map<String, int> _secs = {}; // 'yyyy-mm-dd' -> seconds read

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void load(SharedPreferences p) {
    _p = p;
    dailyGoal = p.getInt('dailyGoalMin') ?? 10;
    final raw = p.getString('readingSecs');
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map.forEach((k, v) => _secs[k] = v as int);
    } catch (_) {}
  }

  int secondsOn(DateTime d) => _secs[_key(d)] ?? 0;
  int get todaySeconds => secondsOn(DateTime.now());
  int get today => todaySeconds ~/ 60; // minutes read today
  bool get goalReached => dailyGoal > 0 && todaySeconds >= dailyGoal * 60;

  /// A day counts for the streak when you read at least 1 minute.
  bool readOn(DateTime d) => secondsOn(d) >= 60;

  /// Days in a row with reading. Today does not break the streak while you
  /// have not read yet (you still have the whole day).
  int get streak {
    var d = DateTime.now();
    if (!readOn(d)) d = DateTime(d.year, d.month, d.day - 1);
    var s = 0;
    while (readOn(d)) {
      s++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return s;
  }

  /// Longest run of reading days ever recorded.
  int get bestStreak {
    final days = _secs.entries
        .where((e) => e.value >= 60)
        .map((e) => DateTime.tryParse(e.key))
        .whereType<DateTime>()
        .toList()
      ..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final d in days) {
      run = (prev != null && d.difference(prev).inHours <= 36) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  /// Called every few seconds while the person is actively reading.
  Future<void> addSeconds(int n) async {
    final k = _key(DateTime.now());
    _secs[k] = (_secs[k] ?? 0) + n;
    notifyListeners();
    await _p?.setString('readingSecs', jsonEncode(_secs));
  }

  Future<void> setDailyGoal(int v) async {
    dailyGoal = v;
    notifyListeners();
    await _p?.setInt('dailyGoalMin', v);
  }

  Future<void> reset() async {
    _secs.clear();
    notifyListeners();
    await _p?.remove('readingSecs');
  }
}

// --------------------------------------------------------------- downloads
/// Books saved on the phone so they open without internet.
class DownloadController extends ChangeNotifier {
  Directory? _dir;
  final Set<String> _ids = {};
  final Set<String> _busy = {};

  Future<void> init() async {
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/books');
      if (!await dir.exists()) await dir.create(recursive: true);
      _dir = dir;
      for (final f in dir.listSync()) {
        final name = f.path.split(Platform.pathSeparator).last;
        if (name.endsWith('.epub')) {
          _ids.add(name.substring(0, name.length - 5));
        }
      }
    } catch (_) {
      _dir = null; // downloads simply stay unavailable
    }
  }

  bool get available => _dir != null;
  bool has(String id) => _ids.contains(id);
  bool isBusy(String id) => _busy.contains(id);
  List<String> get ids => _ids.toList();

  File _file(String id) => File('${_dir!.path}/$id.epub');

  Future<Uint8List?> read(String id) async {
    if (_dir == null || !has(id)) return null;
    try {
      return await _file(id).readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String id, Uint8List bytes) async {
    if (_dir == null) throw Exception('Storage is not available');
    await _file(id).writeAsBytes(bytes, flush: true);
    _ids.add(id);
    notifyListeners();
  }

  void markBusy(String id, bool busy) {
    if (busy) {
      _busy.add(id);
    } else {
      _busy.remove(id);
    }
    notifyListeners();
  }

  Future<void> remove(String id) async {
    if (_dir == null) return;
    try {
      final f = _file(id);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    _ids.remove(id);
    notifyListeners();
  }
}

// ------------------------------------------------------------------ globals
final SettingsController appSettings = SettingsController();
final AuthController appAuth = AuthController();
final ProgressController appProgress = ProgressController();
final BookmarkController appBookmarks = BookmarkController();
final HighlightController appHighlights = HighlightController();
final WishlistController appWishlist = WishlistController();
final ReviewController appReviews = ReviewController();
final GoalController appGoals = GoalController();
final DownloadController appDownloads = DownloadController();

Future<void> initAppState() async {
  final p = await SharedPreferences.getInstance();
  appSettings.load(p);
  appAuth.load(p);
  appProgress.load(p);
  appBookmarks.load(p);
  appWishlist.load(p);
  appHighlights.load(p);
  appReviews.load(p);
  appGoals.load(p);
  await appDownloads.init();
}

/// "Delete account": removes the login and all reading data from this phone.
/// With the backend, this will also call a server function that deletes the
/// user's rows (required by Google Play).
Future<void> deleteAccountAndData() async {
  await appAuth.deleteAccount();
  await appProgress.reset();
  await appBookmarks.reset();
  await appWishlist.reset();
  await appHighlights.reset();
  await appReviews.reset();
  await appGoals.reset();
}
