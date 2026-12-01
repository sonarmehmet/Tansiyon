import 'package:flutter_test/flutter_test.dart';
import 'package:tansiyon_takip/models.dart';
import 'package:tansiyon_takip/store.dart';

void main() {
  group('Thresholds.classify', () {
    final t = Thresholds();
    test('boş değer null döner', () => expect(t.classify(null, null), isNull));
    test('normal', () => expect(t.classify(120, 80), Status.normal));
    test('sınırda (büyük)', () => expect(t.classify(130, 70), Status.borderline));
    test('sınırda (küçük)', () => expect(t.classify(110, 85), Status.borderline));
    test('yüksek (büyük)', () => expect(t.classify(140, 70), Status.high));
    test('yüksek (küçük)', () => expect(t.classify(120, 90), Status.high));
    test('ilk ölçüm 133/96 yüksek', () => expect(t.classify(133, 96), Status.high));
  });

  group('format', () {
    test('saat', () => expect(fmtTime(8 * 60 + 5), '08:05'));
    test('tarih', () => expect(fmtDate(DateTime(2026, 11, 30)), '30.11.2026'));
    test('gün adı', () => expect(fmtDay(DateTime(2026, 11, 30)), '30.11.2026 Pzt'));
  });

  group('Reading', () {
    test('json gidiş-dönüş', () {
      final r = Reading(sys: 133, dia: 96, pulse: 106, minutes: 720, note: 'x');
      final b = Reading.fromJson(r.toJson());
      expect([b.sys, b.dia, b.pulse, b.minutes, b.note], [133, 96, 106, 720, 'x']);
    });
    test('boş kayıt', () => expect(Reading().isEmpty, isTrue));
  });
}
