import 'dart:math' as math;
import '../core/clock.dart' as clock;

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import '../core/ads/banner_ad_bar.dart';
import '../core/ads/fullscreen_ads.dart';
import '../core/ads/native_ad_card.dart';
import '../core/ads/rewarded_ad.dart';
import '../core/billing.dart';
import '../core/l10n.dart' show countedNoun;
import '../core/theme.dart';
import '../data/store.dart';
import 'paywall.dart';

/// The attendance core: one tap per student, classes, a month view,
/// rates, absence warnings and a shareable report. It reads and writes
/// the same register records the rest of the teacher kit uses, so the
/// plan, seats and marks stay one app, not four.
class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

const _statuses = ['present', 'absent', 'late', 'excused'];
const _statusColors = <String, Color>{
  'present': Color(0xFF2E7D5B),
  'absent': Color(0xFFC0392B),
  'late': Color(0xFFE67E22),
  'excused': Color(0xFF5B7DB1),
};

class _AttendancePageState extends State<AttendancePage> {
  DateTime _day = clock.now();
  String? _className;
  String _query = '';
  bool _showFirstHelp = false;

  @override
  void initState() {
    super.initState();
    _loadHelp();
  }

  Future<void> _loadHelp() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _showFirstHelp = !(prefs.getBool('att_help_seen') ?? false));
  }

  Future<void> _dismissHelp() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('att_help_seen', true);
    if (mounted) setState(() => _showFirstHelp = false);
  }

  String get _dayKey => isoDate(DateTime(_day.year, _day.month, _day.day));

  Future<void> _mark(
    AppController c,
    String student,
    String className,
    String status,
  ) async {
    final existing = c.records.where(
      (r) =>
          '${r['student']}' == student &&
          '${r['class']}' == className &&
          '${r['date']}' == _dayKey,
    );
    if (existing.isNotEmpty) {
      final row = Map<String, dynamic>.from(existing.first);
      row['status'] = status;
      await c.saveRecord(row);
      return;
    }
    if (c.atFreeLimit && !Billing.isPro.value) {
      if (mounted) await showPaywall(context);
      return;
    }
    await c.saveRecord({
      'id': 'att-${clock.now().microsecondsSinceEpoch}-$student',
      'student': student,
      'class': className,
      'date': _dayKey,
      'status': status,
      'minutesLate': status == 'late' ? 5 : 0,
      'notified': false,
      'createdAt': clock.now().toIso8601String(),
    });
    await c.ensureOnRoster(student);
  }

  Future<void> _addStudent(AppController c, {bool many = false}) async {
    final s = c.strings;
    final nameCtrl = TextEditingController();
    final classCtrl = TextEditingController(text: _className ?? '');
    // One question per page: name first, then class.
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(many ? s.t('attImportNames') : s.t('attStudentName')),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          maxLines: many ? 8 : 1,
          decoration: InputDecoration(
            hintText: many ? s.t('attImportHint') : s.t('attStudentName'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: Text(s.t('introNext')),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final className = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('attClassName')),
        content: TextField(
          controller: classCtrl,
          autofocus: true,
          decoration: InputDecoration(hintText: s.t('attClassName')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, classCtrl.text.trim()),
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    if (className == null || className.isEmpty) return;
    final names = many
        ? name.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty)
        : [name];
    for (final n in names) {
      await _mark(c, n, className, 'present');
    }
    if (mounted) setState(() => _className = className);
  }

  Future<void> _editStudent(
    AppController c,
    String student,
    String className,
  ) async {
    final s = c.strings;
    final nameCtrl = TextEditingController(text: student);
    final classCtrl = TextEditingController(text: className);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('attEditStudent')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(labelText: s.t('attStudentName')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: classCtrl,
              decoration: InputDecoration(labelText: s.t('attClassName')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final next = [
      for (final r in c.records)
        if ('${r['student']}' == student && '${r['class']}' == className)
          {
            ...r,
            'student': nameCtrl.text.trim(),
            'class': classCtrl.text.trim(),
          }
        else
          r,
    ];
    await c.replaceAll(next);
    await c.ensureOnRoster(nameCtrl.text.trim());
  }

  Future<void> _deleteStudent(
    AppController c,
    String student,
    String className,
  ) async {
    final s = c.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('attDeleteStudent')),
        content: Text('$student · $className'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await c.replaceAll([
      for (final r in c.records)
        if (!('${r['student']}' == student && '${r['class']}' == className)) r,
    ]);
    await c.removeFromRoster(student);
  }

  Future<void> _reward(AppController c) async {
    final earned = await RewardedAds.show();
    if (!mounted) return;
    if (earned) {
      await c.addRewardBonus(50);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(c.strings.t('attRewardDone'))));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(c.strings.t('attRewardFailed'))));
    }
  }

  Future<void> _shareReport(AppController c, String? className) async {
    final rows = c.records
        .where((r) => className == null || '${r['class']}' == className)
        .toList()
      ..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
    final buf = StringBuffer('date,class,student,status,minutesLate,notes\n');
    for (final r in rows) {
      buf.writeln(
        '${r['date']},${r['class']},${r['student']},${r['status']},${r['minutesLate'] ?? 0},${r['notes'] ?? ''}',
      );
    }
    await SharePlus.instance.share(
      ShareParams(text: buf.toString(), subject: c.strings.t('attTitle')),
    );
    FullscreenAds.maybeShowInterstitial();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);

    final classes = <String>{
      for (final r in c.records)
        if ('${r['class'] ?? ''}'.trim().isNotEmpty) '${r['class']}'.trim(),
    }.toList()
      ..sort();
    final selectedClass =
        (_className != null && classes.contains(_className))
            ? _className
            : (classes.isEmpty ? null : classes.first);

    // Students in the selected class, from the register and the roster.
    final students = <String>{
      for (final r in c.records)
        if (selectedClass == null || '${r['class']}' == selectedClass)
          '${r['student']}'.trim(),
    }.where((e) => e.isNotEmpty).toList()
      ..sort();
    final visible = students
        .where((e) => e.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    String? statusOf(String student) {
      for (final r in c.records) {
        if ('${r['student']}' == student &&
            (selectedClass == null || '${r['class']}' == selectedClass) &&
            '${r['date']}' == _dayKey) {
          return '${r['status']}';
        }
      }
      return null;
    }

    final dayRows = c.records
        .where(
          (r) =>
              '${r['date']}' == _dayKey &&
              (selectedClass == null || '${r['class']}' == selectedClass),
        )
        .toList();
    int count(String st) => dayRows.where((r) => r['status'] == st).length;
    final marked = dayRows.length;
    final presentLike = count('present') + count('late');
    final rate = marked == 0 ? 0.0 : presentLike / marked;

    // Warnings: 3+ absences, or a rate under 80% over 5+ days.
    final warnings = <String>[];
    for (final student in students) {
      final rows = c.records
          .where(
            (r) =>
                '${r['student']}' == student &&
                '${r['class']}' == selectedClass,
          )
          .toList();
      final absent = rows.where((r) => r['status'] == 'absent').length;
      final here = rows
          .where((r) => r['status'] == 'present' || r['status'] == 'late')
          .length;
      if (absent >= 3 || (rows.length >= 5 && here / rows.length < 0.8)) {
        warnings.add('$student · ${s.t('attAbsent')} $absent');
      }
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                Text(
                  s.t('attTitle'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                // Colourful hero: rate ring, day counts, programmatic art.
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      colors: [p.primary, p.accent],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 104,
                        height: 104,
                        child: CustomPaint(
                          painter: _RingPainter(rate),
                          child: Center(
                            child: Text(
                              '${(rate * 100).round()}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatDate(_day, c.arabic),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final st in _statuses)
                                  _CountChip(
                                    label:
                                        '${s.t('att${st[0].toUpperCase()}${st.substring(1)}')} ${count(st)}',
                                    color: _statusColors[st]!,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  countedNoun(
                    c.arabic,
                    'registerStart',
                    c.rosterNames
                        .where((n) => statusOf(n) == null)
                        .length,
                  ),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => setState(
                        () => _day = _day.subtract(const Duration(days: 1)),
                      ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _day,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setState(() => _day = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_month),
                        label: Text(formatDate(_day, c.arabic)),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => setState(
                        () => _day = _day.add(const Duration(days: 1)),
                      ),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (classes.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final cl in classes)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              label: Text(
                                cl,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              selected: cl == selectedClass,
                              onSelected: (_) =>
                                  setState(() => _className = cl),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: s.t('attSearch'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: selectedClass == null
                          ? null
                          : () async {
                              for (final st in students) {
                                await _mark(c, st, selectedClass, 'present');
                              }
                              FullscreenAds.maybeShowInterstitial();
                            },
                      icon: const Icon(Icons.done_all),
                      label: Text(s.t('attAllPresent')),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _addStudent(c),
                      icon: const Icon(Icons.person_add),
                      label: Text(s.t('attAddStudent')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _addStudent(c, many: true),
                      icon: const Icon(Icons.group_add),
                      label: Text(s.t('attImportNames')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _shareReport(c, selectedClass),
                      icon: const Icon(Icons.share),
                      label: Text(s.t('attExport')),
                    ),
                  ],
                ),
                if (_showFirstHelp) ...[
                  const SizedBox(height: 14),
                  Card(
                    color: p.accent.withValues(alpha: 0.12),
                    child: ListTile(
                      leading: const Icon(Icons.touch_app, size: 32),
                      title: Text(
                        s.t('attFirstTitle'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      subtitle: Text(s.t('attFirstBody')),
                      trailing: TextButton(
                        onPressed: _dismissHelp,
                        child: Text(s.t('done')),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (!Billing.isPro.value)
                  OutlinedButton.icon(
                    onPressed: () => _reward(c),
                    icon: const Icon(Icons.play_circle_fill),
                    label: Text(s.t('attReward')),
                  ),
                const SizedBox(height: 14),
                NativeAdCard(lang: c.arabic ? 'ar' : 'en'),
                if (visible.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(Icons.groups, size: 56),
                          const SizedBox(height: 12),
                          Text(
                            s.t('attNoStudents'),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.t('attNoStudentsBody'),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () => _addStudent(c),
                            child: Text(s.t('attAddStudent')),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final student in visible)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: _statusColors[
                                          statusOf(student)] ??
                                      p.primary,
                                  child: Text(
                                    student.characters.first,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    student,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  statusOf(student) == null
                                      ? s.t('attNotMarked')
                                      : s.t(
                                          'att${statusOf(student)![0].toUpperCase()}${statusOf(student)!.substring(1)}',
                                        ),
                                  style: TextStyle(
                                    color: _statusColors[statusOf(student)],
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final st in _statuses)
                                  ChoiceChip(
                                    label: Text(
                                      s.t(
                                        'att${st[0].toUpperCase()}${st.substring(1)}',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    selected: statusOf(student) == st,
                                    selectedColor: _statusColors[st]
                                        ?.withValues(alpha: 0.25),
                                    onSelected: selectedClass == null
                                        ? null
                                        : (_) => _mark(
                                              c,
                                              student,
                                              selectedClass,
                                              st,
                                            ),
                                  ),
                              ],
                            ),
                            Row(
                              children: [
                                TextButton(
                                  onPressed: selectedClass == null
                                      ? null
                                      : () => _editStudent(
                                            c,
                                            student,
                                            selectedClass,
                                          ),
                                  child: Text(s.t('edit')),
                                ),
                                TextButton(
                                  onPressed: selectedClass == null
                                      ? null
                                      : () => _deleteStudent(
                                            c,
                                            student,
                                            selectedClass,
                                          ),
                                  child: Text(s.t('delete')),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                const SizedBox(height: 8),
                Text(
                  s.t('attWarnings'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (warnings.isEmpty)
                  Text(s.t('attNoWarnings'))
                else
                  for (final w in warnings)
                    Card(
                      color: const Color(0xFFFDECEA),
                      child: ListTile(
                        leading: const Icon(
                          Icons.warning_amber,
                          color: Color(0xFFC0392B),
                        ),
                        title: Text(w),
                      ),
                    ),
                const SizedBox(height: 16),
                Text(
                  s.t('attMonth'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                _MonthGrid(
                  day: _day,
                  records: c.records
                      .where(
                        (r) =>
                            selectedClass == null ||
                            '${r['class']}' == selectedClass,
                      )
                      .toList(),
                  onPick: (d) => setState(() => _day = d),
                ),
              ],
            ),
          ),
          const BannerAdBar(),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.rate);
  final double rate;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 8;
    final bg = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    final fg = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bg);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * rate.clamp(0, 1),
      false,
      fg,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.rate != rate;
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.day,
    required this.records,
    required this.onPick,
  });
  final DateTime day;
  final List<Map<String, dynamic>> records;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(day.year, day.month, 1);
    final days = DateTime(day.year, day.month + 1, 0).day;
    final offset = first.weekday % 7;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
      ),
      itemCount: offset + days,
      itemBuilder: (context, i) {
        if (i < offset) return const SizedBox.shrink();
        final d = DateTime(day.year, day.month, i - offset + 1);
        final key = isoDate(d);
        final rows = records.where((r) => '${r['date']}' == key).toList();
        final absent = rows.where((r) => r['status'] == 'absent').length;
        final selected = d.day == day.day;
        return InkWell(
          onTap: () => onPick(d),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : absent > 0
                      ? const Color(0xFFFDECEA)
                      : rows.isNotEmpty
                          ? const Color(0xFFE4F2EA)
                          : Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${d.day}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : null,
                  ),
                ),
                if (rows.isNotEmpty)
                  Text(
                    '${rows.length - absent}/${rows.length}',
                    style: TextStyle(
                      fontSize: 10,
                      color: selected ? Colors.white : null,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
