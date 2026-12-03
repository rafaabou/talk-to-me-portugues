import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/speech_drills.dart';
import '../services/app_state.dart';
import '../services/content_index.dart';
import '../services/progress_service.dart';
import '../services/speech_drill_repository.dart';
import '../services/speech_service.dart';
import '../services/speaking_drill_service.dart';
import '../services/street_cards_service.dart';
import '../services/ui_text.dart';
import '../services/voice_compare_service.dart';
import '../widgets/app_selection_area.dart';
import '../widgets/audio_button.dart';
import '../widgets/credit_footer.dart';

/// Active speaking (module 3): shadowing with a pronunciation score plus a
/// hesitation-phrase reference. The daily goal counts every scored attempt.
class SpeakingGymScreen extends StatefulWidget {
  const SpeakingGymScreen({super.key});

  @override
  State<SpeakingGymScreen> createState() => _SpeakingGymScreenState();
}

class _SpeakingGymScreenState extends State<SpeakingGymScreen> {
  ContentIndex? _index;
  FillerKit? _fillers;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final index = await ContentIndexRepository.instance.load();
    final fillers = await SpeechDrillRepository.instance.loadFillers();
    if (!mounted) return;
    setState(() {
      _index = index;
      _fillers = fillers;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AppState>().lang;
    final index = _index;
    final fillers = _fillers;
    return AppSelectionArea(
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              uiText(
                lang,
                ar: 'صالة التحدث',
                pt: 'Sala de fala',
                other: 'Speaking gym',
              ),
            ),
            bottom: TabBar(
              tabs: [
                Tab(
                  text: uiText(
                    lang,
                    ar: 'الترديد',
                    pt: 'Shadowing',
                    other: 'Shadowing',
                  ),
                ),
                Tab(
                  text: uiText(
                    lang,
                    ar: 'التردد',
                    pt: 'Hesitação',
                    other: 'Hesitation',
                  ),
                ),
              ],
            ),
          ),
          body:
              index == null || fillers == null
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                    children: [
                      _ShadowingTab(
                        key: ValueKey(lang),
                        dialogue: index.dialogue,
                        lang: lang,
                      ),
                      _FillersTab(fillers: fillers.fillers, lang: lang),
                    ],
                  ),
        ),
      ),
    );
  }
}

class _GoalBar extends StatelessWidget {
  final String lang;
  const _GoalBar({required this.lang});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final goalSeconds = state.speakingGoalMinutes * 60;
    final value = (state.speakingSecondsToday / goalSeconds).clamp(0.0, 1.0);
    final minutes = state.speakingSecondsToday ~/ 60;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.mic_none, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    uiText(
                      lang,
                      ar: 'هدف التحدث اليومي',
                      pt: 'Meta de fala de hoje',
                      other: 'Today\'s speaking goal',
                    ),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text('$minutes/${state.speakingGoalMinutes} min'),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: value,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShadowingTab extends StatefulWidget {
  final List<IndexDialogue> dialogue;
  final String lang;
  const _ShadowingTab({super.key, required this.dialogue, required this.lang});

  @override
  State<_ShadowingTab> createState() => _ShadowingTabState();
}

class _ShadowingTabState extends State<_ShadowingTab> {
  List<ShadowPrompt> _prompts = const [];
  int _index = 0;
  VoiceScore? _score;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _prompts = buildShadowingPrompts(widget.dialogue, lang: widget.lang);
  }

  void _restart() {
    setState(() {
      _prompts = buildShadowingPrompts(widget.dialogue, lang: widget.lang);
      _index = 0;
      _score = null;
    });
  }

  void _next() {
    if (_index + 1 >= _prompts.length) return;
    setState(() {
      _index++;
      _score = null;
    });
  }

