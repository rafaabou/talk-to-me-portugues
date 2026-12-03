import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/street_kit.dart';

class StreetKitRepository {
  static final StreetKitRepository instance = StreetKitRepository._();
  StreetKitRepository._();

  static const String assetPath = 'assets/street/kit.json';
  StreetKit? _cache;

  Future<StreetKit> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(assetPath);
    final kit = StreetKit.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _cache = kit;
    return kit;
  }
}
