import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bg = Color(0xFFF4F1EA);
const ink = Color(0xFF252820);
const muted = Color(0xFF85877F);
const accent = Color(0xFFB9853D);
const green = Color(0xFF319879);
const coral = Color(0xFFD77D5C);

void main() => runApp(const ArthApp());

class Entry {
  Entry(this.title, this.category, this.amount, this.income, this.date);
  final String title, category;
  final double amount;
  final bool income;
  final DateTime date;
  Map<String, dynamic> toJson() => {'title':title,'category':category,'amount':amount,'income':income,'date':date.toIso8601String()};
  factory Entry.fromJson(Map<String,dynamic> j) => Entry(j['title'],j['category'],(j['amount'] as num).toDouble(),j['income'],DateTime.parse(j['date']));
}

class RecurringItem {
  RecurringItem({required this.id,required this.title,required this.category,required this.amount,required this.income,required this.frequency,required this.nextDue});
  final String id,title,category,frequency;
  final double amount;
  final bool income;
  DateTime nextDue;
  Map<String,dynamic> toJson()=>{'id':id,'title':title,'category':category,'amount':amount,'income':income,'frequency':frequency,'nextDue':nextDue.toIso8601String()};
  factory RecurringItem.fromJson(Map<String,dynamic> j)=>RecurringItem(id:j['id'],title:j['title'],category:j['category'],amount:(j['amount'] as num).toDouble(),income:j['income'],frequency:j['frequency'],nextDue:DateTime.parse(j['nextDue']));
}

