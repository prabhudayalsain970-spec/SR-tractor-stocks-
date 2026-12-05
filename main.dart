import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const SUPABASE_URL = 'https://lxctqwdkohcdzjdideqd.supabase.co';
const SUPABASE_ANON_KEY = 'sb_publishable_3kkzq1bhpAkGXZ4Ut4g44Q_mBbcM6SZ';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: SUPABASE_URL, anonKey: SUPABASE_ANON_KEY);
  runApp(const SRTractorApp());
}

final db = Supabase.instance.client;
final dateFmt = DateFormat('dd-MM-yyyy');

class SRTractorApp extends StatelessWidget {
  const SRTractorApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'SR Tractor Stock Manager',
    theme: ThemeData(colorSchemeSeed: const Color(0xff168447), useMaterial3: true),
    home: const LoginPage(),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false;
  String error = '';
  Future<void> login() async {
    setState(() { busy = true; error = ''; });
    try {
      await db.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
    } catch (e) { setState(() => error = 'Login नहीं हुआ: $e'); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(padding: const EdgeInsets.all(24), child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.agriculture, size: 64, color: Color(0xff168447)),
          const Text('SR Tractor Stock Manager', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          TextField(controller: email, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
          if (error.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(error, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 12),
          FilledButton(onPressed: busy ? null : login, child: Text(busy ? 'Login...' : 'Login')),
        ],
      )))),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  int tab = 0;
  DateTime selectedDate = DateTime.now();
  final search = TextEditingController();
  Future<List<Map<String,dynamic>>> get tractors async {
    final rows = await db.from('tractors').select().order('added_at', ascending: false);
    return List<Map<String,dynamic>>.from(rows);
  }
  Future<void> refresh() async { if (mounted) setState(() {}); }
  Future<void> deliver(Map<String,dynamic> t) async {
    await db.from('tractors').update({'status':'delivered','delivered_at':DateTime.now().toIso8601String()}).eq('id', t['id']);
    await refresh();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SR Tractor Stock Manager'), actions: [
      IconButton(tooltip: 'Logout', onPressed: () async { await db.auth.signOut(); if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage())); }, icon: const Icon(Icons.logout))
    ]),
    floatingActionButton: FloatingActionButton.extended(onPressed: () async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTractorPage()));
      await refresh();
    }, icon: const Icon(Icons.add), label: const Text('Add Stock')),
    body: FutureBuilder<List<Map<String,dynamic>>>(future: tractors, builder: (context,s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child:CircularProgressIndicator());
      if (s.hasError) return Center(child: Text('डेटा लोड नहीं हुआ: ${s.error}'));
      final all = s.data ?? [];
      final available = all.where((x)=>x['status']=='available').toList();
      final delivered = all.where((x)=>x['status']=='delivered').toList();
      final q = search.text.toLowerCase();
      final filtered = all.where((x) => '${x['model']} ${x['chassis_number']} ${x['engine_number']}'.toLowerCase().contains(q)).toList();
      return RefreshIndicator(onRefresh: refresh, child: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          _stat('Total Stock', all.length, Colors.blue),
          _stat('Available', available.length, Colors.green),
          _stat('Delivered', delivered.length, Colors.orange),
        ]),
        const SizedBox(height: 18),
        SegmentedButton<int>(segments: const [
          ButtonSegment(value:0,label:Text('Stock'),icon:Icon(Icons.inventory_2)),
          ButtonSegment(value:1,label:Text('पुराना Stock'),icon:Icon(Icons.history)),
        ], selected: {tab}, onSelectionChanged:(v)=>setState(()=>tab=v.first)),
        if (tab==1) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: () async {
            final d = await showDatePicker(context: context, initialDate:selectedDate, firstDate:DateTime(2020), lastDate:DateTime(2100));
            if(d!=null) setState(()=>selectedDate=d);
          }, icon: const Icon(Icons.calendar_month), label: Text('तारीख: ${dateFmt.format(selectedDate)}')),
          Text('चुनी हुई तारीख के दिन के अंत तक उपलब्ध स्टॉक', style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 12),
        TextField(controller: search, onChanged:(_)=>setState((){}), decoration: const InputDecoration(prefixIcon:Icon(Icons.search), hintText:'Model / Chassis / Engine खोजें', border:OutlineInputBorder())),
        const SizedBox(height: 10),
        if(tab==0) ...filtered.map((t)=>_tractorCard(t, () => deliver(t))),
        if(tab==1) ..._historical(available, delivered, all).map((t)=>_tractorCard(t, null)),
      ]));
    }),
  );
  List<Map<String,dynamic>> _historical(List<Map<String,dynamic>> a,List<Map<String,dynamic>> d,List<Map<String,dynamic>> all) {
    final end = DateTime(selectedDate.year,selectedDate.month,selectedDate.day,23,59,59).toUtc();
    return all.where((t) {
      final added = DateTime.parse(t['added_at']).toUtc();
      final delivery = t['delivered_at']==null ? null : DateTime.parse(t['delivered_at']).toUtc();
      return !added.isAfter(end) && (delivery==null || delivery.isAfter(end));
    }).toList();
  }
  Widget _stat(String title,int n,Color c)=>SizedBox(width:150,child:Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title),Text('$n',style:TextStyle(fontSize:28,fontWeight:FontWeight.bold,color:c))]))));
  Widget _tractorCard(Map<String,dynamic> t,VoidCallback? onDeliver)=>Card(child:ListTile(
    title: Text('${t['company']} ${t['model']}'),
    subtitle: Text('Chassis: ${t['chassis_number']}\\nEngine: ${t['engine_number'] ?? '-'}\\nColour: ${t['colour'] ?? '-'} | Gear: ${t['gear_type'] ?? '-'}'),
    isThreeLine:true, trailing: onDeliver==null ? Chip(label:Text(t['status'])) : IconButton(tooltip:'Deliver',onPressed:onDeliver,icon:const Icon(Icons.local_shipping,color:Colors.green)),
  ));
}

