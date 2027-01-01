import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/audio_cache.dart';
import '../core/audio_url.dart';
import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});
  @override
  ConsumerState<QuranScreen> createState() => _State();
}

class _State extends ConsumerState<QuranScreen> {
  String query = '';
  int? juzFilter;

  @override
  Widget build(BuildContext context) {
    final l = langOf(ref);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('আল-কুরআন', 'Al-Quran'))),
      body: DataGate(builder: (data) {
        var surahs = data.surahs.where((s) {
          final q = query.trim().toLowerCase();
          final matches = q.isEmpty ||
              s.nameEn.toLowerCase().contains(q) ||
              s.nameTr.toLowerCase().contains(q) ||
              s.number.toString() == q ||
              s.nameAr.contains(q);
          final juzOk =
              juzFilter == null || s.ayahs.any((a) => a.juz == juzFilter);
          return matches && juzOk;
        }).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l.t('সূরা খুঁজুন (নাম/নম্বর)', 'Search surah (name/number)'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  ChoiceChip(
                    label: Text(l.t('সব সূরা', 'All surahs')),
                    selected: juzFilter == null,
                    onSelected: (_) => setState(() => juzFilter = null),
                  ),
                  for (var j = 1; j <= 30; j++) ...[
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text('${l.t('পারা', 'Juz')} $j'),
                      selected: juzFilter == j,
                      onSelected: (_) => setState(() => juzFilter = j),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: surahs.length,
                itemBuilder: (_, i) {
                  final s = surahs[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: emerald.withValues(alpha: 0.12),
                      child: Text('${s.number}',
                          style: const TextStyle(
                              color: emerald, fontWeight: FontWeight.bold)),
                    ),
                    title: Text('${s.nameEn} · ${s.nameTr}'),
                    subtitle: Text(
                        '${s.revelation} · ${s.ayahs.length} ${l.t('আয়াত', 'ayahs')} · ${l.t('পারা', 'Juz')} ${s.ayahs.first.juz}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (ref.watch(appStateProvider)
                            .downloadedSurahs
                            .contains(s.number))
                          const Icon(Icons.download_done,
                              color: emerald, size: 19),
                        const SizedBox(width: 6),
                        Text(s.nameAr,
                            style: const TextStyle(fontSize: 18)),
                      ],
                    ),
                    onTap: () => context.push('/quran/${s.number}'),
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}

class QuranReaderScreen extends ConsumerStatefulWidget {
  final int surah;
  const QuranReaderScreen({super.key, required this.surah});
  @override
  ConsumerState<QuranReaderScreen> createState() => _ReaderState();
}

class _ReaderState extends ConsumerState<QuranReaderScreen> {
  final _player = AudioPlayer();
  int? _currentAyah; // 1-based ayah being played
  bool _playing = false;
  bool _repeat = false;
  bool _loading = false;
  StreamSubscription<PlayerState>? _sub;
  bool _downloading = false;
  double _downloadProgress = 0;

  @override
  void initState() {
    super.initState();
    _sub = _player.playerStateStream.listen((ps) {
      if (!mounted) return;
      setState(() {
        _playing = ps.playing;
        _loading = ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering;
      });
      if (ps.processingState == ProcessingState.completed) {
        _onCompleted();
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _playAyah(int ayah, int totalAyahs) async {
    final url = ayahAudioUrl(widget.surah, ayah);
    if (url == null) return;
    setState(() {
      _currentAyah = ayah;
      _loading = true;
    });
    try {
      // Offline cache first; stream only when not downloaded.
      final cached = await AudioCache.cachedPath(widget.surah, ayah);
      if (cached != null) {
        await _player.setFilePath(cached);
      } else {
        await _player.setUrl(url);
      }
      await _player.play();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _playing = false;
      });
      final l = L(ref.read(appStateProvider).lang);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l.t(
              'অডিও চালানো যায়নি — ডাউনলোড করা না থাকলে ইন্টারনেট লাগবে। সূরাটি ডাউনলোড করে অফলাইনে শুনুন।',
              'Could not play audio — internet is needed unless downloaded. Download the surah to listen offline.'))));
    }
  }

  void _onCompleted() {
    final ayah = _currentAyah;
    if (ayah == null) return;
    final total = ayahCounts[widget.surah - 1];
    if (_repeat) {
      _playAyah(ayah, total);
    } else if (ayah < total) {
      _playAyah(ayah + 1, total);
    } else {
      setState(() {
        _playing = false;
        _currentAyah = null;
      });
    }
  }

  Future<void> _downloadSurah(L l) async {
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });
    var ok = false;
    try {
      ok = await AudioCache.downloadSurah(widget.surah,
          onProgress: (done, total) {
        if (mounted) {
          setState(() => _downloadProgress = total == 0 ? 0 : done / total);
        }
      });
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _downloading = false);
    if (ok) {
      final state = ref.read(appStateProvider);
      ref.read(appStateProvider.notifier).update(state.copyWith(
          downloadedSurahs: {...state.downloadedSurahs, widget.surah}));
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? l.t('ডাউনলোড সম্পন্ন — এখন অফলাইনেও তিলাওয়াত চলবে।',
                'Download complete — recitation now works offline.')
            : l.t('ডাউনলোড ব্যর্থ — ইন্টারনেট পরীক্ষা করে আবার চেষ্টা করুন (আগের অংশ সংরক্ষিত আছে)।',
                'Download failed — check internet and retry (progress is kept).'))));
  }

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      appBar: AppBar(
        title: Text('${l.t('সূরা', 'Surah')} $surah'),
        actions: [
          IconButton(
            icon: const Icon(Icons.text_decrease),
            tooltip: l.t('আরবি ছোট', 'Smaller Arabic'),
            onPressed: () => ref.read(appStateProvider.notifier).update(
                state.copyWith(
                    arabicFont: (state.arabicFont - 2).clamp(18, 44))),
          ),
          IconButton(
            icon: const Icon(Icons.text_increase),
            tooltip: l.t('আরবি বড়', 'Larger Arabic'),
            onPressed: () => ref.read(appStateProvider.notifier).update(
                state.copyWith(
                    arabicFont: (state.arabicFont + 2).clamp(18, 44))),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              final n = ref.read(appStateProvider.notifier);
              if (v == 'bn') n.update(state.copyWith(showBn: !state.showBn));
              if (v == 'en') n.update(state.copyWith(showEn: !state.showEn));
              if (v == 'tafsir') {
                n.update(state.copyWith(showTafsir: !state.showTafsir));
              }
              if (v == 'wbw') {
                n.update(
                    state.copyWith(showWordByWord: !state.showWordByWord));
              }
              if (v == 'dark') {
                n.update(state.copyWith(
                    themeMode: state.themeMode == 'dark' ? 'light' : 'dark'));
              }
            },
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                  value: 'bn',
                  checked: state.showBn,
                  child: Text(l.t('বাংলা অনুবাদ', 'Bangla translation'))),
              CheckedPopupMenuItem(
                  value: 'en',
                  checked: state.showEn,
                  child: Text(l.t('ইংরেজি অনুবাদ', 'English translation'))),
              CheckedPopupMenuItem(
                  value: 'wbw',
                  checked: state.showWordByWord,
                  child: Text(l.t('শব্দে-শব্দে অর্থ (ফাতিহা + ৩০তম পারা)',
                      'Word-by-word (Al-Fatihah + Juz 30)'))),
              CheckedPopupMenuItem(
                  value: 'tafsir',
                  checked: state.showTafsir,
                  child: Text(l.t('তাফসীর (আল-মুয়াসসার, আরবি)',
                      'Tafsir (al-Muyassar, Arabic)'))),
              PopupMenuItem(
                  value: 'dark',
                  child: Text(l.t('রাতের মোড চালু/বন্ধ', 'Toggle night mode'))),
            ],
          ),
        ],
      ),
      bottomNavigationBar: _audioBar(l),
      body: DataGate(builder: (data) {
        final s = data.surahs[surah - 1];
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: s.ayahs.length + 1,
          itemBuilder: (_, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    Text(s.nameAr, style: const TextStyle(fontSize: 30)),
                    Text('${s.nameEn} · ${s.nameTr} · ${s.revelation} · '
                        '${s.ayahs.length} ${l.t('আয়াত', 'ayahs')}'),
                    const SizedBox(height: 6),
                    Text(
                      l.t('অনুবাদ: মুহিউদ্দীন খান (বাংলা) · সহীহ ইন্টারন্যাশনাল (ইংরেজি)',
                          'Translation: Muhiuddin Khan (BN) · Saheeh International (EN)'),
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.t('🔊 তিলাওয়াত: মিশারী রাশিদ আল-আফাসী (Islamic Network CDN) — ডাউনলোড করলে অফলাইনেও চলবে',
                          '🔊 Recitation: Mishary Rashid Alafasy (Islamic Network CDN) — download for offline listening'),
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    if (!audioCacheSupported)
                      Text(
                        l.t('ওয়েবে অডিও ডাউনলোড নেই — শুধু অনলাইন স্ট্রিমিং।',
                            'Audio download is not available on web — streaming only.'),
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      )
                    else if (state.downloadedSurahs.contains(surah))
                      Chip(
                        avatar: const Icon(Icons.download_done,
                            color: emerald, size: 18),
                        label: Text(l.t('অফলাইন অডিও ডাউনলোড করা আছে',
                            'Offline audio downloaded')),
                      )
                    else if (_downloading)
                      Column(
                        children: [
                          LinearProgressIndicator(
                              value: _downloadProgress, minHeight: 8),
                          const SizedBox(height: 6),
                          Text(
                              '${l.t('ডাউনলোড হচ্ছে', 'Downloading')}… ${(_downloadProgress * 100).round()}%'),
                        ],
                      )
                    else
                      OutlinedButton.icon(
                        icon: const Icon(Icons.download_outlined),
                        label: Text(l.t(
                            'এই সূরার অডিও ডাউনলোড (অফলাইন)',
                            'Download this surah audio (offline)')),
                        onPressed: () => _downloadSurah(l),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      data.wordByWord.containsKey(surah)
                          ? l.t('শব্দে-শব্দে অর্থ এই সূরায় আছে — উপরের মেনু থেকে চালু করুন (উৎস: Quran Foundation)।',
                              'Word-by-word meanings available for this surah — enable from the menu above (Quran data provided by Quran Foundation).')
                          : l.t('শব্দে-শব্দে অর্থ এখন ফাতিহা ও ৩০তম পারায় আছে; বাকি সূরা পরবর্তী ধাপে।',
                              'Word-by-word currently covers Al-Fatihah and Juz 30; other surahs come later.'),
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    if (data.tafsir.containsKey(surah)) ...[
                      const SizedBox(height: 6),
                      Text(
                        l.t('তাফসীর: আল-মুয়াসসার (কিং ফাহাদ কমপ্লেক্স, আরবি) — উপরের মেনু থেকে চালু করুন। বাংলা/ইংরেজি তাফসীর পরবর্তী ধাপে।',
                            'Tafsir: al-Muyassar (King Fahad Complex, Arabic) — enable from the menu above. BN/EN tafsir comes later.'),
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              );
            }
            final ayah = s.ayahs[i - 1];
            final key = '$surah:$i';
            final bookmarked = state.bookmarks.contains(key);
            final isCurrent = _currentAyah == i;
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 5),
              color: isCurrent
                  ? emerald.withValues(alpha: 0.10)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Chip(label: Text('$surah:$i')),
                        const SizedBox(width: 6),
                        Chip(
                            label: Text(
                                '${l.t('পারা', 'Juz')} ${ayah.juz}')),
                        const Spacer(),
                        IconButton(
                          icon: Icon(isCurrent && _playing
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_outline),
                          color: emerald,
                          tooltip: l.t('তিলাওয়াত শুনুন (অনলাইন)',
                              'Play recitation (online)'),
                          onPressed: () async {
                            if (isCurrent && _playing) {
                              await _player.pause();
                            } else if (isCurrent) {
                              await _player.play();
                            } else {
                              await _playAyah(i, s.ayahs.length);
                            }
                          },
                        ),
                        IconButton(
                          icon: Icon(bookmarked
                              ? Icons.bookmark
                              : Icons.bookmark_border),
                          color: bookmarked ? gold : null,
                          tooltip: l.t('বুকমার্ক', 'Bookmark'),
                          onPressed: () {
                            final next = {...state.bookmarks};
                            bookmarked
                                ? next.remove(key)
                                : next.add(key);
                            ref
                                .read(appStateProvider.notifier)
                                .update(state.copyWith(
                                    bookmarks: next, lastRead: key));
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ArabicText(ayah.ar, fontSize: state.arabicFont),
                    if (state.showWordByWord &&
                        data.wordsAt(surah, i) != null) ...[
                      const SizedBox(height: 12),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final w in data.wordsAt(surah, i)!)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: emerald.withValues(alpha: 0.07),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: emerald.withValues(alpha: 0.25)),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(w['ar'] as String,
                                        style: TextStyle(
                                            fontSize: state.arabicFont - 4)),
                                    if ((w['tr'] as String?) != null)
                                      Text(w['tr'] as String,
                                          style: TextStyle(
                                              fontStyle: FontStyle.italic,
                                              fontSize: 12,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary)),
                                    if ((w['bn'] as String?) != null &&
                                        l.bn)
                                      Text(w['bn'] as String,
                                          style: const TextStyle(fontSize: 13)),
                                    if ((w['en'] as String?) != null && l.en)
                                      Text(w['en'] as String,
                                          style: TextStyle(
                                              fontSize: 12.5,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (state.showBn) ...[
                      const SizedBox(height: 10),
                      Text(ayah.bn,
                          style: const TextStyle(fontSize: 16, height: 1.5)),
                    ],
                    if (state.showEn) ...[
                      const SizedBox(height: 6),
                      Text(ayah.en,
                          style: TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant)),
                    ],
                    if (state.showTafsir &&
                        data.tafsirAt(surah, i) != null) ...[
                      const Divider(height: 22),
                      Text(
                          l.t('তাফসীর আল-মুয়াসসার · Tafsir al-Muyassar',
                              'Tafsir al-Muyassar'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: emerald)),
                      const SizedBox(height: 6),
                      ArabicText(data.tafsirAt(surah, i)!,
                          fontSize: state.arabicFont - 6),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }

  Widget _audioBar(L l) {
    final total = ayahCounts[widget.surah - 1];
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          border: Border(
              top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant)),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.skip_previous),
              tooltip: l.t('আগের আয়াত', 'Previous ayah'),
              onPressed: _currentAyah != null && _currentAyah! > 1
                  ? () => _playAyah(_currentAyah! - 1, total)
                  : null,
            ),
            IconButton(
              icon: _loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Icon(_playing
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled),
              iconSize: 38,
              color: emerald,
              tooltip: l.t('চালান/থামান (অনলাইন অডিও)',
                  'Play/pause (online audio)'),
              onPressed: () async {
                if (_playing) {
                  await _player.pause();
                } else if (_currentAyah != null) {
                  await _player.play();
                } else {
                  await _playAyah(1, total);
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.skip_next),
              tooltip: l.t('পরের আয়াত', 'Next ayah'),
              onPressed: _currentAyah != null && _currentAyah! < total
                  ? () => _playAyah(_currentAyah! + 1, total)
                  : null,
            ),
            IconButton(
              icon: Icon(Icons.repeat_one,
                  color: _repeat ? emerald : null),
              tooltip: l.t('আয়াত পুনরাবৃত্তি', 'Repeat ayah'),
              onPressed: () => setState(() => _repeat = !_repeat),
            ),
            Expanded(
              child: Text(
                _currentAyah == null
                    ? l.t('তিলাওয়াত শুনতে ▶ চাপুন (অনলাইন)',
                        'Tap ▶ for recitation (online)')
                    : '${l.t('আয়াত', 'Ayah')} $_currentAyah/$total${_repeat ? ' · 🔂' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Memorization academy: short surahs with progress = bookmarked/last-read
/// tracking and ayah-by-ayah reading. Revision reminder is in-app
/// (last-read card on Home); notifications are a later phase.
class MemorizeScreen extends ConsumerWidget {
  const MemorizeScreen({super.key});

  static const shortSurahs = [1, 103, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 36, 56, 67, 78];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = langOf(ref);
    final state = ref.watch(appStateProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('সূরা মুখস্থ একাডেমি', 'Surah Memorization'))),
      body: DataGate(builder: (data) {
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            BiText(
                l,
                'আয়াত ধরে ধরে পড়ুন, বুকমার্ক দিয়ে অগ্রগতি রাখুন। প্রতিদিন আগের অংশ পুনরাবৃত্তি করুন।',
                'Read ayah by ayah and track progress with bookmarks. Revise the previous portion daily.'),
            const SizedBox(height: 10),
            for (final n in shortSurahs)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                      backgroundColor: emerald.withValues(alpha: 0.12),
                      child: Text('$n',
                          style: const TextStyle(color: emerald))),
                  title: Text(
                      '${data.surahs[n - 1].nameEn} · ${data.surahs[n - 1].nameTr}'),
                  subtitle: Text(
                      '${data.surahs[n - 1].ayahs.length} ${l.t('আয়াত', 'ayahs')} · ${l.t('বুকমার্ক', 'bookmarks')}: ${state.bookmarks.where((b) => b.startsWith('$n:')).length}'),
                  trailing: Text(data.surahs[n - 1].nameAr,
                      style: const TextStyle(fontSize: 17)),
                  onTap: () => context.push('/quran/$n'),
                ),
              ),
          ],
        );
      }),
    );
  }
}
