import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/book.dart';

/// DEMO catalogue: real public-domain books from Project Gutenberg
/// (EPUB + cover). Later this class loads books from Supabase instead
/// (same `books` getter, same `byId`), so no screen has to change.
///
/// "isPremium" here is only to test the lock screen. Real premium books
/// must be books you have a licence for.
class BookRepository {
  BookRepository._();
  static final BookRepository instance = BookRepository._();

  /// Catalogue from Supabase (or its saved offline copy). Null = use the built-in list.
  List<Book>? _live;
  bool fromBackend = false;

  List<Book> get books => _live ?? _books;

  static const String _cacheKey = 'catalogCache';
  static const List<List<Color>> _palette = [
    [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    [Color(0xFF2B2455), Color(0xFF7466C4)],
    [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    [Color(0xFF7C2D3E), Color(0xFFF59B12)],
  ];

  /// Step B3. Order: (1) the copy saved last time, so the app works offline,
  /// (2) a fresh list from Supabase (10 s at most, a slow network never blocks start-up for long).
  /// If both fail, the built-in 100 books are used, so the app never opens empty.
  Future<void> loadCatalog() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      try {
        _live = _parse(jsonDecode(cached) as List);
      } catch (_) {}
    }
    final clock = Stopwatch()..start();
    try {
      final rows = await Supabase.instance.client
          .from('books')
          .select(
              'id,title,author,language,category,description,cover_url,is_premium,source,sort_order')
          .eq('published', true)
          .order('sort_order')
          .timeout(const Duration(seconds: 10));
      final list = _parse(rows);
      if (list.isNotEmpty) {
        _live = list;
        fromBackend = true;
        await prefs.setString(_cacheKey, jsonEncode(rows));
        debugPrint(
            'Catalogue loaded from Supabase: ${list.length} books (${clock.elapsedMilliseconds} ms)');
      }
    } catch (e) {
      debugPrint(
          'Catalogue: using the ${_live == null ? 'built-in' : 'saved'} list after ${clock.elapsedMilliseconds} ms ($e)');
    }
  }

  List<Book> _parse(List rows) =>
      [for (final r in rows) _fromRow(r as Map<String, dynamic>)];

  Book _fromRow(Map<String, dynamic> r) {
    final id = r['id'] as String;
    final sort = (r['sort_order'] as num?)?.toInt() ?? id.hashCode.abs();
    final isGutenberg =
        (r['source'] ?? 'gutenberg') == 'gutenberg' && id.startsWith('gut');
    final gid = isGutenberg ? id.substring(3) : null;
    return Book(
      id: id,
      title: r['title'] as String,
      author: r['author'] as String,
      language: (r['language'] as String?) ?? 'en',
      category: r['category'] as String,
      description: (r['description'] as String?) ?? '',
      // B4 replaces this with a signed URL from the private storage bucket
      // premium files are only handed out by the server (book_files + storage)
      fileUrl: (gid != null && !((r['is_premium'] as bool?) ?? false))
          ? 'https://www.gutenberg.org/cache/epub/$gid/pg$gid.epub'
          : '',
      coverUrl: r['cover_url'] as String?,
      isPremium: (r['is_premium'] as bool?) ?? false,
      colors: _palette[sort % _palette.length],
    );
  }

  Book? byId(String id) {
    for (final b in books) {
      if (b.id == id) return b;
    }
    return null;
  }

  static Book _gutenberg({
    required int gid,
    required String title,
    required String author,
    required String category,
    required String description,
    required List<Color> colors,
    bool premium = false,
  }) {
    return Book(
      id: 'gut$gid',
      title: title,
      author: author,
      language: 'en',
      category: category,
      description: description,
      fileUrl: 'https://www.gutenberg.org/cache/epub/$gid/pg$gid.epub',
      coverUrl: 'https://www.gutenberg.org/cache/epub/$gid/pg$gid.cover.medium.jpg',
      isPremium: premium,
      colors: colors,
    );
  }

