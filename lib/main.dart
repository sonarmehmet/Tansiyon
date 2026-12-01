import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'chart.dart';
import 'models.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await Store.load();
  runApp(TansiyonApp(store: store));
}

({Color bg, Color fg}) statusColors(Status s) => switch (s) {
      Status.normal => (bg: const Color(0xFFD8F3E3), fg: const Color(0xFF14532D)),
      Status.borderline => (bg: const Color(0xFFFFEFC2), fg: const Color(0xFF8A5A00)),
      Status.high => (bg: const Color(0xFFFAD4D0), fg: const Color(0xFF9B1C1C)),
    };

class TansiyonApp extends StatelessWidget {
  const TansiyonApp({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tansiyon Takip',
      debugShowCheckedModeBanner: false,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kNavy, primary: kNavy),
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: kNavy,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: HomeShell(store: store),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});
  final Store store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;

  static const titles = ['Ölçüm Kayıtları', 'Özet ve Grafik', 'Hasta ve Ayarlar'];

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final pages = <Widget>[
          TrackPage(store: store),
          SummaryPage(store: store),
          SettingsPage(store: store),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.favorite, color: Color(0xFFFF6B5E), size: 22),
                const SizedBox(width: 8),
                Text(titles[tab], style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          body: IndexedStack(index: tab, children: pages),
          floatingActionButton: tab == 0
              ? FloatingActionButton.extended(
                  backgroundColor: kCrimson,
                  foregroundColor: Colors.white,
                  onPressed: () => _quickAdd(context, store),
                  icon: const Icon(Icons.add),
                  label: const Text('Ölçüm ekle'),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.edit_calendar_outlined), selectedIcon: Icon(Icons.edit_calendar), label: 'Takip'),
              NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Özet'),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Hasta'),
            ],
          ),
        );
      },
    );
  }

  void _quickAdd(BuildContext context, Store store) {
    // Next empty slot, starting from today when inside the window.
    final start = store.todayIndex ?? 0;
    for (var i = start * 2; i < 28; i++) {
      final day = i ~/ 2, slot = i % 2;
      final r = store.reading(day, slot);
      if (r == null || r.isEmpty) {
        showEntrySheet(context, store, day, slot);
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Boş ölçüm alanı kalmadı. Bir kayda dokunarak düzenleyebilirsiniz.')),
    );
  }
}

// ---------------------------------------------------------------------------
// Takip
// ---------------------------------------------------------------------------

class TrackPage extends StatefulWidget {
  const TrackPage({super.key, required this.store});
  final Store store;

  @override
  State<TrackPage> createState() => _TrackPageState();
}

