import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../services/playlist_audio_controller.dart';
import '../services/sentence_listening_service.dart';
import '../services/ui_text.dart';
import '../widgets/app_selection_area.dart';
import '../widgets/vlc_player_bar.dart';

const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

/// Plays every sentence of the course with the English audio first, the
/// Portuguese sentence repeated N times (English again half-way) and the
/// English sentence once more at the end.
class ListenAllScreen extends StatefulWidget {
  const ListenAllScreen({super.key});

  @override
  State<ListenAllScreen> createState() => _ListenAllScreenState();
}

class _ListenAllScreenState extends State<ListenAllScreen> {
  List<SentencePair>? _all;
  String? _level;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await SentenceListeningRepository.instance.load();
    if (!mounted) return;
    setState(() => _all = all);
  }

  List<SentencePair> get _filtered =>
      _all == null ? const [] : sentencesForLevel(_all!, _level);

  Future<void> _start() async {
    final repeats = context.read<AppState>().repeat;
    PlaylistAudioController.instance.resetModes();
    await PlaylistAudioController.instance.load(
      buildSentencePlaylist(_filtered, repeats: repeats),
      autoplay: true,
    );
    if (!mounted) return;
    setState(() => _started = true);
  }

  @override
  void dispose() {
    unawaited(PlaylistAudioController.instance.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lang = state.lang;
    final all = _all;
    final filtered = _filtered;
    return AppSelectionArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            uiText(
              lang,
              ar: 'استمع لكل الجمل',
              pt: 'Ouvir todas as frases',
              other: 'Listen to every sentence',
            ),
          ),
        ),
        body:
            all == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Text(
                      uiText(
                        lang,
                        ar:
                            'إنجليزية مرة واحدة، ثم البرتغالية بعدد التكرارات، '
                            'والإنجليزية في المنتصف والنهاية.',
                        pt:
                            'Inglês uma vez, português repetido, inglês no '
                            'meio e no fim.',
                        other:
                            'English once, then Portuguese repeated, with '
                            'English half-way and at the end.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(
                            uiText(lang, ar: 'الكل', pt: 'Todas', other: 'All'),
                          ),
                          selected: _level == null,
                          onSelected: (_) => setState(() => _level = null),
                        ),
                        for (final level in _levels)
                          ChoiceChip(
                            label: Text(level),
                            selected: _level == level,
                            onSelected: (_) => setState(() => _level = level),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${uiText(lang, ar: '${filtered.length} جملة', pt: '${filtered.length} frases', other: '${filtered.length} sentences')}'
                      ' · ${state.repeat}×',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: filtered.isEmpty ? null : _start,
                      icon: const Icon(Icons.play_arrow),
                      label: Text(
                        uiText(
                          lang,
                          ar: 'ابدأ الاستماع',
                          pt: 'Ouvir agora',
                          other: 'Start listening',
                        ),
                      ),
                    ),
                  ],
                ),
        bottomNavigationBar:
            _started
                ? VlcPlayerBar(
                  controller: PlaylistAudioController.instance,
                  lang: lang,
                  showRepeat: false,
                  showShuffle: false,
                )
                : null,
      ),
    );
  }
}