  Future<void> _speak(String expected) async {
    if (_busy) return;
    final lang = widget.lang;
    if (!SpeechService.instance.available) {
      final ok = await SpeechService.instance.ensureInitialized();
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                uiText(
                  lang,
                  ar: 'التعرف على الصوت غير متاح',
                  pt: 'Reconhecimento de voz indisponível',
                  other: 'Speech recognition unavailable',
                ),
              ),
            ),
          );
        return;
      }
    }
    setState(() => _busy = true);
    final state = context.read<AppState>();
    final started = DateTime.now();
    final outcome = await SpeechService.instance.listenOnce(
      localeId: SpeechService.localeForLang('pt'),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!outcome.ok) return;
    final seconds = speakingSecondsFor(DateTime.now().difference(started));
    await ProgressService.instance.incrementSpeakingDone();
    await state.addSpeakingSeconds(seconds);
    if (!mounted) return;
    setState(() {
      _score = VoiceCompareService.compare(expected, outcome.text ?? '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    if (_prompts.isEmpty) {
      return Center(
        child: Text(
          uiText(
            lang,
            ar: 'لا توجد بيانات كافية',
            pt: 'Sem dados suficientes',
            other: 'Not enough data',
          ),
        ),
      );
    }
    final prompt = _prompts[_index];
    final scheme = Theme.of(context).colorScheme;
    final done = _index + 1 >= _prompts.length && _score != null;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _GoalBar(lang: lang),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '${_index + 1}/${_prompts.length}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            IconButton(
              tooltip: uiText(
                lang,
                ar: 'إعادة',
                pt: 'Recomeçar',
                other: 'Restart',
              ),
              icon: const Icon(Icons.refresh),
              onPressed: _restart,
            ),
          ],
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  prompt.pt,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                if (prompt.meaning.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    prompt.meaning,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AudioButton(text: prompt.pt, lang: 'pt', uiLang: lang),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _speak(prompt.pt),
                      icon: Icon(_busy ? Icons.hourglass_top : Icons.mic),
                      label: Text(
                        uiText(lang, ar: 'كرر', pt: 'Repetir', other: 'Repeat'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_score != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${uiText(lang, ar: 'النتيجة', pt: 'Pontuação', other: 'Score')}: ${_score!.score}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color:
                          _score!.passed
                              ? Colors.green
                              : _score!.retry
                              ? Colors.orange
                              : scheme.error,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${uiText(lang, ar: 'سمعت', pt: 'Ouvi', other: 'Heard')}: ${_score!.heard}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  if (!done)
                    FilledButton.icon(
                      onPressed: _next,
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(
                        uiText(
                          lang,
                          ar: 'التالي',
                          pt: 'Próxima',
                          other: 'Next',
                        ),
                      ),
                    )
                  else
                    FilledButton.icon(
                      onPressed: _restart,
                      icon: const Icon(Icons.replay),
                      label: Text(
                        uiText(
                          lang,
                          ar: 'جلسة جديدة',
                          pt: 'Nova sessão',
                          other: 'New session',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        const CreditFooter(),
      ],
    );
  }
}

class _FillersTab extends StatelessWidget {
  final List<Filler> fillers;
  final String lang;
  const _FillersTab({required this.fillers, required this.lang});

  Future<void> _save(BuildContext context, Filler f) async {
    await StreetCardsService.instance.add(
      pt: f.pt,
      note: 'Filler: ${f.en}',
      source: 'hesitation',
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            uiText(
              lang,
              ar: 'أُضيفت إلى البطاقات',
              pt: 'Adicionado aos cartões',
              other: 'Added to your cards',
            ),
          ),
          duration: const Duration(seconds: 1),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: fillers.length + 1,
      itemBuilder: (context, i) {
        if (i == fillers.length) return const CreditFooter();
        final f = fillers[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.pt,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(f.en, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        f.note.tr(lang),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                AudioButton(
                  text: f.pt,
                  lang: 'pt',
                  uiLang: lang,
                  compact: true,
                ),
                IconButton(
                  tooltip: uiText(
                    lang,
                    ar: 'حفظ',
                    pt: 'Salvar',
                    other: 'Save card',
                  ),
                  icon: const Icon(Icons.bookmark_add_outlined),
                  onPressed: () => _save(context, f),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
