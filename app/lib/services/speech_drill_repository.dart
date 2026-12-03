import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/speech_drills.dart';

class SpeechDrillRepository {
  static final SpeechDrillRepository instance = SpeechDrillRepository._();
  SpeechDrillRepository._();

  static const String assetPath = 'assets/speech/reductions.json';
  ReductionKit? _cache;

  Future<ReductionKit> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(assetPath);
    final kit = ReductionKit.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _cache = kit;
    return kit;
  }
}