class _TrackPageState extends State<TrackPage> {
  late int week = (widget.store.todayIndex ?? 0) ~/ 7;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final done = store.stats().count;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('1. Hafta')),
            ButtonSegment(value: 1, label: Text('2. Hafta')),
          ],
          selected: {week},
          onSelectionChanged: (s) => setState(() => week = s.first),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: done / 28, minHeight: 8),
              ),
            ),
            const SizedBox(width: 10),
            Text('$done / 28 ölçüm', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 12),
        for (var d = 0; d < 7; d++) ...[
          _DayCard(store: store, day: week * 7 + d),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.store, required this.day});
  final Store store;
  final int day;

  @override
  Widget build(BuildContext context) {
    final isToday = store.todayIndex == day;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isToday ? kCrimson : const Color(0xFFE1E7F0),
          width: isToday ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('${day % 7 + 1}. Gün',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kNavy)),
                const SizedBox(width: 8),
                Text(fmtDay(store.dateOf(day)),
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const Spacer(),
                if (isToday)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: kCrimson, borderRadius: BorderRadius.circular(10)),
                    child: const Text('BUGÜN', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            _SlotTile(store: store, day: day, slot: 0),
            const Divider(height: 1),
            _SlotTile(store: store, day: day, slot: 1),
          ],
        ),
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({required this.store, required this.day, required this.slot});
  final Store store;
  final int day, slot;

  @override
  Widget build(BuildContext context) {
    final r = store.reading(day, slot) ?? Reading();
    final filled = !r.isEmpty;
    final st = filled ? store.thresholds.classify(r.sys, r.dia) : null;
    final label = slot == 0 ? 'Sabah' : 'Akşam';
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => showEntrySheet(context, store, day, slot),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: slot == 0 ? const Color(0xFFFFF4DB) : const Color(0xFFE6ECF7),
                shape: BoxShape.circle,
              ),
              child: Icon(slot == 0 ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
                  size: 20, color: slot == 0 ? const Color(0xFFB7791F) : kNavy),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    filled && r.minutes != null ? '$label · ${fmtTime(r.minutes!)}' : label,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  if (filled)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('${r.sys}/${r.dia}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                        const SizedBox(width: 4),
                        const Text('mmHg', style: TextStyle(fontSize: 10)),
                        if (r.pulse != null) ...[
                          const SizedBox(width: 12),
                          const Icon(Icons.favorite, size: 12, color: kCrimson),
                          const SizedBox(width: 3),
                          Text('${r.pulse}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        ],
                      ],
                    )
                  else
                    Text('Ölçüm eklemek için dokunun',
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  if (filled && r.note.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(r.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ),
                ],
              ),
            ),
            if (st != null) StatusChip(status: st) else const Icon(Icons.add_circle_outline, color: kNavy),
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});
  final Status status;

  @override
  Widget build(BuildContext context) {
    final c = statusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(20)),
      child: Text(status.label, style: TextStyle(color: c.fg, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

// ---------------------------------------------------------------------------
// Ölçüm giriş ekranı
// ---------------------------------------------------------------------------

Future<void> showEntrySheet(BuildContext context, Store store, int day, int slot) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => EntrySheet(store: store, day: day, slot: slot),
  );
}

class EntrySheet extends StatefulWidget {
  const EntrySheet({super.key, required this.store, required this.day, required this.slot});
  final Store store;
  final int day, slot;

  @override
  State<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<EntrySheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController sys, dia, pulse, note;
  late int minutes;
  late final bool existing;

  @override
  void initState() {
    super.initState();
    final r = widget.store.reading(widget.day, widget.slot);
    existing = r != null && !r.isEmpty;
    sys = TextEditingController(text: r?.sys?.toString() ?? '');
    dia = TextEditingController(text: r?.dia?.toString() ?? '');
    pulse = TextEditingController(text: r?.pulse?.toString() ?? '');
    note = TextEditingController(text: r?.note ?? '');
    if (r?.minutes != null) {
      minutes = r!.minutes!;
    } else if (widget.store.todayIndex == widget.day) {
      final n = DateTime.now();
      minutes = n.hour * 60 + n.minute;
    } else {
      minutes = widget.slot == 0 ? 8 * 60 : 20 * 60;
    }
    sys.addListener(_refresh);
    dia.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    sys.dispose();
    dia.dispose();
    pulse.dispose();
    note.dispose();
    super.dispose();
  }

