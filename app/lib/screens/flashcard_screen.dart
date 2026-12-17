import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/course_models.dart';
import '../services/app_state.dart';
import '../services/sentence_listening_service.dart';
import '../services/content_index.dart';
import '../services/fsrs.dart';
import '../services/progress_service.dart';
import '../services/street_cards_service.dart';
import '../services/weak_spot_service.dart';
import '../widgets/audio_button.dart';
import '../widgets/app_selection_area.dart';
import '../widgets/credit_footer.dart';
import '../services/ui_text.dart';

class FlashcardScreen extends StatefulWidget {
  /// When true the session starts with the weakest due cards
  /// (lowest stability, most lapses) instead of an arbitrary shuffle.
  final bool weakestFirst;

  /// Maximum cards in a weak review session.
  final int limit;

  /// Restrict the deck to one lesson's vocabulary, for "practice this lesson".
  final String? lesson;

  const FlashcardScreen({
    super.key,
    this.weakestFirst = false,
    this.limit = 20,
    this.lesson,
  });

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

/// One review card. Word, SRS key and example travel together in a single
/// object so a shuffle can never pair a word with another card's key.
class _Flashcard {
  final VocabWord word;
  final String key;
  final TriText? example;

  /// A copy queued by "Again". Repeats are never requeued again, otherwise a
  /// single lapse with x10 could grow the deck by 10x every pass.
  final bool repeat;
  const _Flashcard(this.word, this.key, this.example, {this.repeat = false});
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  List<_Flashcard>? _deck;
  int _index = 0;
  bool _revealed = false;
  int _known = 0;
  int _again = 0;
  bool _loading = true;
  bool _done = false;
  int _repeatCount = 1;
  bool _busy = false;
  static const List<int> _repeatOptions = [1, 3, 7, 10];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // The flashcard menu and Settings share one repeat count: it is the audio
    // repeat count, so picking x10 must replay the clip ten times.
    final repeatCount = context.read<AppState>().repeat;
    final index = await ContentIndexRepository.instance.load();
    final fsrs = await ProgressService.instance.getFsrsCards();
    final due = await ProgressService.instance.getDueFsrsCards();
    final allKeys = fsrs.keys.toSet();
    // A focused review drills the weakest cards even when they are not due
    // yet; limiting it to due cards hides the card you just failed until
    // tomorrow, so the drill silently became a normal shuffle.
    // Ranked order matters for a weak review, so keep the list, not a set.
    final weakPool = widget.weakestFirst ? fsrs : due;
    final weakOrder =
        widget.weakestFirst && weakPool.isNotEmpty
            ? weakestFirstCards(
              weakPool,
              limit: widget.limit,
            ).map((c) => c.key).toList()
            : null;
    final weakRank = <String, int>{
      if (weakOrder != null)
        for (var i = 0; i < weakOrder.length; i++) weakOrder[i]: i,
    };
    final streetCards = await StreetCardsService.instance.all();
    final streetById = {for (final c in streetCards) c.id: c};
    final cards = <_Flashcard>[];
    final lessonOnly = widget.lesson != null;
    for (final v in index.vocab) {
      final key = v.key;
      if (lessonOnly && v.lesson != widget.lesson) continue;
      if (weakRank.isNotEmpty && !weakRank.containsKey(key)) continue;
      final inSrs = allKeys.contains(key);
      final isDue = due.containsKey(key);
      final isUnseen = !inSrs;
      // A lesson review shows every word of that lesson, due or not.
      if (lessonOnly || weakRank.isNotEmpty || isDue || isUnseen) {
        cards.add(
          _Flashcard(
            VocabWord(v.text.pt, v.ipa, v.text.en, v.text.ar),
            key,
            v.example,
          ),
        );
      }
    }
    // User-captured street cards live in the same FSRS queue but not in the
    // course content index, so pull their text from local storage.
    if (!lessonOnly) {
      for (final entry in weakPool.entries) {
        if (!entry.key.startsWith(StreetCardsService.idPrefix)) continue;
        if (weakRank.isNotEmpty && !weakRank.containsKey(entry.key)) continue;
        final street = streetById[entry.key];
        if (street == null || street.pt.isEmpty) continue;
        cards.add(
          _Flashcard(
            VocabWord(street.pt, '', street.en, street.ar),
            entry.key,
            null,
          ),
        );
      }
    }
    // Difficult Listen-all sentences join the same FSRS queue.
    if (!lessonOnly) {
      final listening = await SentenceListeningRepository.instance.load();
      final byKey = {for (final s in listening) difficultSentenceKey(s): s};
      for (final entry in weakPool.entries) {
        if (!entry.key.startsWith(difficultSentencePrefix)) continue;
        if (weakRank.isNotEmpty && !weakRank.containsKey(entry.key)) continue;
        final sentence = byKey[entry.key];
        if (sentence == null) continue;
        cards.add(
          _Flashcard(
            VocabWord(sentence.pt, '', sentence.en, sentence.ar),
            entry.key,
            null,
          ),
        );
      }
    }
    if (weakRank.isNotEmpty) {
      // Weakest first: the ranking from weakestFirstCards is the deck order.
      cards.sort((a, b) => weakRank[a.key]!.compareTo(weakRank[b.key]!));
    } else {
      cards.shuffle(Random());
    }
    if (!mounted) return;
    setState(() {
      _deck = cards;
      _repeatCount = repeatCount;
      _loading = false;
    });
  }

  Future<void> _setRepeatCount(int count) async {
    await context.read<AppState>().setRepeat(count);
    if (!mounted) return;
    setState(() => _repeatCount = count);
  }

