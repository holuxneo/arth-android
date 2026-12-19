import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ink = Color(0xFFF7F3EA);
const card = Color(0xFFFFFFFF);
const gold = Color(0xFFC58A24);
const orange = Color(0xFFD97735);
const mint = Color(0xFF269B78);
const muted = Color(0xFF81796D);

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
    theme: ThemeData(
      brightness: Brightness.light, scaffoldBackgroundColor: ink,
      colorScheme: const ColorScheme.light(primary: gold, surface: card),
      fontFamily: 'Roboto',
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: const Color(0xFFF3EEE4),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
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
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('arth_entries_v1');
    if (raw != null) { try { entries = (jsonDecode(raw) as List).map((e) => Entry.fromJson(Map<String,dynamic>.from(e))).toList(); } catch (_) {} }
    if (mounted) setState(() => ready = true);
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('arth_entries_v1', jsonEncode(entries.map((e) => e.toJson()).toList()));
  }
  double get income => entries.where((e) => e.income).fold(0, (s,e)=>s+e.amount);
  double get expenses => entries.where((e) => !e.income).fold(0, (s,e)=>s+e.amount);
  String money(double n) => '₹${n.toStringAsFixed(0)}';
  Future<void> _addEntry() async {
    final title = TextEditingController(), amount = TextEditingController();
    bool inc = false; String category = 'Food';
    final result = await showModalBottomSheet<Entry>(context: context, isScrollControlled: true, backgroundColor: const Color(0xFFFFFFFF),
      builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) => Padding(
        padding: EdgeInsets.fromLTRB(20,24,20,MediaQuery.of(ctx).viewInsets.bottom+24),
        child: Column(mainAxisSize: MainAxisSize.min,crossAxisAlignment: CrossAxisAlignment.start,children:[
          const Text('New transaction',style:TextStyle(fontSize:23,fontWeight:FontWeight.bold)),
          const SizedBox(height:18),
          SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('Expense')),ButtonSegment(value:true,label:Text('Income'))],selected:{inc},onSelectionChanged:(v)=>refresh(() { inc = v.first; category = inc ? 'Salary' : 'Food'; })),
          const SizedBox(height:13),
          TextField(controller:title,decoration:const InputDecoration(labelText:'Description')),
          const SizedBox(height:10),
          TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Amount (₹)')),
          const SizedBox(height:10),
          DropdownButtonFormField<String>(initialValue:category,decoration:const InputDecoration(labelText:'Category'),items:(inc?['Salary','Interest','Gift','Other']:['Food','Home','Transport','Shopping','Bills','Health','Other']).map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>refresh(()=>category=v??category)),
          const SizedBox(height:18),
          SizedBox(width:double.infinity,child:FilledButton(onPressed:(){
            final a=double.tryParse(amount.text.trim());
            if(title.text.trim().isEmpty||a==null||a<=0){ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content:Text('Enter a description and valid amount.')));return;}
            Navigator.pop(ctx,Entry(title.text.trim(),category,a,inc,DateTime.now()));
          },child:const Text('Save transaction'))),
        ]),
      )));
    title.dispose(); amount.dispose();
    if(result!=null){setState(()=>entries.insert(0,result));await _save();}
  }
  @override
  Widget build(BuildContext context)=>Scaffold(
    body: SafeArea(child:!ready?const Center(child:CircularProgressIndicator(color:gold)):Stack(children:[
      const Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(center:Alignment(-.9,-.85),radius:1.25,colors:[Color(0xFFFFF9EE),Color(0xFFF3E4CF),ink],stops:[0,.34,1])))),
      IndexedStack(index:tab,children:[_dashboard(),_categories(),_recurring()]),
    ])),
    floatingActionButton:ready&&tab!=2?FloatingActionButton(onPressed:_addEntry,backgroundColor:const Color(0xFFF2E8D5),foregroundColor:ink,child:const Icon(Icons.add)):null,
    bottomNavigationBar:NavigationBar(backgroundColor:const Color(0xFFFDFBF7),indicatorColor:gold.withValues(alpha:.16),selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const[
      NavigationDestination(icon:Icon(Icons.grid_view_rounded),label:'Overview'),
      NavigationDestination(icon:Icon(Icons.donut_large_rounded),label:'Categories'),
      NavigationDestination(icon:Icon(Icons.repeat_rounded),label:'Recurring'),
    ]),
  );

  Widget _dashboard()=>ListView(padding:const EdgeInsets.fromLTRB(20,18,20,90),children:[
    Row(children:[const CircleAvatar(radius:19,backgroundColor:Color(0xFFEAD9BD),child:Icon(Icons.person_outline,color:Color(0xFF79551E))),const SizedBox(width:10),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Welcome back',style:TextStyle(fontWeight:FontWeight.w600)),Text('Your personal finance',style:TextStyle(color:muted,fontSize:11))])),IconButton(onPressed:(){},icon:const Icon(Icons.notifications_none_rounded))]),
    const SizedBox(height:22),
    const Center(child:Text('TOTAL BALANCE',style:TextStyle(color:Color(0xFF81796D),fontSize:10,letterSpacing:1.5))),
    const SizedBox(height:7),
    Center(child:Text(money(income-expenses),style:const TextStyle(fontSize:35,fontWeight:FontWeight.w700,letterSpacing:-1))),
    const SizedBox(height:5),
    const Center(child:Text('Recorded cash flow · INR',style:TextStyle(color:muted,fontSize:11))),
    const SizedBox(height:20),
    Row(children:[
      Expanded(child:_miniBalance('INCOME',money(income),mint,Icons.south_west)),
      const SizedBox(width:10),
      Expanded(child:_miniBalance('EXPENSES',money(expenses),orange,Icons.north_east)),
    ]),
    const SizedBox(height:17),
    _panel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Expanded(child:Text('This month’s cash flow',style:TextStyle(fontWeight:FontWeight.w600))),_tag('LIVE DATA')]),
      const SizedBox(height:22),
      SizedBox(height:100,child:CustomPaint(painter:CashBars(income:income,expenses:expenses),child:const SizedBox.expand())),
      const SizedBox(height:8),
      Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[_legend('Income',mint),_legend('Expenses',orange),const Text('INR',style:TextStyle(color:muted,fontSize:10))]),
    ])),
    const SizedBox(height:16),
    _panel(child:Row(children:[const Icon(Icons.calendar_month_outlined,color:gold),const SizedBox(width:10),const Expanded(child:Text('Upcoming transactions',style:TextStyle(fontWeight:FontWeight.w600))),_tag('0 PLANNED'),const Icon(Icons.chevron_right,color:muted)])),
    const SizedBox(height:22),
    Row(children:[const Expanded(child:Text('Latest transactions',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold))),TextButton(onPressed:()=>setState(()=>tab=1),child:const Text('See all'))]),
    if(entries.isEmpty)_panel(child:const Center(child:Padding(padding:EdgeInsets.all(16),child:Text('Your money story starts here. Add your first transaction.',textAlign:TextAlign.center,style:TextStyle(color:muted)))))
    else ...entries.take(5).map(_entryTile),
  ]);

  Widget _miniBalance(String label,String value,Color color,IconData icon)=>_panel(padding:const EdgeInsets.all(14),child:Row(children:[Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:color.withValues(alpha:.13),borderRadius:BorderRadius.circular(11)),child:Icon(icon,color:color,size:17)),const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:muted,fontSize:9,letterSpacing:1)),const SizedBox(height:4),Text(value,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold))]))]));
  Widget _panel({required Widget child,EdgeInsets padding=const EdgeInsets.all(16)})=>Container(padding:padding,decoration:BoxDecoration(color:const Color(0xFFFFFFFF),borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFFE9E1D4)),boxShadow:[BoxShadow(color:const Color(0xFF8B7658).withValues(alpha:.10),blurRadius:18,offset:const Offset(0,8))]),child:child);
  Widget _tag(String text)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:const Color(0xFFF5E7CB),borderRadius:BorderRadius.circular(20)),child:Text(text,style:const TextStyle(color:ink,fontSize:8,fontWeight:FontWeight.bold,letterSpacing:.5)));
  Widget _legend(String t,Color c)=>Row(children:[Container(width:7,height:7,decoration:BoxDecoration(color:c,shape:BoxShape.circle)),const SizedBox(width:5),Text(t,style:const TextStyle(color:muted,fontSize:10))]);
  Future<void> _manageEntry(Entry entry) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFFFFFFFF),
      builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.edit_outlined, color: gold), title: const Text('Edit transaction'), onTap: () => Navigator.pop(ctx, 'edit')),
        ListTile(leading: const Icon(Icons.delete_outline, color: orange), title: const Text('Delete transaction'), onTap: () => Navigator.pop(ctx, 'delete')),
        ListTile(title: const Center(child: Text('Cancel')), onTap: () => Navigator.pop(ctx)),
      ])),
    );
    if (!mounted || action == null) return;
    if (action == 'delete') {
      setState(() => entries.remove(entry));
      await _save();
    } else if (action == 'edit') {
      await _editEntry(entry);
    }
  }

  Future<void> _editEntry(Entry entry) async {
    final title = TextEditingController(text: entry.title);
    final amount = TextEditingController(text: entry.amount.toString());
    final result = await showDialog<Entry>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFFFF),
        title: const Text('Edit transaction'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Description')),
          const SizedBox(height: 12),
          TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount (₹)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final value = double.tryParse(amount.text.trim());
            if (title.text.trim().isEmpty || value == null || value <= 0) {
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Enter a description and valid amount.')));
              return;
            }
            Navigator.pop(ctx, Entry(title.text.trim(), entry.category, value, entry.income, entry.date));
          }, child: const Text('Save')),
        ],
      ),
    );
    title.dispose();
    amount.dispose();
    if (result != null) {
      final index = entries.indexOf(entry);
      if (index >= 0) {
        setState(() => entries[index] = result);
        await _save();
      }
    }
  }

  Widget _entryTile(Entry e) => InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: () => _manageEntry(e),
    child: _panel(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12), child: Row(children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: const Color(0xFFF5F0E7), borderRadius: BorderRadius.circular(11)), child: Icon(e.income ? Icons.south_west : Icons.shopping_bag_outlined, color: gold, size: 17)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
        Text('${e.category} · ${e.date.day}/${e.date.month}/${e.date.year}', style: const TextStyle(color: muted, fontSize: 10)),
      ])),
      Text('${e.income ? '+' : '−'}${money(e.amount)}', style: TextStyle(color: e.income ? mint : const Color(0xFFD97735), fontWeight: FontWeight.bold, fontSize: 12)),
      const SizedBox(width: 4),
      const Icon(Icons.more_horiz, color: muted, size: 18),
    ])),
  );

  
  Widget _categories()=>ListView(padding:const EdgeInsets.fromLTRB(20,22,20,90),children:[
    const Text('Categories',style:TextStyle(fontSize:25,fontWeight:FontWeight.bold)),
    const Text('Understand where your money goes',style:TextStyle(color:muted,fontSize:12)),
    const SizedBox(height:22),
    _panel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Budget track',style:TextStyle(fontWeight:FontWeight.w600)),
      const SizedBox(height:18),
      Row(children:[SizedBox(width:132,height:132,child:CustomPaint(painter:DonutPainter(expenses:expenses))),const SizedBox(width:20),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_stat('Recorded',money(expenses),orange),const SizedBox(height:13),_stat('Transactions','${entries.where((e)=>!e.income).length}',mint),const SizedBox(height:13),_stat('Budget','Not set',gold)]))]),
    ])),
    const SizedBox(height:20),
    const Text('Spending by category',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
    const SizedBox(height:10),
    if(entries.where((e)=>!e.income).isEmpty)_panel(child:const Text('Your expense categories will appear here after you add transactions.',style:TextStyle(color:muted)))
    else ..._categoryTotals().entries.map((e)=>_panel(padding:const EdgeInsets.all(13),child:Row(children:[const Icon(Icons.circle,color:orange,size:9),const SizedBox(width:10),Expanded(child:Text(e.key,style:const TextStyle(fontSize:12))),Text(money(e.value),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12))]))),
  ]);
  Map<String,double> _categoryTotals(){final m=<String,double>{};for(final e in entries.where((e)=>!e.income)){m[e.category]=(m[e.category]??0)+e.amount;}return m;}
  Widget _stat(String label,String value,Color color)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:muted,fontSize:10)),Text(value,style:TextStyle(color:color,fontSize:14,fontWeight:FontWeight.bold))]);
  Widget _recurring()=>ListView(padding:const EdgeInsets.fromLTRB(20,22,20,90),children:[
    const Text('Recurring transactions',style:TextStyle(fontSize:24,fontWeight:FontWeight.bold)),
    const Text('Keep track of regular payments',style:TextStyle(color:muted,fontSize:12)),
    const SizedBox(height:22),
    _panel(child:Column(children:[const Icon(Icons.event_repeat_rounded,color:gold,size:36),const SizedBox(height:12),const Text('No recurring transactions yet',style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:6),const Text('Recurring EMI, SIP, rent and bills will be organised here.',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:11)),const SizedBox(height:15),OutlinedButton(onPressed:_addEntry,child:const Text('Add a transaction'))])),
    const SizedBox(height:20),
    const Text('Planned recurring categories',style:TextStyle(fontWeight:FontWeight.bold)),
    const SizedBox(height:10),
    _recurringRow(Icons.home_outlined,'Home loan EMI','Monthly'),
    _recurringRow(Icons.trending_up,'SIP investments','Monthly'),
    _recurringRow(Icons.receipt_long_outlined,'Utilities & bills','Monthly'),
  ]);
  Widget _recurringRow(IconData i,String t,String f)=>_panel(padding:const EdgeInsets.all(13),child:Row(children:[Icon(i,color:gold),const SizedBox(width:12),Expanded(child:Text(t,style:const TextStyle(fontSize:12))),Text(f,style:const TextStyle(color:muted,fontSize:10))]));
}