class ArthApp extends StatelessWidget {
  const ArthApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    title:'Arth', debugShowCheckedModeBanner:false,
    theme:ThemeData(
      useMaterial3:true, brightness:Brightness.light, fontFamily:'Roboto',
      scaffoldBackgroundColor:bg,
      colorScheme:ColorScheme.fromSeed(seedColor:accent, brightness:Brightness.light, surface:bg),
      textTheme:ThemeData.light().textTheme.apply(bodyColor:ink,displayColor:ink,fontFamily:'Roboto'),
      inputDecorationTheme:InputDecorationTheme(
        filled:true,fillColor:const Color(0xFFF0EEE8),
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none),
        enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none),
        focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:const BorderSide(color:accent,width:1.2)),
      ),
    ),
    home:const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override State<HomePage> createState()=>_HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Entry> entries=[];
  Map<String,double> budgets={};
  List<RecurringItem> recurringItems=[];
  int tab=0;
  bool ready=false;
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    final p=await SharedPreferences.getInstance();
    final raw=p.getString('arth_entries_v1');
    if(raw!=null){try{entries=(jsonDecode(raw) as List).map((e)=>Entry.fromJson(Map<String,dynamic>.from(e))).toList();}catch(_){}}
    final recurringRaw=p.getString('arth_recurring_v1');
    if(recurringRaw!=null){try{recurringItems=(jsonDecode(recurringRaw) as List).map((e)=>RecurringItem.fromJson(Map<String,dynamic>.from(e))).toList();}catch(_){}}
    final budgetRaw=p.getString('arth_budgets_v1');
    if(budgetRaw!=null){try{budgets=(jsonDecode(budgetRaw) as Map<String,dynamic>).map((k,v)=>MapEntry(k,(v as num).toDouble()));}catch(_){}}
    if(mounted)setState(()=>ready=true);
  }
  Future<void> _save() async {
    final p=await SharedPreferences.getInstance();
    await p.setString('arth_entries_v1',jsonEncode(entries.map((e)=>e.toJson()).toList()));
  }
  Future<void> _saveRecurring() async {
    final p=await SharedPreferences.getInstance();
    await p.setString('arth_recurring_v1',jsonEncode(recurringItems.map((e)=>e.toJson()).toList()));
  }
  Future<void> _saveBudgets() async {
    final p=await SharedPreferences.getInstance();
    await p.setString('arth_budgets_v1',jsonEncode(budgets));
  }
  String _monthKey(DateTime d)=>'${d.year}-${d.month.toString().padLeft(2,'0')}';
  String _budgetKey(String category)=>'${_monthKey(DateTime.now())}:$category';
  Map<String,double> _currentBudgets()=>Map.fromEntries(budgets.entries.where((e)=>e.key.startsWith('${_monthKey(DateTime.now())}:')).map((e)=>MapEntry(e.key.split(':').last,e.value)));
  Map<String,double> _monthCategoryTotals(){
    final totals=<String,double>{};
    for(final e in entries.where((e)=>!e.income&&e.date.year==DateTime.now().year&&e.date.month==DateTime.now().month)){totals[e.category]=(totals[e.category]??0)+e.amount;}
    return totals;
  }
  double get monthExpenses=>_monthCategoryTotals().values.fold(0,(a,b)=>a+b);
  double get monthIncome=>entries.where((e)=>e.income&&e.date.year==DateTime.now().year&&e.date.month==DateTime.now().month).fold(0,(s,e)=>s+e.amount);
  Future<void> _manageBudget({String? initialCategory}) async {
    const options=['Food','Home','Transport','Shopping','Bills','Health','Other'];
    String selected=initialCategory??'Food';
    final amount=TextEditingController(text:budgets[_budgetKey(selected)]?.toStringAsFixed(0)??'');
    final value=await showDialog<double>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title:const Text('Monthly category budget'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(initialValue:selected,decoration:const InputDecoration(labelText:'Category'),items:options.map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v){if(v!=null)refresh(() { selected=v; amount.text=budgets[_budgetKey(selected)]?.toStringAsFixed(0)??''; });}),
        const SizedBox(height:12),
        TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Monthly limit (₹)',prefixIcon:Icon(Icons.currency_rupee_rounded))),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:(){final v=double.tryParse(amount.text.trim());if(v!=null&&v>0)Navigator.pop(ctx,v);},child:const Text('Save budget'))],
    )));
    amount.dispose();
    if(value!=null){setState(()=>budgets[_budgetKey(selected)]=value);await _saveBudgets();}
  }
  DateTime _nextOccurrence(DateTime date,String frequency){
    if(frequency=='Weekly')return date.add(const Duration(days:7));
    if(frequency=='Every 2 weeks')return date.add(const Duration(days:14));
    if(frequency=='Yearly')return DateTime(date.year+1,date.month,date.day);
    final year=date.month==12?date.year+1:date.year;
    final month=date.month==12?1:date.month+1;
    final lastDay=DateTime(year,month+1,0).day;
    return DateTime(year,month,date.day>lastDay?lastDay:date.day);
  }
  Future<void> _manageRecurring() async {
    final title=TextEditingController();
    final amount=TextEditingController();
    String category='Home',frequency='Monthly';
    DateTime due=DateTime.now();
    bool inc=false;
    final result=await showDialog<RecurringItem>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title:const Text('Add recurring item'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        SegmentedButton<bool>(showSelectedIcon:false,segments:const [ButtonSegment(value:false,label:Text('Expense')),ButtonSegment(value:true,label:Text('Income'))],selected:{inc},onSelectionChanged:(v)=>refresh(() {inc=v.first;category=inc?'Salary':'Home';})),
        const SizedBox(height:10),
        TextField(controller:title,decoration:const InputDecoration(labelText:'Name')),
        const SizedBox(height:10),
        TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Amount (₹)')),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(initialValue:category,decoration:const InputDecoration(labelText:'Category'),items:(inc?['Salary','Interest','Other']:['Home','Bills','Transport','Health','Shopping','Food','Other']).map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>refresh(()=>category=v??category)),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(initialValue:frequency,decoration:const InputDecoration(labelText:'Frequency'),items:['Weekly','Every 2 weeks','Monthly','Yearly'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>refresh(()=>frequency=v??frequency)),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Next due date'),subtitle:Text(due.day.toString()+'/'+due.month.toString()+'/'+due.year.toString()),trailing:const Icon(Icons.calendar_month_rounded),onTap:()async{final picked=await showDatePicker(context:ctx,initialDate:due,firstDate:DateTime(2020),lastDate:DateTime(2100));if(picked!=null)refresh(()=>due=picked);}),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:(){final value=double.tryParse(amount.text.trim());if(title.text.trim().isNotEmpty&&value!=null&&value>0){Navigator.pop(ctx,RecurringItem(id:DateTime.now().microsecondsSinceEpoch.toString(),title:title.text.trim(),category:category,amount:value,income:inc,frequency:frequency,nextDue:due));}},child:const Text('Save'))],
    )));
    title.dispose();amount.dispose();
    if(result!=null){setState(()=>recurringItems.add(result));await _saveRecurring();}
  }
  Future<void> _markRecurringPaid(RecurringItem item) async {
    setState((){
      entries.insert(0,Entry(item.title,item.category,item.amount,item.income,DateTime.now()));
      final today=DateTime.now();
      do {item.nextDue=_nextOccurrence(item.nextDue,item.frequency);} while(!item.nextDue.isAfter(DateTime(today.year,today.month,today.day)));
    });
    await _save();await _saveRecurring();
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(item.title+' recorded; next due date updated.')));
  }
  Future<void> _deleteRecurring(RecurringItem item) async {
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Delete recurring item?'),content:Text('Remove '+item.title+'?'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
    if(yes==true){setState(()=>recurringItems.remove(item));await _saveRecurring();}
  }
  double get income=>entries.where((e)=>e.income).fold(0,(s,e)=>s+e.amount);
  double get expenses=>entries.where((e)=>!e.income).fold(0,(s,e)=>s+e.amount);
  String money(double n)=>'₹${n.toStringAsFixed(0)}';

  Future<void> _transactionPopup({Entry? existing}) async {
    final title=TextEditingController(text:existing?.title??'');
    final amount=TextEditingController(text:existing?.amount.toString()??'');
    bool inc=existing?.income??false;
    String category=existing?.category??'Food';
    final result=await showModalBottomSheet<Entry>(
      context:context,isScrollControlled:true,backgroundColor:Colors.transparent,
      builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>Padding(
        padding:EdgeInsets.only(bottom:MediaQuery.of(ctx).viewInsets.bottom),
        child:GlassSheet(child:Padding(
          padding:const EdgeInsets.fromLTRB(22,12,22,24),
          child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
            Center(child:Container(width:38,height:4,decoration:BoxDecoration(color:ink.withValues(alpha:.16),borderRadius:BorderRadius.circular(9)))),
            const SizedBox(height:22),
            Text(existing==null?'New transaction':'Edit transaction',style:const TextStyle(fontSize:22,fontWeight:FontWeight.w700,letterSpacing:-.5)),
            const SizedBox(height:18),
            SegmentedButton<bool>(showSelectedIcon:false,segments:const [ButtonSegment(value:false,label:Text('Expense')),ButtonSegment(value:true,label:Text('Income'))],selected:{inc},onSelectionChanged:(v)=>refresh(() { inc = v.first; category = inc ? 'Salary' : 'Food'; })),
            const SizedBox(height:14),
            TextField(controller:title,decoration:const InputDecoration(labelText:'Description',prefixIcon:Icon(Icons.edit_note_rounded))),
            const SizedBox(height:10),
            TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Amount (₹)',prefixIcon:Icon(Icons.currency_rupee_rounded))),
            const SizedBox(height:10),
            DropdownButtonFormField<String>(initialValue:category,decoration:const InputDecoration(labelText:'Category',prefixIcon:Icon(Icons.category_outlined)),items:(inc?['Salary','Interest','Gift','Other']:['Food','Home','Transport','Shopping','Bills','Health','Other']).map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>refresh(()=>category=v??category)),
            const SizedBox(height:18),
            SizedBox(width:double.infinity,height:52,child:FilledButton(onPressed:(){
              final a=double.tryParse(amount.text.trim());
              if(title.text.trim().isEmpty||a==null||a<=0){ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content:Text('Enter a description and valid amount.')));return;}
              Navigator.pop(ctx,Entry(title.text.trim(),category,a,inc,existing?.date??DateTime.now()));
            },child:Text(existing==null?'Save transaction':'Save changes'))),
          ]),
        )),
      )),
    );
    title.dispose();amount.dispose();
    if(result!=null){
      setState((){if(existing==null){entries.insert(0,result);}else{final i=entries.indexOf(existing);if(i>=0)entries[i]=result;}});
      await _save();
    }
  }

  Future<void> _manageEntry(Entry e) async {
    final action=await showDialog<String>(context:context,builder:(ctx)=>Dialog(
      backgroundColor:Colors.transparent,elevation:0,insetPadding:const EdgeInsets.symmetric(horizontal:42),
      child:GlassSheet(child:Padding(padding:const EdgeInsets.all(12),child:Column(mainAxisSize:MainAxisSize.min,children:[
        ListTile(leading:const Icon(Icons.edit_rounded,color:accent),title:const Text('Edit details'),onTap:()=>Navigator.pop(ctx,'edit')),
        ListTile(leading:const Icon(Icons.delete_outline_rounded,color:coral),title:const Text('Delete transaction'),onTap:()=>Navigator.pop(ctx,'delete')),
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
      ]))),
    ));
    if(!mounted||action==null)return;
    if(action=='edit'){await _transactionPopup(existing:e);}
    if(action=='delete'){
      final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Delete transaction?'),content:Text('Remove “${e.title}” from your records?'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))],
      ));
      if(!mounted)return;
      if(yes==true){setState(()=>entries.remove(e));await _save();}
    }
  }

  @override Widget build(BuildContext context)=>Scaffold(
    extendBody:true,
    body:SafeArea(child:!ready?const Center(child:CircularProgressIndicator(color:accent)):Stack(children:[
      const Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFFFFFCF5),Color(0xFFF1EDE4),Color(0xFFECEFEA)])))),
      Positioned(top:-100,right:-75,child:_glow(const Color(0xFFE7CFA7),220)),
      Positioned(bottom:120,left:-95,child:_glow(const Color(0xFFC8DDD2),220)),
      IndexedStack(index:tab,children:[_dashboard(),_categories(),_recurring()]),
    ])),
    floatingActionButton:ready?FloatingActionButton(onPressed:()=>_transactionPopup(),backgroundColor:ink,foregroundColor:Colors.white,elevation:8,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(19)),child:const Icon(Icons.add_rounded,size:27)):null,
    floatingActionButtonLocation:FloatingActionButtonLocation.endFloat,
    bottomNavigationBar:ready?SafeArea(top:false,child:Padding(
      padding:const EdgeInsets.fromLTRB(20,0,20,10),
      child:ClipRRect(borderRadius:BorderRadius.circular(26),child:BackdropFilter(filter:ImageFilter.blur(sigmaX:22,sigmaY:22),child:Container(
        decoration:BoxDecoration(color:Colors.white.withValues(alpha:.78),borderRadius:BorderRadius.circular(26),border:Border.all(color:Colors.white.withValues(alpha:.9)),boxShadow:[BoxShadow(color:ink.withValues(alpha:.08),blurRadius:28,offset:const Offset(0,8))]),
        child:NavigationBar(height:66,backgroundColor:Colors.transparent,elevation:0,indicatorColor:accent.withValues(alpha:.14),selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const[
          NavigationDestination(icon:Icon(Icons.space_dashboard_outlined),selectedIcon:Icon(Icons.space_dashboard_rounded),label:'Home'),
          NavigationDestination(icon:Icon(Icons.pie_chart_outline_rounded),selectedIcon:Icon(Icons.pie_chart_rounded),label:'Spending'),
          NavigationDestination(icon:Icon(Icons.autorenew_rounded),label:'Recurring'),
        ]),
      ))),
    )):null,
  );

  Widget _glow(Color c,double size)=>IgnorePointer(child:Container(width:size,height:size,decoration:BoxDecoration(shape:BoxShape.circle,boxShadow:[BoxShadow(color:c.withValues(alpha:.42),blurRadius:90,spreadRadius:20)])));

  Widget _dashboard()=>ListView(padding:const EdgeInsets.fromLTRB(20,18,20,120),children:[
    Row(children:[
      Container(width:42,height:42,decoration:BoxDecoration(color:Colors.white.withValues(alpha:.8),borderRadius:BorderRadius.circular(15),border:Border.all(color:Colors.white)),child:const Icon(Icons.account_balance_wallet_outlined,color:accent)),
      const SizedBox(width:11),
      const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('ARTH',style:TextStyle(fontSize:11,fontWeight:FontWeight.w800,letterSpacing:2,color:accent)),Text('Your money, in focus',style:TextStyle(fontSize:12,color:muted))])),
      IconButton(onPressed:(){},icon:const Icon(Icons.notifications_none_rounded,color:ink)),
    ]),
    const SizedBox(height:26),
    const Text('TOTAL BALANCE',style:TextStyle(fontSize:10,fontWeight:FontWeight.w700,letterSpacing:1.8,color:muted)),
    const SizedBox(height:7),
    Text(money(income-expenses),style:const TextStyle(fontSize:38,fontWeight:FontWeight.w800,letterSpacing:-1.6,color:ink)),
    const SizedBox(height:5),
    const Text('Recorded cash flow · INR',style:TextStyle(fontSize:12,color:muted)),
    const SizedBox(height:22),
    Row(children:[
      Expanded(child:_metric('Income',money(income),green,Icons.south_west_rounded)),
      const SizedBox(width:12),
      Expanded(child:_metric('Expenses',money(expenses),coral,Icons.north_east_rounded)),
    ]),
    const SizedBox(height:18),
    _glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Expanded(child:Text('Cash flow',style:TextStyle(fontSize:16,fontWeight:FontWeight.w700))),_pill('THIS MONTH')]),
      const SizedBox(height:18),
      SizedBox(height:112,child:CustomPaint(painter:CashBars(income:income,expenses:expenses),child:const SizedBox.expand())),
      const SizedBox(height:8),
      Row(children:[_legend('Income',green),const SizedBox(width:16),_legend('Expenses',coral)]),
    ])),
    const SizedBox(height:24),
    Row(children:[const Expanded(child:Text('Recent activity',style:TextStyle(fontSize:17,fontWeight:FontWeight.w700))),TextButton(onPressed:()=>setState(()=>tab=1),child:const Text('View all'))]),
    if(entries.isEmpty)_glass(child:const Padding(padding:EdgeInsets.symmetric(vertical:22),child:Column(children:[Icon(Icons.receipt_long_outlined,size:30,color:accent),SizedBox(height:10),Text('Nothing here yet',style:TextStyle(fontWeight:FontWeight.w700)),SizedBox(height:4),Text('Add a transaction to get started.',style:TextStyle(color:muted,fontSize:12))])))
    else ...entries.take(6).map(_entryTile),
  ]);

  Widget _metric(String label,String value,Color c,IconData icon)=>_glass(padding:const EdgeInsets.all(15),child:Row(children:[
    Container(width:35,height:35,decoration:BoxDecoration(color:c.withValues(alpha:.12),borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:c,size:17)),
    const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label,style:const TextStyle(fontSize:11,color:muted)),const SizedBox(height:4),
      FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(value,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800))),
    ])),
  ]));
  Widget _glass({required Widget child,EdgeInsets padding=const EdgeInsets.all(17)})=>ClipRRect(
    borderRadius:BorderRadius.circular(23),
    child:BackdropFilter(filter:ImageFilter.blur(sigmaX:18,sigmaY:18),child:Container(
      padding:padding,
      decoration:BoxDecoration(color:Colors.white.withValues(alpha:.66),borderRadius:BorderRadius.circular(23),border:Border.all(color:Colors.white.withValues(alpha:.92),width:1.2),boxShadow:[BoxShadow(color:const Color(0xFF6C604B).withValues(alpha:.07),blurRadius:24,offset:const Offset(0,9))]),
      child:child,
    )),
  );
  Widget _pill(String s)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:accent.withValues(alpha:.12),borderRadius:BorderRadius.circular(30)),child:Text(s,style:const TextStyle(fontSize:9,fontWeight:FontWeight.w800,letterSpacing:.8,color:accent)));
  Widget _legend(String s,Color c)=>Row(children:[Container(width:7,height:7,decoration:BoxDecoration(color:c,shape:BoxShape.circle)),const SizedBox(width:6),Text(s,style:const TextStyle(fontSize:10,color:muted))]);
  Widget _entryTile(Entry e)=>Padding(padding:const EdgeInsets.only(bottom:9),child:_entryTileCard(e));
  Widget _entryTileCard(Entry e)=>_glass(padding:const EdgeInsets.symmetric(horizontal:13,vertical:12),child:InkWell(onTap:()=>_manageEntry(e),borderRadius:BorderRadius.circular(18),child:Row(children:[
    Container(width:38,height:38,decoration:BoxDecoration(color:(e.income?green:accent).withValues(alpha:.12),borderRadius:BorderRadius.circular(13)),child:Icon(e.income?Icons.south_west_rounded:Icons.shopping_bag_outlined,color:e.income?green:accent,size:18)),
    const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(e.title,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12)),Text('${e.category} · ${e.date.day}/${e.date.month}/${e.date.year}',style:const TextStyle(color:muted,fontSize:10)),
    ])),
    Text('${e.income?'+':'−'}${money(e.amount)}',style:TextStyle(color:e.income?green:coral,fontWeight:FontWeight.w800,fontSize:12)),
    const SizedBox(width:5),const Icon(Icons.more_horiz,color:muted,size:19),
  ])));

  Widget _categories(){
    final totals=_monthCategoryTotals();
    final limits=_currentBudgets();
    final categories=<String>{...totals.keys,...limits.keys}.toList()..sort();
    final totalLimit=limits.values.fold(0.0,(a,b)=>a+b);
    return ListView(padding:const EdgeInsets.fromLTRB(20,24,20,120),children:[
      const Text('Spending',style:TextStyle(fontSize:29,fontWeight:FontWeight.w800,letterSpacing:-.8)),
      Text('Your ${DateTime.now().month}/${DateTime.now().year} money overview',style:const TextStyle(color:muted,fontSize:12)),
      const SizedBox(height:20),
      _glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Expanded(child:Text('This month',style:TextStyle(fontWeight:FontWeight.w700,fontSize:16))),_pill('MONTHLY')]),
        const SizedBox(height:16),
        Row(children:[
          Expanded(child:_stat('Spent',money(monthExpenses),coral)),
          Expanded(child:_stat('Income',money(monthIncome),green)),
          Expanded(child:_stat('Budget',totalLimit>0?money(totalLimit):'Not set',accent)),
        ]),
        if(totalLimit>0)...[
          const SizedBox(height:15),
          ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:(monthExpenses/totalLimit).clamp(0.0,1.0).toDouble(),minHeight:8,backgroundColor:ink.withValues(alpha:.08),color:monthExpenses>totalLimit?coral:green)),
          const SizedBox(height:6),
          Text('${(monthExpenses/totalLimit*100).round()}% of total budget used',style:const TextStyle(color:muted,fontSize:10)),
        ],
      ])),
      const SizedBox(height:22),
      Row(children:[const Expanded(child:Text('Category budgets',style:TextStyle(fontSize:17,fontWeight:FontWeight.w700))),TextButton.icon(onPressed:()=>_manageBudget(),icon:const Icon(Icons.add_rounded,size:17),label:const Text('Set budget'))]),
      if(categories.isEmpty)_glass(child:const Padding(padding:EdgeInsets.symmetric(vertical:18),child:Text('Add transactions and set monthly limits to see your spending insights.',style:TextStyle(color:muted,fontSize:12))))
      else ...categories.map((category){
        final spent=totals[category]??0;
        final limit=limits[category]??0;
        final progress=limit>0?(spent/limit).clamp(0.0,1.0).toDouble():0.0;
        final over=limit>0&&spent>limit;
        return Padding(padding:const EdgeInsets.only(bottom:10),child:_glass(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Expanded(child:Text(category,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w700))),Text(money(spent),style:TextStyle(fontSize:13,fontWeight:FontWeight.w800,color:over?coral:ink)),const SizedBox(width:8),IconButton(visualDensity:VisualDensity.compact,onPressed:()=>_manageBudget(initialCategory:optionsForBudget(category)),icon:const Icon(Icons.tune_rounded,size:18,color:accent),tooltip:'Set category budget')]),
          if(limit>0)...[
            const SizedBox(height:5),
            ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:progress,minHeight:7,backgroundColor:ink.withValues(alpha:.08),color:over?coral:green)),
            const SizedBox(height:5),
            Text(over?'Over budget by ${money(spent-limit)}':'${money(limit-spent)} left · ${money(limit)} limit',style:TextStyle(fontSize:10,color:over?coral:muted,fontWeight:FontWeight.w600)),
          ] else const Text('No budget set',style:TextStyle(fontSize:10,color:muted)),
        ])));
      }),
    ]);
  }
  String optionsForBudget(String category)=>['Food','Home','Transport','Shopping','Bills','Health','Other'].contains(category)?category:'Other';

  Widget _stat(String l,String v,Color c)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(l,style:const TextStyle(fontSize:10,color:muted)),Text(v,style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:c))]);

  Widget _recurring()=>ListView(padding:const EdgeInsets.fromLTRB(20,24,20,120),children:[
    Row(children:[const Expanded(child:Text('Recurring',style:TextStyle(fontSize:29,fontWeight:FontWeight.w800,letterSpacing:-.8))),FilledButton.icon(onPressed:()=>_manageRecurring(),icon:const Icon(Icons.add_rounded,size:18),label:const Text('Add'))]),
    const Text('Your regular money commitments',style:TextStyle(color:muted,fontSize:12)),
    const SizedBox(height:18),
    if(recurringItems.isEmpty)_glass(child:Column(children:[const Icon(Icons.autorenew_rounded,color:accent,size:34),const SizedBox(height:12),const Text('No recurring items yet',style:TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:6),const Text('Add EMIs, SIPs, salary, rent or regular bills. Mark each one paid to record it automatically.',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:14),OutlinedButton(onPressed:()=>_manageRecurring(),child:const Text('Add your first item'))]))
    else ...recurringItems.map((item)=>Padding(padding:const EdgeInsets.only(bottom:10),child:_glass(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Container(width:38,height:38,decoration:BoxDecoration(color:(item.income?green:accent).withValues(alpha:.12),borderRadius:BorderRadius.circular(13)),child:Icon(item.income?Icons.south_west_rounded:Icons.autorenew_rounded,color:item.income?green:accent)),const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(item.title,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w700)),Text(item.category+' · '+item.frequency,style:const TextStyle(color:muted,fontSize:10))])),Text((item.income?'+':'−')+money(item.amount),style:TextStyle(fontWeight:FontWeight.w800,color:item.income?green:coral))]),
      const SizedBox(height:8),
      Row(children:[Expanded(child:Text('Next due · '+item.nextDue.day.toString()+'/'+item.nextDue.month.toString()+'/'+item.nextDue.year.toString(),style:const TextStyle(color:muted,fontSize:11))),IconButton(tooltip:'Delete',visualDensity:VisualDensity.compact,onPressed:()=>_deleteRecurring(item),icon:const Icon(Icons.delete_outline,size:18,color:coral))]),
      SizedBox(width:double.infinity,child:FilledButton.tonal(onPressed:()=>_markRecurringPaid(item),child:const Text('Mark paid · record transaction'))),
    ])))),
    const SizedBox(height:8),
    _glass(child:const Text('Marking an item paid adds it to transaction history and advances its next due date.',style:TextStyle(color:muted,fontSize:11))),
  ]);
  Widget _recurringRow(IconData i,String t,String f)=>Padding(padding:const EdgeInsets.only(bottom:9),child:_glass(padding:const EdgeInsets.all(14),child:Row(children:[Icon(i,color:accent),const SizedBox(width:12),Expanded(child:Text(t,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600))),Text(f,style:const TextStyle(color:muted,fontSize:10))])));
}