  Future<void> _next({required int rating}) async {
    if (_busy || _done) return;
    _busy = true;
    final card = _deck![_index];
    // The card advances only after the writes land, so a second tap cannot
    // rate the next (still hidden) card.
    setState(() => _revealed = false);
    try {
      // Awaited: both writes are read-modify-write on the same store, so
      // firing them unawaited loses updates when taps arrive quickly.
      await ProgressService.instance.markSrs(card.key, known: rating > 1);
      await ProgressService.instance.incrementFlashcardsReviewed(1);
      if (rating <= 1) {
        await WeakSpotService.instance.record('vocabulary');
      }
    } finally {
      _busy = false;
    }
    if (!mounted) return;
    setState(() {
      if (rating > 1) {
        _known++;
      } else {
        _again++;
        if (!card.repeat) {
          final repeats = _repeatCount.clamp(1, _repeatOptions.last);
          for (int i = 0; i < repeats; i++) {
            _deck!.add(
              _Flashcard(card.word, card.key, card.example, repeat: true),
            );
          }
        }
      }
      _index++;
      if (_index >= _deck!.length) {
        _done = true;
      }
    });
  }

  void _newSession() {
    setState(() {
      // The whole card moves together, so its SRS key stays correct.
      _deck!.shuffle(Random());
      _index = 0;
      _known = 0;
      _again = 0;
      _done = false;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AppState>().lang;

    if (_loading) {
      return AppSelectionArea(
        child: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    final deck = _deck!;
    final done = _done || _index >= deck.length;

    return AppSelectionArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            uiText(
              lang,
              ar: 'بطاقات التعلم',
              pt: 'Cartões de estudo',
              other: 'Flashcards',
            ),
          ),
          actions: [
            PopupMenuButton<int>(
              icon: const Icon(Icons.replay),
              tooltip: uiText(
                lang,
                ar: 'عدد التكرارات',
                pt: 'Número de repetições',
                other: 'Repeat count',
              ),
              onSelected: _setRepeatCount,
              itemBuilder:
                  (_) =>
                      _repeatOptions
                          .map(
                            (c) => PopupMenuItem(
                              value: c,
                              child: Text(_repeatCount == c ? '×$c ✓' : '×$c'),
                            ),
                          )
                          .toList(),
            ),
          ],
        ),
        body:
            done
                ? _buildResult(lang)
                : _buildCard(
                  deck[_index].word,
                  lang,
                  deck.length,
                  deck[_index].example,
                ),
      ),
    );
  }

  Widget _buildResult(String lang) {
    final total = _known + _again;
    final pct = total == 0 ? 0 : (_known * 100 / total).round();
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.emoji_events,
                    size: 72,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    uiText(
                      lang,
                      ar: 'انتهت الجلسة!',
                      pt: 'Sessão concluída!',
                      other: 'Session complete!',
                    ),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    uiText(
                      lang,
                      ar: 'عرفت $pct٪',
                      pt: 'Você acertou $pct%',
                      other: 'You knew $pct%',
                    ),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    uiText(
                      lang,
                      ar: 'معروف: $_known · كرر لاحقًا: $_again',
                      pt: 'Acertos: $_known · Revisar depois: $_again',
                      other: 'Known: $_known · Review again: $_again',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _newSession,
                    child: Text(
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
        ),
        const CreditFooter(),
      ],
    );
  }

  Widget _buildCard(VocabWord word, String lang, int total, TriText? example) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_index + 1}/$total',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              Text(
                uiText(
                  lang,
                  ar: 'أصايب: $_known · أخطاء: $_again',
                  pt: 'Acertos: $_known · Erros: $_again',
                  other: 'Known: $_known · Errors: $_again',
                ),
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _revealed = !_revealed),
            child: Card(
              margin: const EdgeInsets.all(16),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        word.pt,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        word.ipa,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 12),
                      AudioButton(text: word.pt, lang: 'pt'),
                      const SizedBox(height: 16),
                      if (_revealed) ...[
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          word.tr(lang),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        if (word.ar.isNotEmpty && word.ar != word.tr(lang))
                          Text(
                            word.ar,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        if (example != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            example.pt,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontStyle: FontStyle.italic),
                          ),
                          if (example.en.isNotEmpty)
                            Text(
                              example.en,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          if (example.ar.isNotEmpty)
                            Text(
                              example.ar,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ] else
                        Text(
                          uiText(
                            lang,
                            ar: 'اضغط للكشف عن المعنى',
                            pt: 'Toque para revelar',
                            other: 'Tap to reveal',
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_revealed)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children:
                      _repeatOptions.map((c) {
                        final isSelected = _repeatCount == c;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    isSelected
                                        ? Theme.of(
                                          context,
                                        ).colorScheme.primaryContainer
                                        : null,
                              ),
                              onPressed: () => _setRepeatCount(c),
                              child: Text('×$c'),
                            ),
                          ),
                        );
                      }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _next(rating: 1),
                        icon: const Icon(Icons.refresh, color: Colors.orange),
                        label: Text(
                          uiText(
                            lang,
                            ar: 'مرة أخرى',
                            pt: 'De novo',
                            other: 'Again',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _next(rating: 3),
                        icon: const Icon(Icons.check),
                        label: Text(
                          uiText(
                            lang,
                            ar: 'أعرفها',
                            pt: 'Sei',
                            other: 'I know it',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        onPressed: () => _next(rating: 4),
                        icon: const Icon(Icons.flash_on),
                        label: Text(
                          uiText(lang, ar: 'سهل', pt: 'Fácil', other: 'Easy'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const CreditFooter(),
      ],
    );
  }
}
