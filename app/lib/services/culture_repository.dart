import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/culture_note.dart';

class CultureRepository {
  static final CultureRepository instance = CultureRepository._();
  CultureRepository._();

  static const String assetPath = 'assets/culture/notes.json';
  CultureKit? _cache;

  Future<CultureKit> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(assetPath);
    final kit = CultureKit.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _cache = kit;
    return kit;
  }
}