  static final List<Book> _books = [
    _gutenberg(
      gid: 1342,
      title: 'Pride and Prejudice',
      author: 'Jane Austen',
      category: 'novel',
      description:
          "Jane Austen's 1813 novel of manners, following Elizabeth Bennet and Mr. Darcy.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 1661,
      title: 'The Adventures of Sherlock Holmes',
      author: 'Arthur Conan Doyle',
      category: 'novel',
      description:
          'Twelve classic detective stories featuring Sherlock Holmes and Dr. Watson, first published in 1892.',
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 84,
      title: 'Frankenstein',
      author: 'Mary Shelley',
      category: 'novel',
      description:
          "Mary Shelley's 1818 gothic novel about a scientist and the creature he brings to life.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 11,
      title: "Alice's Adventures in Wonderland",
      author: 'Lewis Carroll',
      category: 'novel',
      description:
          "Lewis Carroll's 1865 fantasy about a girl who falls down a rabbit hole into Wonderland.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 7164,
      title: 'Gitanjali',
      author: 'Rabindranath Tagore',
      category: 'poetry',
      description:
          "Rabindranath Tagore's collection of devotional poems, in the English translation that helped earn him the 1913 Nobel Prize in Literature.",
      colors: const [Color(0xFF2B2455), Color(0xFFB4A9EA)],
    ),
    _gutenberg(
      gid: 2680,
      title: 'Meditations',
      author: 'Marcus Aurelius',
      category: 'selfhelp',
      description:
          'Personal reflections of the Roman emperor Marcus Aurelius on duty, resilience and living well.',
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 2009,
      title: 'On the Origin of Species',
      author: 'Charles Darwin',
      category: 'science',
      description:
          "Charles Darwin's 1859 work that laid out the theory of evolution by natural selection.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 345,
      title: 'Dracula',
      author: 'Bram Stoker',
      category: 'novel',
      premium: true,
      description:
          "Bram Stoker's 1897 gothic horror novel about Count Dracula's attempt to move from Transylvania to England.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 1260,
      title: 'Jane Eyre',
      author: 'Charlotte Brontë',
      category: 'novel',
      premium: true,
      description:
          "Charlotte Brontë's 1847 novel following the orphaned Jane Eyre from a harsh childhood to her post as a governess at Thornfield Hall.",
      colors: const [Color(0xFF1F3A5F), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 2701,
      title: 'Moby-Dick',
      author: 'Herman Melville',
      category: 'novel',
      premium: true,
      description:
          "Herman Melville's 1851 novel of Captain Ahab's obsessive hunt for the white whale.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 1400,
      title: 'Great Expectations',
      author: 'Charles Dickens',
      category: 'novel',
      premium: true,
      description:
          "Charles Dickens's 1861 novel about the orphan Pip and his journey from a country village to London society.",
      colors: const [Color(0xFF3A2F5E), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 132,
      title: 'The Art of War',
      author: 'Sun Tzu',
      category: 'history',
      premium: true,
      description:
          "Sun Tzu's ancient Chinese treatise on strategy, in Lionel Giles's English translation.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 1232,
      title: 'The Prince',
      author: 'Niccolò Machiavelli',
      category: 'history',
      premium: true,
      description:
          "Niccolò Machiavelli's 16th-century treatise on political power and statecraft.",
      colors: const [Color(0xFF2B2455), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 7951,
      title: "Glimpses of Bengal",
      author: "Rabindranath Tagore",
      category: 'history',
      description:
          "Letters Tagore wrote between 1885 and 1895 while managing family estates in rural Bengal, full of rivers, villages and everyday life.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 38488,
      title: "Folk-Tales of Bengal",
      author: "Lal Behari Day",
      category: 'children',
      description:
          "Classic Bengali folk tales of princes, ghosts, clever jackals and talking animals, collected in the 1880s.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 54027,
      title: "Nil Darpan; or, The Indigo Planting Mirror",
      author: "Dinabandhu Mitra",
      category: 'novel',
      description:
          "The 1860 play, here in English, that exposed the cruelty of indigo planters in Bengal and stirred a nation.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 74,
      title: "The Adventures of Tom Sawyer",
      author: "Mark Twain",
      category: 'children',
      description:
          "Mark Twain's tale of a mischievous boy growing up beside the Mississippi River.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 76,
      title: "Adventures of Huckleberry Finn",
      author: "Mark Twain",
      category: 'novel',
      description:
          "Huck Finn and the runaway Jim float down the Mississippi in one of the great American novels.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 98,
      title: "A Tale of Two Cities",
      author: "Charles Dickens",
      category: 'novel',
      description:
          "Dickens's story of love and sacrifice in London and Paris during the French Revolution.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 174,
      title: "The Picture of Dorian Gray",
      author: "Oscar Wilde",
      category: 'novel',
      description:
          "A young man stays beautiful while his portrait ages, in Oscar Wilde's only novel.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 1952,
      title: "The Yellow Wallpaper",
      author: "Charlotte Perkins Gilman",
      category: 'novel',
      description:
          "A short, haunting story of a woman confined to a room with strange wallpaper.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 5200,
      title: "Metamorphosis",
      author: "Franz Kafka",
      category: 'novel',
      description:
          "Gregor Samsa wakes up one morning transformed into a giant insect.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 2554,
      title: "Crime and Punishment",
      author: "Fyodor Dostoyevsky",
      category: 'novel',
      premium: true,
      description:
          "A poor student commits a murder and is torn apart by guilt in St Petersburg.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 35,
      title: "The Time Machine",
      author: "H. G. Wells",
      category: 'science',
      description:
          "The Time Traveller journeys to the year 802,701 and finds a divided humanity.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 36,
      title: "The War of the Worlds",
      author: "H. G. Wells",
      category: 'science',
      description:
          "Martians invade England in H. G. Wells's classic of science fiction.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 103,
      title: "Around the World in Eighty Days",
      author: "Jules Verne",
      category: 'novel',
      description:
          "Phileas Fogg bets that he can circle the globe in eighty days.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 205,
      title: "Walden",
      author: "Henry David Thoreau",
      category: 'philosophy',
      description:
          "Thoreau's account of living simply in a cabin by Walden Pond.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 46,
      title: "A Christmas Carol",
      author: "Charles Dickens",
      category: 'novel',
      description:
          "The miser Ebenezer Scrooge is visited by three ghosts on Christmas Eve.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 1184,
      title: "The Count of Monte Cristo",
      author: "Alexandre Dumas",
      category: 'novel',
      premium: true,
      description:
          "Edmond Dantes escapes prison and plans an elaborate revenge.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 215,
      title: "The Call of the Wild",
      author: "Jack London",
      category: 'novel',
      description:
          "A sled dog named Buck is taken to the Klondike and reclaims his wild nature.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 16,
      title: "Peter Pan",
      author: "J. M. Barrie",
      category: 'children',
      description:
          "The boy who would not grow up takes the Darling children to Neverland.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 1497,
      title: "The Republic",
      author: "Plato",
      category: 'philosophy',
      premium: true,
      description:
          "Plato's dialogue on justice, the ideal city and the nature of the soul.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 1727,
      title: "The Odyssey",
      author: "Homer",
      category: 'poetry',
      description:
          "Homer's epic of Odysseus and his long journey home from Troy.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 120,
      title: "Treasure Island",
      author: "Robert Louis Stevenson",
      category: 'children',
      description:
          "Young Jim Hawkins, pirates and a map to buried treasure.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 514,
      title: "Little Women",
      author: "Louisa May Alcott",
      category: 'novel',
      description:
          "The lives and dreams of the four March sisters growing up in New England.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 158,
      title: "Emma",
      author: "Jane Austen",
      category: 'novel',
      description:
          "A confident young woman plays matchmaker and learns about her own heart.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 768,
      title: "Wuthering Heights",
      author: "Emily Bronte",
      category: 'novel',
      premium: true,
      description:
          "A stormy tale of love and revenge on the Yorkshire moors.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 219,
      title: "Heart of Darkness",
      author: "Joseph Conrad",
      category: 'novel',
      description:
          "Marlow's journey up the Congo River to find the mysterious Mr Kurtz.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 2542,
      title: "A Doll's House",
      author: "Henrik Ibsen",
      category: 'novel',
      description:
          "Ibsen's play about Nora, a marriage and a woman's search for independence.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 244,
      title: "A Study in Scarlet",
      author: "Arthur Conan Doyle",
      category: 'novel',
      description:
          "The first Sherlock Holmes story, where Holmes and Watson meet.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 2852,
      title: "The Hound of the Baskervilles",
      author: "Arthur Conan Doyle",
      category: 'novel',
      description:
          "Holmes investigates a legendary ghostly hound on the moors of Devon.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 2591,
      title: "Grimms' Fairy Tales",
      author: "Jacob and Wilhelm Grimm",
      category: 'children',
      description:
          "Classic folk tales including Hansel and Gretel, Cinderella and Rapunzel.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 3207,
      title: "Leviathan",
      author: "Thomas Hobbes",
      category: 'philosophy',
      premium: true,
      description:
          "Hobbes's argument for a strong state to escape the war of all against all.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 5827,
      title: "The Problems of Philosophy",
      author: "Bertrand Russell",
      category: 'philosophy',
      description:
          "A short, clear introduction to the big questions of knowledge and reality.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 2500,
      title: "Siddhartha",
      author: "Hermann Hesse",
      category: 'philosophy',
      description:
          "A young man in ancient India searches for enlightenment.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 3825,
      title: "Pygmalion",
      author: "George Bernard Shaw",
      category: 'novel',
      description:
          "A phonetics professor bets he can turn a flower girl into a lady.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 6686,
      title: "The Gardener",
      author: "Rabindranath Tagore",
      category: 'poetry',
      description:
          "Eighty-five lyrical love poems that Tagore translated himself from the original Bengali.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 6520,
      title: "The Crescent Moon",
      author: "Rabindranath Tagore",
      category: 'poetry',
      description:
          "Gentle poems about childhood and a mother's love, translated by Tagore from Bengali.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 7166,
      title: "The Home and the World",
      author: "Rabindranath Tagore",
      category: 'novel',
      description:
          "A story of love, politics and the swadeshi movement, told through three voices in Bengal.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 6842,
      title: "Sadhana: The Realisation of Life",
      author: "Rabindranath Tagore",
      category: 'philosophy',
      description:
          "Tagore's lectures on harmony between people, nature and the infinite.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 12,
      title: "Through the Looking-Glass",
      author: "Lewis Carroll",
      category: 'children',
      description:
          "Alice steps through a mirror into a chessboard world of strange creatures.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 730,
      title: "Oliver Twist",
      author: "Charles Dickens",
      category: 'novel',
      description:
          "An orphan boy escapes the workhouse and falls in with London's thieves.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 766,
      title: "David Copperfield",
      author: "Charles Dickens",
      category: 'novel',
      premium: true,
      description:
          "The life story of David, from a lonely childhood to success as a writer.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 2638,
      title: "The Idiot",
      author: "Fyodor Dostoyevsky",
      category: 'novel',
      description:
          "A kind, innocent prince returns to Russian society and upsets everyone around him.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 28054,
      title: "The Brothers Karamazov",
      author: "Fyodor Dostoyevsky",
      category: 'novel',
      premium: true,
      description:
          "Three brothers, a murdered father and a deep search for faith and justice.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 600,
      title: "Notes from Underground",
      author: "Fyodor Dostoyevsky",
      category: 'novel',
      description:
          "The bitter confessions of a lonely man who rejects society.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 1399,
      title: "Anna Karenina",
      author: "Leo Tolstoy",
      category: 'novel',
      premium: true,
      description:
          "A married woman's affair and the price she pays in imperial Russia.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 2600,
      title: "War and Peace",
      author: "Leo Tolstoy",
      category: 'novel',
      premium: true,
      description:
          "Five families and Napoleon's invasion in Tolstoy's vast historical novel.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 996,
      title: "Don Quixote",
      author: "Miguel de Cervantes",
      category: 'novel',
      premium: true,
      description:
          "A gentleman reads too many romances and sets out to become a knight.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 135,
      title: "Les Miserables",
      author: "Victor Hugo",
      category: 'novel',
      premium: true,
      description:
          "Jean Valjean's long struggle for redemption in nineteenth-century France.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 1257,
      title: "The Three Musketeers",
      author: "Alexandre Dumas",
      category: 'novel',
      description:
          "D'Artagnan joins three royal musketeers in a tale of swords and intrigue.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 164,
      title: "Twenty Thousand Leagues Under the Sea",
      author: "Jules Verne",
      category: 'science',
      description:
          "Captain Nemo takes a professor on a voyage aboard the submarine Nautilus.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 83,
      title: "From the Earth to the Moon",
      author: "Jules Verne",
      category: 'science',
      description:
          "A gun club decides to fire a projectile at the Moon.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 5001,
      title: "Relativity: The Special and General Theory",
      author: "Albert Einstein",
      category: 'science',
      description:
          "Einstein explains relativity for general readers in his own words.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 33,
      title: "The Scarlet Letter",
      author: "Nathaniel Hawthorne",
      category: 'novel',
      description:
          "Hester Prynne is shamed in Puritan Boston for a child born outside marriage.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 32,
      title: "Herland",
      author: "Charlotte Perkins Gilman",
      category: 'novel',
      description:
          "Three men discover a hidden land inhabited only by women.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 1250,
      title: "Anthem",
      author: "Ayn Rand",
      category: 'novel',
      description:
          "A short dystopia about a future where the word I has been forgotten.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 41,
      title: "The Legend of Sleepy Hollow",
      author: "Washington Irving",
      category: 'novel',
      description:
          "The schoolmaster Ichabod Crane meets the Headless Horseman.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 1064,
      title: "The Masque of the Red Death",
      author: "Edgar Allan Poe",
      category: 'novel',
      description:
          "A prince hosts a grand party while a deadly plague rages outside.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 1065,
      title: "The Raven",
      author: "Edgar Allan Poe",
      category: 'poetry',
      description:
          "Poe's famous poem about a grieving man and a mysterious visitor.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 1934,
      title: "Songs of Innocence and of Experience",
      author: "William Blake",
      category: 'poetry',
      description:
          "Blake's paired poems on childhood, joy and the harder side of life.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 1322,
      title: "Leaves of Grass",
      author: "Walt Whitman",
      category: 'poetry',
      description:
          "Whitman's celebration of nature, democracy and the self.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 16328,
      title: "Beowulf",
      author: "Anonymous",
      category: 'poetry',
      description:
          "The Old English epic of a hero who fights Grendel and a dragon.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 6130,
      title: "The Iliad",
      author: "Homer",
      category: 'poetry',
      description:
          "Homer's epic of the Trojan War and the anger of Achilles.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 55,
      title: "The Wonderful Wizard of Oz",
      author: "L. Frank Baum",
      category: 'children',
      description:
          "Dorothy is swept to Oz and follows the yellow brick road.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 113,
      title: "The Secret Garden",
      author: "Frances Hodgson Burnett",
      category: 'children',
      description:
          "A lonely girl finds a locked garden and brings it back to life.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 45,
      title: "Anne of Green Gables",
      author: "L. M. Montgomery",
      category: 'children',
      description:
          "A talkative orphan girl wins over a farm family on Prince Edward Island.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 1837,
      title: "The Prince and the Pauper",
      author: "Mark Twain",
      category: 'children',
      description:
          "A prince and a poor boy swap places in Tudor England.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 521,
      title: "Robinson Crusoe",
      author: "Daniel Defoe",
      category: 'children',
      description:
          "A sailor is shipwrecked and survives alone on an island for years.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 829,
      title: "Gulliver's Travels",
      author: "Jonathan Swift",
      category: 'novel',
      description:
          "Gulliver visits tiny Lilliput, giant Brobdingnag and stranger lands.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 1998,
      title: "Thus Spake Zarathustra",
      author: "Friedrich Nietzsche",
      category: 'philosophy',
      premium: true,
      description:
          "Nietzsche's poetic book about the Overman and self-overcoming.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 4363,
      title: "Beyond Good and Evil",
      author: "Friedrich Nietzsche",
      category: 'philosophy',
      premium: true,
      description:
          "Nietzsche questions the foundations of morality and philosophy.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 3296,
      title: "The Confessions of St. Augustine",
      author: "Augustine of Hippo",
      category: 'philosophy',
      description:
          "A spiritual autobiography and one of the first great memoirs.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 3300,
      title: "The Wealth of Nations",
      author: "Adam Smith",
      category: 'history',
      premium: true,
      description:
          "The founding book of modern economics, on markets and the division of labour.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 61,
      title: "The Communist Manifesto",
      author: "Karl Marx and Friedrich Engels",
      category: 'history',
      description:
          "The 1848 pamphlet that set out the theory of class struggle.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 23,
      title: "Narrative of the Life of Frederick Douglass",
      author: "Frederick Douglass",
      category: 'history',
      description:
          "Douglass tells how he escaped slavery and became a leading voice for freedom.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 1080,
      title: "A Modest Proposal",
      author: "Jonathan Swift",
      category: 'history',
      description:
          "Swift's savage satire about poverty in Ireland.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 2641,
      title: "A Room with a View",
      author: "E. M. Forster",
      category: 'novel',
      description:
          "A young Englishwoman's holiday in Florence changes her idea of love.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 2814,
      title: "Dubliners",
      author: "James Joyce",
      category: 'novel',
      description:
          "Fifteen stories of ordinary life in Dublin.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 4217,
      title: "A Portrait of the Artist as a Young Man",
      author: "James Joyce",
      category: 'novel',
      description:
          "Stephen Dedalus grows up and breaks away from family, church and country.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 1513,
      title: "Romeo and Juliet",
      author: "William Shakespeare",
      category: 'poetry',
      description:
          "Shakespeare's tragedy of two young lovers from feuding families in Verona.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 1524,
      title: "Hamlet",
      author: "William Shakespeare",
      category: 'poetry',
      description:
          "The Prince of Denmark seeks revenge on the uncle who murdered his father.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
    _gutenberg(
      gid: 1533,
      title: "Macbeth",
      author: "William Shakespeare",
      category: 'poetry',
      description:
          "A Scottish general, a prophecy and a ruthless climb to the crown.",
      colors: const [Color(0xFF0F4C5C), Color(0xFF3FA7A3)],
    ),
    _gutenberg(
      gid: 1514,
      title: "A Midsummer Night's Dream",
      author: "William Shakespeare",
      category: 'poetry',
      description:
          "Lovers, fairies and a donkey-headed weaver in an enchanted forest.",
      colors: const [Color(0xFF3B0A0A), Color(0xFFB4413C)],
    ),
    _gutenberg(
      gid: 1041,
      title: "Shakespeare's Sonnets",
      author: "William Shakespeare",
      category: 'poetry',
      description:
          "154 sonnets on love, time, beauty and loss.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFF59B12)],
    ),
    _gutenberg(
      gid: 12242,
      title: "Poems by Emily Dickinson",
      author: "Emily Dickinson",
      category: 'poetry',
      description:
          "Short, striking poems on nature, death and the inner life.",
      colors: const [Color(0xFF7C2D3E), Color(0xFFD98C7A)],
    ),
    _gutenberg(
      gid: 159,
      title: "The Island of Doctor Moreau",
      author: "H. G. Wells",
      category: 'science',
      description:
          "A shipwrecked man finds a doctor performing terrifying experiments on animals.",
      colors: const [Color(0xFF2B2455), Color(0xFF7466C4)],
    ),
    _gutenberg(
      gid: 5230,
      title: "The Invisible Man",
      author: "H. G. Wells",
      category: 'science',
      description:
          "A scientist discovers invisibility and slowly loses his mind.",
      colors: const [Color(0xFF1F3A5F), Color(0xFF4A7FB5)],
    ),
    _gutenberg(
      gid: 209,
      title: "The Turn of the Screw",
      author: "Henry James",
      category: 'novel',
      description:
          "A governess believes the children in her care are haunted by ghosts.",
      colors: const [Color(0xFF3E3A6E), Color(0xFFA79ED8)],
    ),
    _gutenberg(
      gid: 236,
      title: "The Jungle Book",
      author: "Rudyard Kipling",
      category: 'children',
      description:
          "Mowgli, raised by wolves, learns the laws of the jungle.",
      colors: const [Color(0xFF3A2F5E), Color(0xFFC58BA8)],
    ),
  ];
}