class AddTractorPage extends StatefulWidget {
  const AddTractorPage({super.key});
  @override
  State<AddTractorPage> createState()=>_AddTractorPageState();
}
class _AddTractorPageState extends State<AddTractorPage> {
  final model=TextEditingController(), chassis=TextEditingController(), engine=TextEditingController(), mfg=TextEditingController();
  final customer=TextEditingController(), mobile=TextEditingController(), bill=TextEditingController();
  String colour='Blue', gear='Side Gear';
  bool saving=false; String error='';
  Future<void> save() async {
    if(model.text.trim().isEmpty || chassis.text.trim().isEmpty) {setState(()=>error='Model और Chassis Number जरूरी हैं');return;}
    setState(()=>saving=true); error='';
    try {
      await db.from('tractors').insert({
        'company':'SWARAJ','model':model.text.trim(),'chassis_number':chassis.text.trim().toUpperCase(),
        'engine_number':engine.text.trim().isEmpty?null:engine.text.trim().toUpperCase(),
        'manufacturing_month_year':mfg.text.trim().isEmpty?null:mfg.text.trim(),
        'colour':colour,'gear_type':gear,'created_by':db.auth.currentUser?.id,
      });
      if(mounted) Navigator.pop(context);
    } on PostgrestException catch(e) {
      setState(()=>error=e.code=='23505'?'यह Entry पहले से हो चुकी है। Chassis Number दोबारा जाँचें।':'Save नहीं हुआ: ${e.message}');
    } catch(e) {setState(()=>error='Save नहीं हुआ: $e');}
    if(mounted) setState(()=>saving=false);
  }
  Widget field(String label,TextEditingController c,{String? hint})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:c,decoration:InputDecoration(labelText:label,hintText:hint,border:const OutlineInputBorder())));
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Add Tractor Stock')),body:ListView(padding:const EdgeInsets.all(16),children:[
    field('Model *',model,hint:'जैसे 744 XT N'),field('Chassis Number *',chassis),field('Engine Number',engine),field('Manufacturing Month/Year',mfg,hint:'MM/YY'),
    DropdownButtonFormField(value:colour,decoration:const InputDecoration(labelText:'Tractor Colour'),items:['Blue','Red','Green','Other'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setState(()=>colour=v!)),
    const SizedBox(height:12),
    DropdownButtonFormField(value:gear,decoration:const InputDecoration(labelText:'Gear Type'),items:['Side Gear','Center Gear','Other'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setState(()=>gear=v!)),
    if(error.isNotEmpty) Padding(padding:const EdgeInsets.all(8),child:Text(error,style:const TextStyle(color:Colors.red))),
    FilledButton.icon(onPressed:saving?null:save,icon:const Icon(Icons.save),label:Text(saving?'Saving...':'Save Stock')),
  ]));
}
