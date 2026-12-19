import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bg = Color(0xFF171411);
const panel = Color(0xFF28221C);
const gold = Color(0xFFD6B77A);
const muted = Color(0xFFAAA096);

void main() => runApp(const ArthApp());

class Entry {
  Entry(this.title, this.category, this.amount, this.income, this.date);
  final String title, category;
  final double amount;
  final bool income;
  final DateTime date;
  Map<String, dynamic> toJson() => {'title': title, 'category': category, 'amount': amount, 'income': income, 'date': date.toIso8601String()};
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(j['title'], j['category'], (j['amount'] as num).toDouble(), j['income'], DateTime.parse(j['date']));
}

class ArthApp extends StatelessWidget {
  const ArthApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Arth', debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: gold, surface: panel),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Entry> entries = [];
  int tab = 0;
  bool ready = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('arth_entries_v1');
    if (raw != null) {
      try {
        entries = (jsonDecode(raw) as List).map((e) => Entry.fromJson(Map<String, dynamic>.from(e))).toList();
      } catch (_) { entries = []; }
    }
    if (mounted) setState(() => ready = true);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('arth_entries_v1', jsonEncode(entries.map((e) => e.toJson()).toList()));
  }

  double get income => entries.where((e) => e.income).fold(0, (s, e) => s + e.amount);
  double get expenses => entries.where((e) => !e.income).fold(0, (s, e) => s + e.amount);
  String money(double n) => '₹${n.toStringAsFixed(2)}';

  Future<void> _addEntry() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    bool isIncome = false;
    String category = 'Food';
    final result = await showModalBottomSheet<Entry>(
      context: context, isScrollControlled: true, backgroundColor: panel,
      builder: (sheetContext) => StatefulBuilder(builder: (context, refresh) => Padding(
        padding: EdgeInsets.fromLTRB(20, 22, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Add transaction', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('Expense')), ButtonSegment(value: true, label: Text('Income'))],
            selected: {isIncome},
            onSelectionChanged: (v) => refresh(() { isIncome = v.first; category = isIncome ? 'Salary' : 'Food'; }),
          ),
          const SizedBox(height: 12),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Description')),
          const SizedBox(height: 12),
          TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount (₹)')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: category, decoration: const InputDecoration(labelText: 'Category'),
            items: (isIncome ? ['Salary', 'Interest', 'Gift', 'Other'] : ['Food', 'Home', 'Transport', 'Shopping', 'Bills', 'Health', 'Other'])
              .map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => refresh(() { if (v != null) category = v; }),
          ),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: () {
              final value = double.tryParse(amount.text.trim());
              if (title.text.trim().isEmpty || value == null || value <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a description and valid amount.')));
                return;
              }
              Navigator.pop(sheetContext, Entry(title.text.trim(), category, value, isIncome, DateTime.now()));
            },
            child: const Text('Save transaction'),
          )),
        ]),
      )),
    );
    title.dispose(); amount.dispose();
    if (result != null) {
      setState(() => entries.insert(0, result));
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: !ready ? const Center(child: CircularProgressIndicator(color: gold)) :
        IndexedStack(index: tab, children: [_dashboard(), _activity(), _wealth()])),
      floatingActionButton: tab != 2 && ready ? FloatingActionButton.extended(
        onPressed: _addEntry, backgroundColor: gold, foregroundColor: bg,
        icon: const Icon(Icons.add), label: const Text('Add entry'),
      ) : null,
      bottomNavigationBar: NavigationBar(
        backgroundColor: panel, indicatorColor: gold.withValues(alpha: .18), selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.swap_horiz_rounded), label: 'Activity'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Wealth'),
        ],
      ),
    );
  }

  Widget _dashboard() => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('arth.', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1.5)),
    const Text('YOUR MONEY, IN PERSPECTIVE', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 1.5)),
    const SizedBox(height: 26),
    Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF443625), panel]),
      borderRadius: BorderRadius.circular(24), border: Border.all(color: gold.withValues(alpha: .3)),
    ), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('RECORDED CASH FLOW', style: TextStyle(color: muted, fontSize: 11, letterSpacing: 1.2)),
      const SizedBox(height: 9),
      Text(money(income - expenses), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
      const Text('Income minus expenses recorded in Arth', style: TextStyle(color: muted, fontSize: 11)),
      const SizedBox(height: 22),
      Row(children: [
        Expanded(child: _metric('INCOME', income, const Color(0xFF9CC8A5))),
        Expanded(child: _metric('EXPENSES', expenses, const Color(0xFFE2A18F))),
      ]),
    ])),
    const SizedBox(height: 26),
    const Text('Recent activity', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    if (entries.isEmpty) Container(
      padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18)),
      child: const Column(children: [
        Icon(Icons.receipt_long_outlined, color: gold, size: 34), SizedBox(height: 12),
        Text('Your money story starts here', style: TextStyle(fontWeight: FontWeight.w600)),
        SizedBox(height: 6),
        Text('Add your first income or expense to see your cash flow.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
      ]),
    ) else ...entries.take(5).map(_entryTile),
    const SizedBox(height: 24),
    const Text('Coming next', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10),
    _coming(Icons.pie_chart_outline, 'Budgets & spending insights'),
    _coming(Icons.trending_up, 'Assets, investments & net worth'),
  ]);

  Widget _metric(String label, double value, Color color) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: muted, fontSize: 10, letterSpacing: 1)),
    const SizedBox(height: 5), Text(money(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 17)),
  ]);

  Widget _entryTile(Entry e) => Container(
    margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15)),
    child: Row(children: [
      Icon(e.income ? Icons.south_west : Icons.north_east, color: gold),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text('${e.category} · ${e.date.day}/${e.date.month}/${e.date.year}', style: const TextStyle(color: muted, fontSize: 11)),
      ])),
      Text('${e.income ? '+' : '−'}${money(e.amount)}', style: TextStyle(color: e.income ? const Color(0xFF9CC8A5) : const Color(0xFFE2A18F), fontWeight: FontWeight.bold)),
    ]),
  );

  Widget _activity() => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Activity', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
    const Text('Every recorded rupee, in one place.', style: TextStyle(color: muted)),
    const SizedBox(height: 20),
    if (entries.isEmpty) const Padding(padding: EdgeInsets.only(top: 90), child: Center(child: Text('No transactions yet', style: TextStyle(color: muted))))
    else ...entries.map(_entryTile),
  ]);

  Widget _wealth() => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Your wealth', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
    const Text('Build a complete picture of what you own and owe.', style: TextStyle(color: muted)),
    const SizedBox(height: 20),
    _coming(Icons.account_balance, 'Bank accounts & cash'),
    _coming(Icons.show_chart, 'SIP, mutual funds, stocks, FD, PPF & EPF'),
    _coming(Icons.home_outlined, 'Property & gold'),
    _coming(Icons.payments_outlined, 'Loans, EMI & liabilities'),
    const SizedBox(height: 12),
    const Text('Wealth tracking is planned for a later phase. Transaction records currently remain on this device.', style: TextStyle(color: muted, fontSize: 12)),
  ]);

  Widget _coming(IconData icon, String title) => Container(
    margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15)),
    child: Row(children: [Icon(icon, color: gold), const SizedBox(width: 12), Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))), const Icon(Icons.lock_outline, color: muted, size: 16)]),
  );
}