  String? _range(String? v, int min, int max, {bool required = true}) {
    if (v == null || v.trim().isEmpty) return required ? 'Gerekli' : null;
    final n = int.tryParse(v.trim());
    if (n == null) return 'Sayı girin';
    if (n < min || n > max) return '$min–$max arası';
    return null;
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null) setState(() => minutes = t.hour * 60 + t.minute);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    widget.store.setReading(
      widget.day,
      widget.slot,
      Reading(
        sys: int.parse(sys.text.trim()),
        dia: int.parse(dia.text.trim()),
        pulse: pulse.text.trim().isEmpty ? null : int.parse(pulse.text.trim()),
        minutes: minutes,
        note: note.text.trim(),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.slot == 0 ? 'Sabah' : 'Akşam';
    final live = widget.store.thresholds.classify(int.tryParse(sys.text.trim()), int.tryParse(dia.text.trim()));
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.day % 7 + 1}. Gün · $label ölçümü',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kNavy),
                    ),
                  ),
                  if (live != null) StatusChip(status: live),
                ],
              ),
              Text(fmtDay(widget.store.dateOf(widget.day)),
                  style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _numField(sys, 'Büyük (Sistolik)', (v) => _range(v, 60, 260), autofocus: !existing)),
                  const SizedBox(width: 10),
                  Expanded(child: _numField(dia, 'Küçük (Diyastolik)', (v) => _range(v, 30, 160))),
                  const SizedBox(width: 10),
                  Expanded(child: _numField(pulse, 'Nabız', (v) => _range(v, 30, 220, required: false))),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.schedule),
                label: Text('Saat: ${fmtTime(minutes)}'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: note,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Not (isteğe bağlı)',
                  hintText: 'Baş ağrısı, ilaç alındı, stres…',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (existing)
                    TextButton.icon(
                      onPressed: () {
                        widget.store.setReading(widget.day, widget.slot, null);
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.delete_outline, color: kCrimson),
                      label: const Text('Sil', style: TextStyle(color: kCrimson)),
                    ),
                  const Spacer(),
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: _save, child: const Text('Kaydet')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numField(TextEditingController c, String label, String? Function(String?) validator, {bool autofocus = false}) {
    return TextFormField(
      controller: c,
      autofocus: autofocus,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
      validator: validator,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 11),
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Özet
// ---------------------------------------------------------------------------

class SummaryPage extends StatelessWidget {
  const SummaryPage({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final all = store.stats();
    final dist = store.distribution();
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: _Kpi(
                label: 'ORTALAMA',
                value: all.count == 0 ? '-' : '${all.sys ?? '-'}/${all.dia ?? '-'}',
                sub: 'mmHg',
                chip: store.statusOfStats(all),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _Kpi(label: 'NABIZ', value: '${all.pulse ?? '-'}', sub: 'atım / dk')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _Kpi(label: 'TAMAMLANAN', value: '${all.count}/28', sub: '%${(all.count / 28 * 100).round()} tamamlandı')),
            const SizedBox(width: 10),
            Expanded(
              child: _Kpi(label: 'YÜKSEK ÖLÇÜM', value: '${dist[Status.high]}', sub: 'eşik üstü', valueColor: kCrimson),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _section('Sabah / Akşam'),
        _CompareCard(store: store, rows: [
          ('Sabah', store.stats(slot: 0)),
          ('Akşam', store.stats(slot: 1)),
        ]),
        const SizedBox(height: 16),
        _section('Hafta karşılaştırması'),
        _CompareCard(store: store, rows: [
          ('1. Hafta', store.stats(week: 0)),
          ('2. Hafta', store.stats(week: 1)),
        ]),
        const SizedBox(height: 16),
        _section('Durum dağılımı'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                for (final s in Status.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(width: 70, child: StatusChip(status: s)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: all.count == 0 ? 0 : dist[s]! / all.count,
                              minHeight: 10,
                              color: statusColors(s).fg,
                              backgroundColor: statusColors(s).bg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 28,
                          child: Text('${dist[s]}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (var w = 0; w < 2; w++) ...[
          const SizedBox(height: 16),
          _section('${w + 1}. Hafta grafiği'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 14, 14, 12),
              child: TrendChart(
                sys: store.series(w, 'sys'),
                dia: store.series(w, 'dia'),
                pulse: store.series(w, 'pulse'),
                highSys: store.thresholds.highSys,
                highDia: store.thresholds.highDia,
              ),
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text('Kesikli çizgiler "Yüksek" eşiğini gösterir. X ekseni: gün numarası (her gün sabah + akşam).',
            style: TextStyle(fontSize: 11, color: muted)),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: kCrimson, padding: const EdgeInsets.symmetric(vertical: 14)),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: store.buildReport()));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Rapor kopyalandı. WhatsApp veya e-postaya yapıştırabilirsiniz.')),
              );
            }
          },
          icon: const Icon(Icons.copy_all),
          label: const Text('Raporu kopyala (doktora göndermek için)'),
        ),
        const SizedBox(height: 8),
        Text('Bu uygulama bilgilendirme amaçlıdır; tedavi kararları için doktorunuza danışın. 180/110 ve üzeri değer ya da göğüs ağrısı, nefes darlığı varsa beklemeden 112\'yi arayın.',
            style: TextStyle(fontSize: 11, color: muted)),
      ],
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(t.toUpperCase(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: kNavy)),
      );
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, required this.sub, this.chip, this.valueColor});
  final String label, value, sub;
  final Status? chip;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
                if (chip != null) StatusChip(status: chip!),
              ],
            ),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: valueColor ?? kNavy)),
            Text(sub, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _CompareCard extends StatelessWidget {
  const _CompareCard({required this.store, required this.rows});
  final Store store;
  final List<(String, Stats)> rows;

  @override
  Widget build(BuildContext context) {
    final a = rows[0].$2, b = rows[1].$2;
    String diff(int? x, int? y) {
      if (x == null || y == null) return '-';
      final d = y - x;
      return d > 0 ? '+$d' : '$d';
    }

    const head = TextStyle(fontSize: 10, fontWeight: FontWeight.w700);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Table(
          columnWidths: const {0: FlexColumnWidth(1.4)},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            const TableRow(children: [
              Text('', style: head),
              Text('BÜYÜK', style: head, textAlign: TextAlign.center),
              Text('KÜÇÜK', style: head, textAlign: TextAlign.center),
              Text('NABIZ', style: head, textAlign: TextAlign.center),
              Text('DURUM', style: head, textAlign: TextAlign.center),
            ]),
            for (final r in rows)
              TableRow(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('${r.$1}\n${r.$2.count} ölçüm', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
                _cell(r.$2.sys),
                _cell(r.$2.dia),
                _cell(r.$2.pulse),
                Center(child: store.statusOfStats(r.$2) == null ? const Text('-') : StatusChip(status: store.statusOfStats(r.$2)!)),
              ]),
            TableRow(children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Fark (${rows[1].$1} − ${rows[0].$1})',
                    style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ),
              _cell2(diff(a.sys, b.sys)),
              _cell2(diff(a.dia, b.dia)),
              _cell2(diff(a.pulse, b.pulse)),
              const SizedBox.shrink(),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _cell(int? v) => Center(child: Text(v == null ? '-' : '$v', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)));

  Widget _cell2(String s) => Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(s, style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
        ),
      );
}

// ---------------------------------------------------------------------------
// Hasta ve ayarlar
// ---------------------------------------------------------------------------

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.store});
  final Store store;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController name, age, other;

  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: store.profile.name);
    age = TextEditingController(text: store.profile.age);
    other = TextEditingController(text: store.profile.otherCondition);
  }

  @override
  void dispose() {
    name.dispose();
    age.dispose();
    other.dispose();
    super.dispose();
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 0, 8),
        child: Text(t.toUpperCase(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: kNavy)),
      );

  @override
  Widget build(BuildContext context) {
    final p = store.profile;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        _title('Hasta bilgileri'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Adı / Soyadı', border: OutlineInputBorder()),
                  onChanged: (v) => store.update(() => p.name = v.trim()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: age,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                  decoration: const InputDecoration(labelText: 'Yaş', border: OutlineInputBorder()),
                  onChanged: (v) => store.update(() => p.age = v.trim()),
                ),
                const SizedBox(height: 14),
                const Text('Cinsiyet', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final g in ['Erkek', 'Kadın'])
                      ChoiceChip(
                        label: Text(g),
                        selected: p.gender == g,
                        onSelected: (s) => store.update(() => p.gender = s ? g : ''),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Sigara', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final s in ['Kullanmıyor', 'Kullanıyor', 'Bıraktı'])
                      ChoiceChip(
                        label: Text(s),
                        selected: p.smoking == s,
                        onSelected: (sel) => store.update(() => p.smoking = sel ? s : ''),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        _title('Takip dönemi'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.event, color: kNavy),
            title: const Text('Başlangıç tarihi'),
            subtitle: Text('${fmtDate(p.startDate)} – ${fmtDate(store.dateOf(13))}'),
            trailing: const Icon(Icons.edit_calendar_outlined),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: p.startDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (d != null) store.update(() => p.startDate = DateTime(d.year, d.month, d.day));
            },
          ),
        ),
        _title('Eşlik eden hastalıklar'),
        Card(
          child: Column(
            children: [
              for (final c in kConditions)
                SwitchListTile(
                  dense: true,
                  title: Text(c),
                  value: p.conditions[c] ?? false,
                  onChanged: (v) => store.update(() => p.conditions[c] = v),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: TextField(
                  controller: other,
                  decoration: const InputDecoration(labelText: 'Diğer', border: OutlineInputBorder()),
                  onChanged: (v) => store.update(() => p.otherCondition = v.trim()),
                ),
              ),
            ],
          ),
        ),
        _title('Kullanılan ilaçlar'),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < p.meds.length; i++)
                ListTile(
                  leading: const Icon(Icons.medication_outlined, color: kNavy),
                  title: Text(p.meds[i].name.isEmpty ? '(adsız)' : p.meds[i].name),
                  subtitle: Text([p.meds[i].dose, p.meds[i].time].where((e) => e.isNotEmpty).join(' · ')),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => store.update(() => p.meds.removeAt(i)),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline, color: kCrimson),
                title: const Text('İlaç ekle', style: TextStyle(color: kCrimson, fontWeight: FontWeight.w600)),
                onTap: _addMed,
              ),
            ],
          ),
        ),
        _title('Durum ölçütleri (mmHg)'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _thresholdRow('Sınırda', statusColors(Status.borderline), store.thresholds.borderSys, store.thresholds.borderDia,
                    (s) => store.thresholds.borderSys = s, (d) => store.thresholds.borderDia = d),
                const SizedBox(height: 12),
                _thresholdRow('Yüksek', statusColors(Status.high), store.thresholds.highSys, store.thresholds.highDia,
                    (s) => store.thresholds.highSys = s, (d) => store.thresholds.highDia = d),
                const SizedBox(height: 8),
                Text('Büyük ≥ değer VEYA küçük ≥ değer olduğunda ilgili duruma girer. Doktorunuz farklı hedef verdiyse buradan değiştirin.',
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
        _title('Veri'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.restart_alt, color: kCrimson),
            title: const Text('Tüm ölçümleri sil', style: TextStyle(color: kCrimson, fontWeight: FontWeight.w600)),
            subtitle: const Text('Hasta bilgileri ve ayarlar korunur.'),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Emin misiniz?'),
                  content: const Text('28 ölçümün tamamı silinecek. Bu işlem geri alınamaz.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: kCrimson),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Sil'),
                    ),
                  ],
                ),
              );
              if (ok == true) store.clearReadings();
            },
          ),
        ),
      ],
    );
  }

  Widget _thresholdRow(String label, ({Color bg, Color fg}) c, int sys, int dia, void Function(int) setSys, void Function(int) setDia) {
    return Row(
      children: [
        Container(
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(10)),
          child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: c.fg, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Expanded(child: _numBox('Büyük ≥', sys, 80, 250, setSys)),
        const SizedBox(width: 10),
        Expanded(child: _numBox('Küçük ≥', dia, 40, 160, setDia)),
      ],
    );
  }

  Widget _numBox(String label, int value, int min, int max, void Function(int) set) {
    return TextFormField(
      initialValue: '$value',
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
      textAlign: TextAlign.center,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
      onChanged: (v) {
        final n = int.tryParse(v);
        if (n != null && n >= min && n <= max) store.update(() => set(n));
      },
    );
  }

  Future<void> _addMed() async {
    final n = TextEditingController(), d = TextEditingController(), t = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İlaç ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: n, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'İlaç adı')),
            TextField(controller: d, decoration: const InputDecoration(labelText: 'Doz (örn. 5 mg)')),
            TextField(controller: t, decoration: const InputDecoration(labelText: 'Zaman (örn. Sabah)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ekle')),
        ],
      ),
    );
    if (ok == true && n.text.trim().isNotEmpty) {
      store.update(() => store.profile.meds.add(Med(name: n.text.trim(), dose: d.text.trim(), time: t.text.trim())));
    }
    n.dispose();
    d.dispose();
    t.dispose();
  }
}
