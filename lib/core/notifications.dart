import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'prayer_calc.dart';
import 'store.dart';

/// Prayer reminder notifications (Android/iOS via
/// flutter_local_notifications). On web this is a no-op: the Home
/// countdown is the in-app reminder there (labelled honestly in UI).
///
/// Times come from the existing offline prayer calculation. They are
/// device-local wall-clock times, so the device timezone should match
/// the selected prayer location.

class PlannedNotification {
  final int id;
  final String prayerKey; // fajr/dhuhr/asr/maghrib/isha
  final String nameBn;
  final String nameEn;
  final DateTime when; // device-local instant to fire
  final DateTime prayerTime;
  const PlannedNotification(this.id, this.prayerKey, this.nameBn,
      this.nameEn, this.when, this.prayerTime);
}

const _prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// Pure planner (unit-tested): reminders for the next [days] days,
/// honouring per-prayer toggles and minutes-before. Past times skipped.
List<PlannedNotification> planPrayerNotifications(
  AppState state, {
  required DateTime now,
  int days = 7,
}) {
  if (!state.notifEnabled) return const [];
  final planned = <PlannedNotification>[];
  for (var d = 0; d < days; d++) {
    final date = DateTime(now.year, now.month, now.day + d);
    final times = computePrayerTimes(
      date: date,
      lat: state.lat,
      lng: state.lng,
      tzOffsetHours: state.tzOffset,
      method: methodById(state.methodId),
      asrFactor: state.madhab == 'hanafi' ? 2 : 1,
      adjustments: state.adjustments,
    );
    final byKey = {
      'fajr': times.fajr,
      'dhuhr': times.dhuhr,
      'asr': times.asr,
      'maghrib': times.maghrib,
      'isha': times.isha,
    };
    final names = {
      for (final p in times.ordered) p.$2.toLowerCase(): (p.$1, p.$2),
    };
    for (var i = 0; i < _prayerKeys.length; i++) {
      final key = _prayerKeys[i];
      if (state.notifPrayers[key] != true) continue;
      final prayerTime = byKey[key]!;
      final when =
          prayerTime.subtract(Duration(minutes: state.notifMinutes));
      if (!when.isAfter(now)) continue;
      final name = names[key]!;
      planned.add(PlannedNotification(
          1000 + d * 10 + i, key, name.$1, name.$2, when, prayerTime));
    }
  }
  return planned;
}

/// One planned azkar/Friday reminder (pure planner, unit-tested).
class PlannedAzkar {
  final int id;
  final String kind; // morning | evening | friday
  final DateTime when;
  const PlannedAzkar(this.id, this.kind, this.when);
}

(int, int)? _parseHm(String hm) {
  final parts = hm.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return null;
  }
  return (h, m);
}

/// Morning/evening azkar reminders for the next [days] days at the
/// user-chosen device-local times, plus Friday reminders (09:00
/// device-local on the next 4 Fridays) when enabled. Past times are
/// skipped. Independent of the prayer-reminder master toggle.
List<PlannedAzkar> planAzkarNotifications(
  AppState state, {
  required DateTime now,
  int days = 7,
}) {
  final planned = <PlannedAzkar>[];
  for (var d = 0; d < days; d++) {
    final date = DateTime(now.year, now.month, now.day + d);
    if (state.azkarMorningEnabled) {
      final hm = _parseHm(state.azkarMorningTime);
      if (hm != null) {
        final when = DateTime(date.year, date.month, date.day, hm.$1, hm.$2);
        if (when.isAfter(now)) {
          planned.add(PlannedAzkar(2000 + d * 2, 'morning', when));
        }
      }
    }
    if (state.azkarEveningEnabled) {
      final hm = _parseHm(state.azkarEveningTime);
      if (hm != null) {
        final when = DateTime(date.year, date.month, date.day, hm.$1, hm.$2);
        if (when.isAfter(now)) {
          planned.add(PlannedAzkar(2001 + d * 2, 'evening', when));
        }
      }
    }
  }
  if (state.fridayReminder) {
    var added = 0;
    for (var d = 0; d < 35 && added < 4; d++) {
      final date = DateTime(now.year, now.month, now.day + d);
      if (date.weekday != DateTime.friday) continue;
      final when = DateTime(date.year, date.month, date.day, 9, 0);
      if (!when.isAfter(now)) continue;
      planned.add(PlannedAzkar(2100 + added, 'friday', when));
      added++;
    }
  }
  planned.sort((a, b) => a.when.compareTo(b.when));
  return planned;
}

enum NotifResult { scheduled, disabled, unsupportedWeb, failed }

class PrayerNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<bool> _init() async {
    if (kIsWeb) return false;
    if (_initialized) return true;
    try {
      tzdata.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Ask the OS for notification (and exact-alarm) permission.
  /// Returns true when notifications may be shown.
  static Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    if (!await _init()) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        // Exact alarms make prayer reminders punctual; if the user
        // declines we fall back to inexact scheduling below.
        await android.requestExactAlarmsPermission();
        return granted ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(
                alert: true, badge: true, sound: true) ??
            false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Cancel previous reminders and schedule the next 7 days.
  /// Returns (result, count scheduled).
  static Future<(NotifResult, int)> reschedule(AppState state) async {
    if (kIsWeb) return (NotifResult.unsupportedWeb, 0);
    if (!await _init()) return (NotifResult.failed, 0);
    try {
      await _plugin.cancelAll();
      final azkar = planAzkarNotifications(state, now: DateTime.now());
      if (!state.notifEnabled && azkar.isEmpty) {
        return (NotifResult.disabled, 0);
      }
      final planned = planPrayerNotifications(state, now: DateTime.now());
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'noor_prayer',
          'Prayer reminders · সালাতের স্মরণ',
          channelDescription:
              'Reminders for the five daily prayers / পাঁচ ওয়াক্ত সালাতের স্মরণ',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      var count = 0;
      for (final p in planned) {
        // Preserve the exact instant; location only affects display
        // formatting inside the plugin, which we do not rely on.
        final when = tz.TZDateTime.from(p.when, tz.UTC);
        final title = state.lang == 'en'
            ? '${p.nameEn} prayer'
            : state.lang == 'bn'
                ? '${p.nameBn} সালাতের সময়'
                : '${p.nameBn} · ${p.nameEn} prayer';
        final body = state.notifMinutes > 0
            ? (state.lang == 'en'
                ? '${p.nameEn} is in ${state.notifMinutes} minutes'
                : '${state.notifMinutes} মিনিট পর ${p.nameBn} সালাত')
            : (state.lang == 'en'
                ? 'It is time for ${p.nameEn}'
                : '${p.nameBn} সালাতের সময় হয়েছে');
        try {
          await _plugin.zonedSchedule(
            id: p.id,
            title: title,
            body: body,
            scheduledDate: when,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            payload: p.prayerKey,
          );
        } catch (_) {
          // Exact-alarm permission denied: inexact still reminds.
          await _plugin.zonedSchedule(
            id: p.id,
            title: title,
            body: body,
            scheduledDate: when,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: p.prayerKey,
          );
        }
        count++;
      }
      const azkarDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          'noor_azkar',
          'Azkar reminders · আযকারের স্মরণ',
          channelDescription:
              'Morning/evening azkar and Friday reminders / সকাল-সন্ধ্যার আযকার ও জুমার স্মরণ',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );
      for (final a in azkar) {
        final (title, body) = switch (a.kind) {
          'morning' => (
              state.lang == 'en'
                  ? 'Morning azkar'
                  : 'সকালের আযকার · Morning azkar',
              state.lang == 'en'
                  ? 'Time for your morning remembrances'
                  : 'সকালের আযকার পড়ার সময় হয়েছে'
            ),
          'evening' => (
              state.lang == 'en'
                  ? 'Evening azkar'
                  : 'সন্ধ্যার আযকার · Evening azkar',
              state.lang == 'en'
                  ? 'Time for your evening remembrances'
                  : 'সন্ধ্যার আযকার পড়ার সময় হয়েছে'
            ),
          _ => (
              state.lang == 'en' ? "Jumu'ah Mubarak" : 'জুমা মোবারক · Jumu\'ah',
              state.lang == 'en'
                  ? "Friday: read Surah Al-Kahf and send salawat"
                  : 'শুক্রবার: সূরা কাহাফ পড়ুন ও দরূদ পাঠ করুন'
            ),
        };
        try {
          await _plugin.zonedSchedule(
            id: a.id,
            title: title,
            body: body,
            scheduledDate: tz.TZDateTime.from(a.when, tz.UTC),
            notificationDetails: azkarDetails,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            payload: a.kind,
          );
        } catch (_) {
          await _plugin.zonedSchedule(
            id: a.id,
            title: title,
            body: body,
            scheduledDate: tz.TZDateTime.from(a.when, tz.UTC),
            notificationDetails: azkarDetails,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: a.kind,
          );
        }
        count++;
      }
      return (NotifResult.scheduled, count);
    } catch (_) {
      return (NotifResult.failed, 0);
    }
  }
}