class GlassSheet extends StatelessWidget {
  const GlassSheet({super.key,required this.child});
  final Widget child;
  @override Widget build(BuildContext context)=>ClipRRect(borderRadius:const BorderRadius.vertical(top:Radius.circular(30)),child:BackdropFilter(filter:ImageFilter.blur(sigmaX:24,sigmaY:24),child:Container(decoration:BoxDecoration(color:const Color(0xFFFCFBF7).withValues(alpha:.96),borderRadius:const BorderRadius.vertical(top:Radius.circular(30)),border:Border.all(color:Colors.white)),child:child)));
}

class CashBars extends CustomPainter {
  CashBars({required this.income,required this.expenses});
  final double income,expenses;
  @override void paint(Canvas c,Size s){
    final p=Paint()..strokeWidth=5..strokeCap=StrokeCap.round;
    final maxV=income>expenses?income:expenses;
    for(int i=0;i<16;i++){final x=8+i*(s.width-16)/15;final h1=maxV==0?12:12+(income/maxV)*48*((i%5+3)/7);final h2=maxV==0?8:8+(expenses/maxV)*38*((i%4+2)/6);p.color=green.withValues(alpha:.85);c.drawLine(Offset(x,s.height-4),Offset(x,s.height-h1),p);p.color=coral.withValues(alpha:.85);c.drawLine(Offset(x+5,s.height-4),Offset(x+5,s.height-h2),p);}
  }
  @override bool shouldRepaint(covariant CashBars old)=>old.income!=income||old.expenses!=expenses;
}
class DonutPainter extends CustomPainter {
  DonutPainter({required this.expenses});final double expenses;
  @override void paint(Canvas c,Size s){final rect=Rect.fromLTWH(5,5,s.width-10,s.height-10);final p=Paint()..style=PaintingStyle.stroke..strokeWidth=19..strokeCap=StrokeCap.round;p.color=const Color(0xFFE5E2D9);c.drawArc(rect,0,6.283,false,p);p.color=green;c.drawArc(rect,-1.57,expenses==0?2.4:3.7,false,p);p.color=coral;c.drawArc(rect,2.13,expenses==0?1.1:1.8,false,p);}
  @override bool shouldRepaint(covariant DonutPainter old)=>old.expenses!=expenses;
}
