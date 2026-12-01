enum Status { normal, borderline, high }

extension StatusX on Status {
  String get label => switch (this) {
        Status.normal => 'Normal',
        Status.borderline => 'Sınırda',
        Status.high => 'Yüksek',
      };
}

class Thresholds {
  Thresholds({
    this.borderSys = 130,
    this.borderDia = 85,
    this.highSys = 140,
    this.highDia = 90,
  });

  int borderSys, borderDia, highSys, highDia;

  /// Returns null when there is nothing to classify.
  Status? classify(int? sys, int? dia) {
    if (sys == null && dia == null) return null;
    final s = sys ?? 0;
    final d = dia ?? 0;
    if (s >= highSys || d >= highDia) return Status.high;
    if (s >= borderSys || d >= borderDia) return Status.borderline;
    return Status.normal;
  }

  Map<String, dynamic> toJson() => {
        'borderSys': borderSys,
        'borderDia': borderDia,
        'highSys': highSys,
        'highDia': highDia,
      };

  factory Thresholds.fromJson(Map<String, dynamic> j) => Thresholds(
        borderSys: (j['borderSys'] as int?) ?? 130,
        borderDia: (j['borderDia'] as int?) ?? 85,
        highSys: (j['highSys'] as int?) ?? 140,
        highDia: (j['highDia'] as int?) ?? 90,
      );
}

class Reading {
  Reading({this.sys, this.dia, this.pulse, this.minutes, this.note = ''});

  int? sys, dia, pulse;
  int? minutes; // minutes since midnight
  String note;

  bool get isEmpty => sys == null && dia == null;

  Map<String, dynamic> toJson() => {
        'sys': sys,
        'dia': dia,
        'pulse': pulse,
        'minutes': minutes,
        'note': note,
      };

  factory Reading.fromJson(Map<String, dynamic> j) => Reading(
        sys: j['sys'] as int?,
        dia: j['dia'] as int?,
        pulse: j['pulse'] as int?,
        minutes: j['minutes'] as int?,
        note: (j['note'] as String?) ?? '',
      );
}

class Med {
  Med({this.name = '', this.dose = '', this.time = ''});
  String name, dose, time;

  Map<String, dynamic> toJson() => {'name': name, 'dose': dose, 'time': time};

  factory Med.fromJson(Map<String, dynamic> j) => Med(
        name: (j['name'] as String?) ?? '',
        dose: (j['dose'] as String?) ?? '',
        time: (j['time'] as String?) ?? '',
      );
}

const kConditions = <String>[
  'Dislipidemi',
  'Diyabet',
  'Obezite',
  'Böbrek Hastalığı',
  'Kalp Yetersizliği',
  'İskemik Kalp Hast.',
];

class Profile {
  Profile({
    this.name = '',
    this.age = '',
    this.gender = '',
    this.smoking = '',
    this.otherCondition = '',
    Map<String, bool>? conditions,
    List<Med>? meds,
    DateTime? startDate,
  })  : conditions = conditions ?? {for (final c in kConditions) c: false},
        meds = meds ?? [],
        startDate = startDate ?? _today();

  String name, age, gender, smoking, otherCondition;
  Map<String, bool> conditions;
  List<Med> meds;
  DateTime startDate;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'gender': gender,
        'smoking': smoking,
        'otherCondition': otherCondition,
        'conditions': conditions,
        'meds': meds.map((m) => m.toJson()).toList(),
        'startDate': startDate.toIso8601String(),
      };

  factory Profile.fromJson(Map<String, dynamic> j) {
    final cond = <String, bool>{for (final c in kConditions) c: false};
    final raw = j['conditions'];
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is bool) cond[k as String] = v;
      });
    }
    final start = DateTime.tryParse((j['startDate'] as String?) ?? '');
    return Profile(
      name: (j['name'] as String?) ?? '',
      age: (j['age'] as String?) ?? '',
      gender: (j['gender'] as String?) ?? '',
      smoking: (j['smoking'] as String?) ?? '',
      otherCondition: (j['otherCondition'] as String?) ?? '',
      conditions: cond,
      meds: ((j['meds'] as List?) ?? [])
          .map((e) => Med.fromJson(e as Map<String, dynamic>))
          .toList(),
      startDate:
          start == null ? null : DateTime(start.year, start.month, start.day),
    );
  }
}

class Stats {
  const Stats({required this.count, this.sys, this.dia, this.pulse});
  final int count;
  final int? sys, dia, pulse;
}
