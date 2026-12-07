import 'package:flutter/material.dart';

class Book {
  final String id;
  final String title;
  final String author;
  final String language; // 'bn' | 'en'
  final String category; // novel | science | history | selfhelp | poetry
  final String description;
  final String fileUrl; // EPUB file (later: a signed URL from Supabase)
  final String? coverUrl; // real cover image; gradient cover is the fallback
  final bool isPremium;
  final List<Color> colors; // fallback cover gradient

  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.language,
    required this.category,
    required this.description,
    required this.fileUrl,
    required this.isPremium,
    required this.colors,
    this.coverUrl,
  });
}
