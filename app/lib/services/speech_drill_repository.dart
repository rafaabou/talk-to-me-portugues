import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/speech_drills.dart';

class SpeechDrillRepository {
  static final SpeechDrillRepository instance = SpeechDrillRepository._();
  SpeechDrillRepository._();

  static const String assetPath = 'assets/speech/reductions.json';
  static const String fillersAssetPath = 'assets/speech/fillers.json';
  ReductionKit? _cache;
  FillerKit? _fillers;

  Future<ReductionKit> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(assetPath);
    final kit = ReductionKit.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _cache = kit;
    return kit;
  }

  Future<FillerKit> loadFillers() async {
    final cached = _fillers;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(fillersAssetPath);
    final kit = FillerKit.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _fillers = kit;
    return kit;
  }
}
