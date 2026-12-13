import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MasarifApp());

// ---------- الألوان ----------
const kBg = Color(0xFF0B1514);
const kCard = Color(0xFF141F1E);
const kBorder = Color(0xFF22322F);
const kAccent = Color(0xFF3DDBA8);

// ---------- النماذج ----------
class Cat {
  final String id, name;
  final IconData icon;
  final Color color;
  const Cat(this.id, this.name, this.icon, this.color);
}

const cats = <Cat>[
  Cat('coffee', 'قهوة', Icons.coffee_outlined, Color(0xFFE0A66B)),
  Cat('food', 'أكل', Icons.restaurant, Color(0xFFF2A33A)),
  Cat('transport', 'مواصلات', Icons.directions_bus_outlined, Color(0xFF6C9BE8)),
  Cat('shop', 'تسوق', Icons.shopping_bag_outlined, Color(0xFFE58AB0)),
  Cat('bills', 'فواتير', Icons.receipt_long_outlined, Color(0xFF9A86F0)),
  Cat('health', 'صحة', Icons.local_hospital_outlined, Color(0xFFE86C6C)),
  Cat('games', 'ألعاب', Icons.sports_esports_outlined, Color(0xFFE6C84A)),
  Cat('phone', 'اتصالات', Icons.smartphone_outlined, Color(0xFF4CC3D9)),
  Cat('other', 'أخرى', Icons.more_horiz, Color(0xFF9AA5A3)),
];

Cat catOf(String id) => cats.firstWhere((c) => c.id == id, orElse: () => cats.last);

class Expense {
  final String id, cat, note;
  final double amount;
  final DateTime date;
  Expense(this.id, this.cat, this.amount, this.note, this.date);

  Map<String, dynamic> toJson() => {
        'id': id,
        'cat': cat,
        'amount': amount,
        'note': note,
        'date': date.toIso8601String(),
      };
  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        j['id'],
        j['cat'],
        (j['amount'] as num).toDouble(),
        j['note'] ?? '',
        DateTime.parse(j['date']),
      );
}

class Debt {
  final String id, person, note;
  final double amount;
  final DateTime date;
  final bool owedToMe; // true: لي عنده، false: عليّ له
  bool paid;
  Debt(this.id, this.person, this.amount, this.note, this.date, this.owedToMe,
      {this.paid = false});

  Map<String, dynamic> toJson() => {
        'id': id,
        'person': person,
        'amount': amount,
        'note': note,
        'date': date.toIso8601String(),
        'owedToMe': owedToMe,
        'paid': paid,
      };
  factory Debt.fromJson(Map<String, dynamic> j) => Debt(
        j['id'],
        j['person'],
        (j['amount'] as num).toDouble(),
        j['note'] ?? '',
        DateTime.parse(j['date']),
        j['owedToMe'] as bool,
        paid: j['paid'] as bool? ?? false,
      );
}

const months = [
  'جانفي', 'فيفري', 'مارس', 'أفريل', 'ماي', 'جوان',
  'جويلية', 'أوت', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];

String fmt(double v) {
  final s = v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
  final parts = s.split('.');
  final intPart = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ' ');
  return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
}

// ---------- التطبيق ----------
class MasarifApp extends StatelessWidget {
  const MasarifApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مصروفي',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(primary: kAccent, surface: kCard),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Expense> expenses = [];
  List<Debt> debts = [];
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  int tab = 0; // 0 مصاريف، 1 ديون
  String? selectedCat;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final e = p.getString('expenses');
    final d = p.getString('debts');
    setState(() {
      if (e != null) {
        expenses = (jsonDecode(e) as List)
            .map((x) => Expense.fromJson(x as Map<String, dynamic>))
            .toList();
      }
      if (d != null) {
        debts = (jsonDecode(d) as List)
            .map((x) => Debt.fromJson(x as Map<String, dynamic>))
            .toList();
      }
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'expenses', jsonEncode(expenses.map((e) => e.toJson()).toList()));
    await p.setString('debts', jsonEncode(debts.map((d) => d.toJson()).toList()));
  }

  List<Expense> get monthExpenses => expenses
      .where((e) => e.date.year == month.year && e.date.month == month.month)
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  void _shiftMonth(int d) =>
      setState(() => month = DateTime(month.year, month.month + d));

  double? _parse(String s) {
    final t = s
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9')
        .replaceAll(',', '.')
        .replaceAll(' ', '');
    final v = double.tryParse(t);
    return (v == null || v <= 0) ? null : v;
  }

