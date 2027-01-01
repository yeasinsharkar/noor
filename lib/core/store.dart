import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Language mode: 'both' (default, Bangla primary + English secondary),
/// 'bn' (Bangla only), 'en' (English only).
const _unset = Object();

class AppState {
  final bool onboarded;
  final String lang;
  final String themeMode; // system | light | dark
  final String methodId;
  final String madhab; // hanafi | shafi
  final double lat, lng, tzOffset;
  final String locationName;
  final double arabicFont;
  final bool showBn, showEn;
  final Set<String> bookmarks; // "surah:ayah"
  final String? lastRead; // "surah:ayah"
  final Set<int> favAsma;
  final Set<String> favHadith; // "collection:number"
  final Set<String> salahDone;
  final Map<String, dynamic> tracker; // date -> record
  final Map<String, int> dhikrToday;
  final String dhikrDate;
  final List<String> customDhikr;
  final List<Map<String, dynamic>> quizHistory;
  final Map<String, int> adjustments;
  final bool notifEnabled;
  final Map<String, bool> notifPrayers; // fajr/dhuhr/asr/maghrib/isha
  final int notifMinutes; // remind this many minutes before prayer
  final Set<String> hajjChecklistDone;
  final Set<String> vocabKnown; // Arabic vocab words marked known
  // v0.3.0
  final bool azkarMorningEnabled;
  final String azkarMorningTime; // HH:mm device-local
  final bool azkarEveningEnabled;
  final String azkarEveningTime;
  final bool fridayReminder;
  final Set<String> storiesRead;
  final String? pinHash; // salted iterated SHA-256, never plaintext
  final String? pinSalt;
  final Set<int> downloadedSurahs; // ayah audio cached on device
  final bool showTafsir;
  // v0.4.0
  final bool showWordByWord;
  final List<Map<String, dynamic>> plannerTasks; // {id,date,block,title,done}
  final List<Map<String, dynamic>> journalEntries; // {id,date,kind,text}
  final List<Map<String, dynamic>> sadaqahRecords; // {id,date,amount,category,note}
  final Set<String> qurbaniDone;

  const AppState({
    this.onboarded = false,
    this.lang = 'both',
    this.themeMode = 'system',
    this.methodId = 'karachi',
    this.madhab = 'hanafi',
    this.lat = 24.9196,
    this.lng = 89.9376,
    this.tzOffset = 6,
    this.locationName = 'জামালপুর · Jamalpur',
    this.arabicFont = 28,
    this.showBn = true,
    this.showEn = true,
    this.bookmarks = const {},
    this.lastRead,
    this.favAsma = const {},
    this.favHadith = const {},
    this.salahDone = const {},
    this.tracker = const {},
    this.dhikrToday = const {},
    this.dhikrDate = '',
    this.customDhikr = const [],
    this.quizHistory = const [],
    this.adjustments = const {},
    this.notifEnabled = false,
    this.notifPrayers = const {
      'fajr': true, 'dhuhr': true, 'asr': true, 'maghrib': true, 'isha': true,
    },
    this.notifMinutes = 0,
    this.hajjChecklistDone = const {},
    this.vocabKnown = const {},
    this.azkarMorningEnabled = false,
    this.azkarMorningTime = '06:00',
    this.azkarEveningEnabled = false,
    this.azkarEveningTime = '17:00',
    this.fridayReminder = false,
    this.storiesRead = const {},
    this.pinHash,
    this.pinSalt,
    this.downloadedSurahs = const {},
    this.showTafsir = false,
    this.showWordByWord = false,
    this.plannerTasks = const [],
    this.journalEntries = const [],
    this.sadaqahRecords = const [],
    this.qurbaniDone = const {},
  });

