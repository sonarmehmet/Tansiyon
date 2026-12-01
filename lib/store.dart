import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const _dayNames = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

String fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

String fmtDay(DateTime d) => '${fmtDate(d)} ${_dayNames[d.weekday - 1]}';

String fmtTime(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

class Store extends ChangeNotifier {
  Store._(this._prefs);

  final SharedPreferences _prefs;
  Profile profile = Profile();
  Thresholds thresholds = Thresholds();
  final Map<String, Reading> _readings = {};

  static Future<Store> load() async {
    final s = Store._(await SharedPreferences.getInstance());
    final raw = s._prefs.getString('data');
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        if (j['profile'] != null) {
          s.profile = Profile.fromJson(j['profile'] as Map<String, dynamic>);
        }
        if (j['thresholds'] != null) {
          s.thresholds =
              Thresholds.fromJson(j['thresholds'] as Map<String, dynamic>);
        }
        final r = (j['readings'] as Map<String, dynamic>?) ?? {};
        r.forEach((k, v) {
          s._readings[k] = Reading.fromJson(v as Map<String, dynamic>);
        });
      } catch (_) {
        // Corrupt data: start fresh rather than crash.
      }
    }
    return s;
  }

  Future<void> _save() async {
    final data = jsonEncode({
      'profile': profile.toJson(),
      'thresholds': thresholds.toJson(),
      'readings': _readings.map((k, v) => MapEntry(k, v.toJson())),
    });
    await _prefs.setString('data', data);
  }

  void update(void Function() change) {
    change();
    _save();
    notifyListeners();
  }

  String _key(int day, int slot) => '$day-$slot';

  Reading? reading(int day, int slot) => _readings[_key(day, slot)];

  void setReading(int day, int slot, Reading? r) {
    if (r == null || r.isEmpty) {
      _readings.remove(_key(day, slot));
    } else {
      _readings[_key(day, slot)] = r;
    }
    _save();
    notifyListeners();
  }

  void clearReadings() {
    _readings.clear();
    _save();
    notifyListeners();
  }

  DateTime dateOf(int day) {
    final s = profile.startDate;
    return DateTime(s.year, s.month, s.day + day);
  }

  /// 0..13 when today is inside the tracking window, otherwise null.
  int? get todayIndex {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final s = profile.startDate;
    final start = DateTime(s.year, s.month, s.day);
    final diff = today.difference(start).inDays;
    return (diff >= 0 && diff < 14) ? diff : null;
  }

  Stats stats({int? week, int? slot}) {
    final s = <int>[], d = <int>[], p = <int>[];
    var n = 0;
    for (var day = 0; day < 14; day++) {
      if (week != null && day ~/ 7 != week) continue;
      for (var sl = 0; sl < 2; sl++) {
        if (slot != null && sl != slot) continue;
        final r = reading(day, sl);
        if (r == null || r.isEmpty) continue;
        n++;
        if (r.sys != null) s.add(r.sys!);
        if (r.dia != null) d.add(r.dia!);
        if (r.pulse != null) p.add(r.pulse!);
      }
    }
    return Stats(count: n, sys: _avg(s), dia: _avg(d), pulse: _avg(p));
  }

  int? _avg(List<int> v) =>
      v.isEmpty ? null : (v.reduce((a, b) => a + b) / v.length).round();

  Status? statusOfStats(Stats s) => thresholds.classify(s.sys, s.dia);

  Map<Status, int> distribution() {
    final m = {for (final s in Status.values) s: 0};
    for (var day = 0; day < 14; day++) {
      for (var sl = 0; sl < 2; sl++) {
        final r = reading(day, sl);
        if (r == null) continue;
        final st = thresholds.classify(r.sys, r.dia);
        if (st != null) m[st] = m[st]! + 1;
      }
    }
    return m;
  }

  /// Series for charts: 14 slots per week (day0 sabah, day0 akşam, ...).
  List<int?> series(int week, String field) {
    final out = <int?>[];
    for (var i = 0; i < 14; i++) {
      final day = week * 7 + i ~/ 2;
      final r = reading(day, i % 2);
      out.add(switch (field) {
        'sys' => r?.sys,
        'dia' => r?.dia,
        _ => r?.pulse,
      });
    }
    return out;
  }

  String buildReport() {
    final b = StringBuffer();
    b.writeln('KAN BASINCI VE NABIZ TAKİP RAPORU');
    if (profile.name.isNotEmpty || profile.age.isNotEmpty) {
      b.writeln(
          'Hasta: ${profile.name}${profile.age.isNotEmpty ? ' (${profile.age} yaş)' : ''}');
    }
    b.writeln('Dönem: ${fmtDate(dateOf(0))} – ${fmtDate(dateOf(13))}');
    String line(String label, Stats s) {
      if (s.count == 0) return '$label: veri yok';
      final st = statusOfStats(s);
      return '$label: ${s.sys ?? '-'}/${s.dia ?? '-'} mmHg, nabız ${s.pulse ?? '-'} '
          '(${s.count} ölçüm${st != null ? ', ${st.label}' : ''})';
    }

    b.writeln(line('Genel ortalama', stats()));
    b.writeln(line('Sabah ortalaması', stats(slot: 0)));
    b.writeln(line('Akşam ortalaması', stats(slot: 1)));
    b.writeln(line('1. hafta', stats(week: 0)));
    b.writeln(line('2. hafta', stats(week: 1)));
    final dist = distribution();
    b.writeln(
        'Dağılım: Normal ${dist[Status.normal]}, Sınırda ${dist[Status.borderline]}, Yüksek ${dist[Status.high]}');
    if (profile.meds.isNotEmpty) {
      b.writeln('İlaçlar: ${profile.meds.map((m) => '${m.name} ${m.dose} ${m.time}'.trim()).join('; ')}');
    }
    b.writeln('');
    b.writeln('KAYITLAR');
    for (var day = 0; day < 14; day++) {
      for (var sl = 0; sl < 2; sl++) {
        final r = reading(day, sl);
        if (r == null || r.isEmpty) continue;
        final st = thresholds.classify(r.sys, r.dia);
        b.writeln('${fmtDay(dateOf(day))} ${sl == 0 ? 'Sabah' : 'Akşam'}'
            '${r.minutes != null ? ' ${fmtTime(r.minutes!)}' : ''}: '
            '${r.sys}/${r.dia}'
            '${r.pulse != null ? ' nabız ${r.pulse}' : ''}'
            '${st != null ? ' [${st.label}]' : ''}'
            '${r.note.isNotEmpty ? ' – ${r.note}' : ''}');
      }
    }
    return b.toString();
  }
}