  Future<void> _addExpense(Cat c) async {
    final amountCtl = TextEditingController();
    final noteCtl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Icon(c.icon, color: c.color),
            const SizedBox(width: 10),
            Text(c.name,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 16),
          TextField(
            controller: amountCtl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: 'المبلغ', suffixText: 'دج', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: noteCtl,
            decoration: const InputDecoration(
                labelText: 'ملاحظة (اختياري)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: kAccent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ', style: TextStyle(fontSize: 16)),
            ),
          ),
        ]),
      ),
    );
    if (ok != true) return;
    final v = _parse(amountCtl.text);
    if (v == null) return;
    setState(() {
      expenses.add(Expense(DateTime.now().microsecondsSinceEpoch.toString(),
          c.id, v, noteCtl.text.trim(), DateTime.now()));
      month = DateTime(DateTime.now().year, DateTime.now().month);
    });
    _save();
  }

  Future<void> _addDebt() async {
    final personCtl = TextEditingController();
    final amountCtl = TextEditingController();
    final noteCtl = TextEditingController();
    bool owedToMe = true;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('له عندي')),
                ButtonSegment(value: false, label: Text('لي عنده')),
              ],
              selected: {!owedToMe},
              onSelectionChanged: (s) => setS(() => owedToMe = !s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: personCtl,
              decoration: const InputDecoration(
                  labelText: 'الاسم', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'المبلغ', suffixText: 'دج', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtl,
              decoration: const InputDecoration(
                  labelText: 'ملاحظة (اختياري)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: kAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ', style: TextStyle(fontSize: 16)),
              ),
            ),
          ]),
        ),
      ),
    );
    if (ok != true) return;
    final v = _parse(amountCtl.text);
    if (v == null || personCtl.text.trim().isEmpty) return;
    setState(() {
      debts.add(Debt(DateTime.now().microsecondsSinceEpoch.toString(),
          personCtl.text.trim(), v, noteCtl.text.trim(), DateTime.now(), owedToMe));
    });
    _save();
  }

  // ---------- الواجهة ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                const Text('مصروفي',
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('دفتر المصاريف والديون بالدينار الجزائري',
                    style: TextStyle(color: Colors.white54, fontSize: 15)),
                const SizedBox(height: 20),
                _tabs(),
                const SizedBox(height: 20),
                if (tab == 0) ..._expensesView() else ..._debtsView(),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _tabs() {
    Widget item(String t, int i) => Expanded(
          child: GestureDetector(
            onTap: () => setState(() => tab = i),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: tab == i ? kBg : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Text(t,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: tab == i ? Colors.white : Colors.white54)),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: kBorder),
      ),
      child: Row(children: [item('المصاريف', 0), item('الديون', 1)]),
    );
  }

  List<Widget> _expensesView() {
    final list = monthExpenses;
    final total = list.fold<double>(0, (s, e) => s + e.amount);
    final now = DateTime.now();
    final today = list
        .where((e) =>
            e.date.year == now.year &&
            e.date.month == now.month &&
            e.date.day == now.day)
        .fold<double>(0, (s, e) => s + e.amount);
    final isCurrent = month.year == now.year && month.month == now.month;
    final days =
        isCurrent ? now.day : DateUtils.getDaysInMonth(month.year, month.month);
    final avg = total / days;
    final maxE = list.isEmpty
        ? 0.0
        : list.map((e) => e.amount).reduce((a, b) => a > b ? a : b);

    return [
      Row(children: [
        _circleBtn(Icons.chevron_right, () => _shiftMonth(-1)),
        const SizedBox(width: 12),
        _circleBtn(Icons.chevron_left, () => _shiftMonth(1)),
        const Spacer(),
        Text('أنفقتُ في ${months[month.month - 1]} ${month.year}',
            style: const TextStyle(fontSize: 18, color: Colors.white70)),
      ]),
      const SizedBox(height: 24),
      Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(fmt(total),
                style: const TextStyle(
                    fontSize: 64, fontWeight: FontWeight.w800, height: 1)),
            const SizedBox(width: 8),
            const Text('دج', style: TextStyle(fontSize: 22, color: Colors.white54)),
          ]),
      const SizedBox(height: 8),
      Text('اليوم: ${fmt(today)} دج',
          style: const TextStyle(fontSize: 17, color: Colors.white54)),
      const SizedBox(height: 18),
      const Divider(color: kBorder),
      const SizedBox(height: 12),
      Row(children: [
        _stat('المتوسط اليومي', '${fmt(avg)} دج'),
        _stat('أعلى مصروف', '${fmt(maxE)} دج'),
        _stat('العمليات', '${list.length}'),
      ]),
      const SizedBox(height: 28),
      const Text('ماذا صرفت؟',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 14),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.25,
        children: cats.map(_catTile).toList(),
      ),
      const SizedBox(height: 28),
      if (list.isNotEmpty)
        const Text('آخر العمليات',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ...list.map(_expenseRow),
    ];
  }

  Widget _circleBtn(IconData i, VoidCallback f) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
              shape: BoxShape.circle, border: Border.all(color: kBorder)),
          child: Icon(i),
        ),
      );

  Widget _stat(String label, String value) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: Colors.white54, fontSize: 14)),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ]),
        ),
      );

  Widget _catTile(Cat c) {
    final sel = selectedCat == c.id;
    return GestureDetector(
      onTap: () {
        setState(() => selectedCat = c.id);
        _addExpense(c);
      },
      child: Container(
        decoration: BoxDecoration(
          color: sel ? const Color(0xFF173029) : kCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: sel ? kAccent : kBorder, width: sel ? 2 : 1),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
                color: c.color.withOpacity(0.18),
                borderRadius: BorderRadius.circular(16)),
            child: Icon(c.icon, color: c.color),
          ),
          const SizedBox(height: 8),
          Text(c.name, style: const TextStyle(fontSize: 16)),
        ]),
      ),
    );
  }

  Widget _expenseRow(Expense e) {
    final c = catOf(e.cat);
    return Dismissible(
      key: ValueKey(e.id),
      direction: DismissDirection.horizontal,
      background: Container(color: Colors.red.withOpacity(0.4)),
      onDismissed: (_) {
        setState(() => expenses.removeWhere((x) => x.id == e.id));
        _save();
      },
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: c.color.withOpacity(0.18),
              borderRadius: BorderRadius.circular(14)),
          child: Icon(c.icon, color: c.color, size: 22),
        ),
        title: Text(e.note.isEmpty ? c.name : '${c.name} • ${e.note}'),
        subtitle: Text('${e.date.day} ${months[e.date.month - 1]}',
            style: const TextStyle(color: Colors.white38)),
        trailing: Text('${fmt(e.amount)} دج',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
    );
  }

  List<Widget> _debtsView() {
    final open = debts.where((d) => !d.paid);
    final forMe =
        open.where((d) => d.owedToMe).fold<double>(0, (s, d) => s + d.amount);
    final onMe =
        open.where((d) => !d.owedToMe).fold<double>(0, (s, d) => s + d.amount);
    return [
      Row(children: [
        Expanded(child: _debtSummary('لي عند الناس', forMe, kAccent)),
        const SizedBox(width: 12),
        Expanded(child: _debtSummary('عليّ للناس', onMe, const Color(0xFFE86C6C))),
      ]),
      const SizedBox(height: 18),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: kAccent,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 14)),
          onPressed: _addDebt,
          icon: const Icon(Icons.add),
          label: const Text('إضافة دين', style: TextStyle(fontSize: 16)),
        ),
      ),
      const SizedBox(height: 12),
      if (debts.isEmpty)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(
              child: Text('لا توجد ديون مسجلة',
                  style: TextStyle(color: Colors.white38))),
        ),
      ...debts.reversed.map(_debtRow),
    ];
  }

  Widget _debtSummary(String label, double v, Color color) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: kBorder)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 8),
          Text('${fmt(v)} دج',
              style:
                  TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        ]),
      );

  Widget _debtRow(Debt d) {
    final color = d.owedToMe ? kAccent : const Color(0xFFE86C6C);
    return Dismissible(
      key: ValueKey(d.id),
      direction: DismissDirection.horizontal,
      background: Container(color: Colors.red.withOpacity(0.4)),
      onDismissed: (_) {
        setState(() => debts.removeWhere((x) => x.id == d.id));
        _save();
      },
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Checkbox(
          value: d.paid,
          activeColor: color,
          onChanged: (v) {
            setState(() => d.paid = v ?? false);
            _save();
          },
        ),
        title: Text(
          d.note.isEmpty ? d.person : '${d.person} • ${d.note}',
          style: TextStyle(
            decoration: d.paid ? TextDecoration.lineThrough : null,
            color: d.paid ? Colors.white38 : Colors.white,
          ),
        ),
        subtitle: Text(
          '${d.owedToMe ? 'لي عنده' : 'عليّ له'} • ${d.date.day} ${months[d.date.month - 1]}',
          style: const TextStyle(color: Colors.white38),
        ),
        trailing: Text(
          '${fmt(d.amount)} دج',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: d.paid ? Colors.white38 : color,
          ),
        ),
      ),
    );
  }
}