  AppState copyWith({
    bool? onboarded,
    String? lang,
    String? themeMode,
    String? methodId,
    String? madhab,
    double? lat,
    double? lng,
    double? tzOffset,
    String? locationName,
    double? arabicFont,
    bool? showBn,
    bool? showEn,
    Set<String>? bookmarks,
    String? lastRead,
    Set<int>? favAsma,
    Set<String>? favHadith,
    Set<String>? salahDone,
    Map<String, dynamic>? tracker,
    Map<String, int>? dhikrToday,
    String? dhikrDate,
    List<String>? customDhikr,
    List<Map<String, dynamic>>? quizHistory,
    Map<String, int>? adjustments,
    bool? notifEnabled,
    Map<String, bool>? notifPrayers,
    int? notifMinutes,
    Set<String>? hajjChecklistDone,
    Set<String>? vocabKnown,
    bool? azkarMorningEnabled,
    String? azkarMorningTime,
    bool? azkarEveningEnabled,
    String? azkarEveningTime,
    bool? fridayReminder,
    Set<String>? storiesRead,
    Object? pinHash = _unset,
    Object? pinSalt = _unset,
    Set<int>? downloadedSurahs,
    bool? showTafsir,
    bool? showWordByWord,
    List<Map<String, dynamic>>? plannerTasks,
    List<Map<String, dynamic>>? journalEntries,
    List<Map<String, dynamic>>? sadaqahRecords,
    Set<String>? qurbaniDone,
  }) =>
      AppState(
        onboarded: onboarded ?? this.onboarded,
        lang: lang ?? this.lang,
        themeMode: themeMode ?? this.themeMode,
        methodId: methodId ?? this.methodId,
        madhab: madhab ?? this.madhab,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        tzOffset: tzOffset ?? this.tzOffset,
        locationName: locationName ?? this.locationName,
        arabicFont: arabicFont ?? this.arabicFont,
        showBn: showBn ?? this.showBn,
        showEn: showEn ?? this.showEn,
        bookmarks: bookmarks ?? this.bookmarks,
        lastRead: lastRead ?? this.lastRead,
        favAsma: favAsma ?? this.favAsma,
        favHadith: favHadith ?? this.favHadith,
        salahDone: salahDone ?? this.salahDone,
        tracker: tracker ?? this.tracker,
        dhikrToday: dhikrToday ?? this.dhikrToday,
        dhikrDate: dhikrDate ?? this.dhikrDate,
        customDhikr: customDhikr ?? this.customDhikr,
        quizHistory: quizHistory ?? this.quizHistory,
        adjustments: adjustments ?? this.adjustments,
        notifEnabled: notifEnabled ?? this.notifEnabled,
        notifPrayers: notifPrayers ?? this.notifPrayers,
        notifMinutes: notifMinutes ?? this.notifMinutes,
        hajjChecklistDone: hajjChecklistDone ?? this.hajjChecklistDone,
        vocabKnown: vocabKnown ?? this.vocabKnown,
        azkarMorningEnabled: azkarMorningEnabled ?? this.azkarMorningEnabled,
        azkarMorningTime: azkarMorningTime ?? this.azkarMorningTime,
        azkarEveningEnabled: azkarEveningEnabled ?? this.azkarEveningEnabled,
        azkarEveningTime: azkarEveningTime ?? this.azkarEveningTime,
        fridayReminder: fridayReminder ?? this.fridayReminder,
        storiesRead: storiesRead ?? this.storiesRead,
        pinHash: pinHash == _unset ? this.pinHash : pinHash as String?,
        pinSalt: pinSalt == _unset ? this.pinSalt : pinSalt as String?,
        downloadedSurahs: downloadedSurahs ?? this.downloadedSurahs,
        showTafsir: showTafsir ?? this.showTafsir,
        showWordByWord: showWordByWord ?? this.showWordByWord,
        plannerTasks: plannerTasks ?? this.plannerTasks,
        journalEntries: journalEntries ?? this.journalEntries,
        sadaqahRecords: sadaqahRecords ?? this.sadaqahRecords,
        qurbaniDone: qurbaniDone ?? this.qurbaniDone,
      );

  Map<String, dynamic> toJson() => {
        'onboarded': onboarded,
        'lang': lang,
        'themeMode': themeMode,
        'methodId': methodId,
        'madhab': madhab,
        'lat': lat,
        'lng': lng,
        'tzOffset': tzOffset,
        'locationName': locationName,
        'arabicFont': arabicFont,
        'showBn': showBn,
        'showEn': showEn,
        'bookmarks': bookmarks.toList(),
        'lastRead': lastRead,
        'favAsma': favAsma.toList(),
        'favHadith': favHadith.toList(),
        'salahDone': salahDone.toList(),
        'tracker': tracker,
        'dhikrToday': dhikrToday,
        'dhikrDate': dhikrDate,
        'customDhikr': customDhikr,
        'quizHistory': quizHistory,
        'adjustments': adjustments,
        'notifEnabled': notifEnabled,
        'notifPrayers': notifPrayers,
        'notifMinutes': notifMinutes,
        'hajjChecklistDone': hajjChecklistDone.toList(),
        'vocabKnown': vocabKnown.toList(),
        'azkarMorningEnabled': azkarMorningEnabled,
        'azkarMorningTime': azkarMorningTime,
        'azkarEveningEnabled': azkarEveningEnabled,
        'azkarEveningTime': azkarEveningTime,
        'fridayReminder': fridayReminder,
        'storiesRead': storiesRead.toList(),
        'pinHash': pinHash,
        'pinSalt': pinSalt,
        'downloadedSurahs': downloadedSurahs.toList(),
        'showTafsir': showTafsir,
        'showWordByWord': showWordByWord,
        'plannerTasks': plannerTasks,
        'journalEntries': journalEntries,
        'sadaqahRecords': sadaqahRecords,
        'qurbaniDone': qurbaniDone.toList(),
      };