class CashBars extends CustomPainter {
  CashBars({required this.income,required this.expenses});
  final double income,expenses;
  @override void paint(Canvas c,Size s){
    final p=Paint()..strokeWidth=5..strokeCap=StrokeCap.round;
    final maxV=(income>expenses?income:expenses); 
    for(int i=0;i<16;i++){
      final x=8+i*(s.width-16)/15;
      final h1=maxV==0?12:12+(income/maxV)*42*((i%5+3)/7);
      final h2=maxV==0?8:8+(expenses/maxV)*35*((i%4+2)/6);
      p.color=mint.withValues(alpha:.85);c.drawLine(Offset(x,s.height-4),Offset(x,s.height-h1),p);
      p.color=orange.withValues(alpha:.9);c.drawLine(Offset(x+5,s.height-4),Offset(x+5,s.height-h2),p);
    }
  }
  @override bool shouldRepaint(covariant CashBars old)=>old.income!=income||old.expenses!=expenses;
}
class DonutPainter extends CustomPainter {
  DonutPainter({required this.expenses}); final double expenses;
  @override void paint(Canvas c,Size s){
    final rect=Rect.fromLTWH(5,5,s.width-10,s.height-10);
    final p=Paint()..style=PaintingStyle.stroke..strokeWidth=19..strokeCap=StrokeCap.butt;
    p.color=const Color(0xFFE9E1D4);c.drawArc(rect,0,6.283,false,p);
    p.color=mint;c.drawArc(rect,-1.57,expenses==0?2.4:3.7,false,p);
    p.color=orange;c.drawArc(rect,2.13,expenses==0?1.1:1.8,false,p);
  }
  @override bool shouldRepaint(covariant DonutPainter old)=>old.expenses!=expenses;
}