  factory AppState.fromJson(Map<String, dynamic> j) => AppState(
        onboarded: j['onboarded'] == true,
        lang: (j['lang'] as String?) ?? 'both',
        themeMode: (j['themeMode'] as String?) ?? 'system',
        methodId: (j['methodId'] as String?) ?? 'karachi',
        madhab: (j['madhab'] as String?) ?? 'hanafi',
        lat: (j['lat'] as num?)?.toDouble() ?? 24.9196,
        lng: (j['lng'] as num?)?.toDouble() ?? 89.9376,
        tzOffset: (j['tzOffset'] as num?)?.toDouble() ?? 6,
        locationName: (j['locationName'] as String?) ?? 'জামালপুর · Jamalpur',
        arabicFont: (j['arabicFont'] as num?)?.toDouble() ?? 28,
        showBn: j['showBn'] != false,
        showEn: j['showEn'] != false,
        bookmarks: ((j['bookmarks'] as List?) ?? []).cast<String>().toSet(),
        lastRead: j['lastRead'] as String?,
        favAsma: ((j['favAsma'] as List?) ?? []).cast<int>().toSet(),
        favHadith: ((j['favHadith'] as List?) ?? []).cast<String>().toSet(),
        salahDone: ((j['salahDone'] as List?) ?? []).cast<String>().toSet(),
        tracker: (j['tracker'] as Map?)?.cast<String, dynamic>() ?? {},
        dhikrToday: ((j['dhikrToday'] as Map?) ?? {})
            .map((k, v) => MapEntry(k as String, (v as num).toInt())),
        dhikrDate: (j['dhikrDate'] as String?) ?? '',
        customDhikr: ((j['customDhikr'] as List?) ?? []).cast<String>(),
        quizHistory: ((j['quizHistory'] as List?) ?? [])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList(),
        adjustments: ((j['adjustments'] as Map?) ?? {})
            .map((k, v) => MapEntry(k as String, (v as num).toInt())),
        notifEnabled: j['notifEnabled'] == true,
        notifPrayers: ((j['notifPrayers'] as Map?) ??
                const {
                  'fajr': true, 'dhuhr': true, 'asr': true,
                  'maghrib': true, 'isha': true,
                })
            .map((k, v) => MapEntry(k as String, v == true)),
        notifMinutes: (j['notifMinutes'] as num?)?.toInt() ?? 0,
        hajjChecklistDone:
            ((j['hajjChecklistDone'] as List?) ?? []).cast<String>().toSet(),
        vocabKnown:
            ((j['vocabKnown'] as List?) ?? []).cast<String>().toSet(),
        azkarMorningEnabled: j['azkarMorningEnabled'] == true,
        azkarMorningTime: (j['azkarMorningTime'] as String?) ?? '06:00',
        azkarEveningEnabled: j['azkarEveningEnabled'] == true,
        azkarEveningTime: (j['azkarEveningTime'] as String?) ?? '17:00',
        fridayReminder: j['fridayReminder'] == true,
        storiesRead:
            ((j['storiesRead'] as List?) ?? []).cast<String>().toSet(),
        pinHash: j['pinHash'] as String?,
        pinSalt: j['pinSalt'] as String?,
        downloadedSurahs:
            ((j['downloadedSurahs'] as List?) ?? []).cast<int>().toSet(),
        showTafsir: j['showTafsir'] == true,
        showWordByWord: j['showWordByWord'] == true,
        plannerTasks: ((j['plannerTasks'] as List?) ?? [])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList(),
        journalEntries: ((j['journalEntries'] as List?) ?? [])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList(),
        sadaqahRecords: ((j['sadaqahRecords'] as List?) ?? [])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList(),
        qurbaniDone:
            ((j['qurbaniDone'] as List?) ?? []).cast<String>().toSet(),
      );
}

class AppStateNotifier extends StateNotifier<AppState> {
  AppStateNotifier() : super(const AppState());

  static const _key = 'noor_state_v1';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        state = AppState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        // Corrupt state: start fresh rather than crash.
      }
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.toJson()));
  }

  void update(AppState next) {
    state = next;
    _save();
  }

  String exportJson() {
    // Never export the PIN hash/salt.
    final j = state.toJson()
      ..remove('pinHash')
      ..remove('pinSalt');
    return const JsonEncoder.withIndent('  ').convert(j);
  }

  Future<void> resetAll() async {
    state = AppState(onboarded: true, lang: state.lang);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await _save();
  }
}

final appStateProvider =
    StateNotifierProvider<AppStateNotifier, AppState>((ref) {
  final n = AppStateNotifier();
  n.load();
  return n;
});
