
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(SmartPigFarmApp());
}

class SmartPigFarmApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Pig Farm',
      theme: ThemeData(primarySwatch: Colors.green, useMaterial3: true),
      home: HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class Pig {
  String id;
  String gender;
  DateTime dob;
  Pig({required this.id, required this.gender, required this.dob});

  int get daysAlive => DateTime.now().difference(dob).inDays;
  int get weeksAlive => (daysAlive / 7).floor();

  Map<String, dynamic> toJson() => {'id': id, 'gender': gender, 'dob': dob.toIso8601String()};
  factory Pig.fromJson(Map<String, dynamic> j) => Pig(id: j['id'], gender: j['gender'], dob: DateTime.parse(j['dob']));
}

class Storage {
  static const key = 'pigs';
  static Future<List<Pig>> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getStringList(key) ?? [];
    return s.map((e) => Pig.fromJson(jsonDecode(e))).toList();
  }
  static Future<void> save(List<Pig> pigs) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(key, pigs.map((e) => jsonEncode(e.toJson())).toList());
  }
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await plugin.initialize(const InitializationSettings(android: android));
  }
  static Future<void> show(String title, String body) async {
    await plugin.show(0, title, body, const NotificationDetails(android: AndroidNotificationDetails('tasks','Tasks', importance: Importance.high)));
  }
}

List<String> getTasksForPig(Pig pig) {
  final d = pig.daysAlive;
  final w = pig.weeksAlive;
  List<String> t = [];
  if (d == 3) t.add('Iron + kata meno');
  if (d == 10) t.add('Creep feed');
  if (d == 21) t.add('Iron');
  if (d == 45) t.add('Starter + weaning');
  if (w == 7) t.add('Dawa ya minyoo');
  if (d == 1) t.add('Angalia joto na kunyonya');
  return t;
}

class HomeScreen extends StatefulWidget { @override _HomeScreenState createState() => _HomeScreenState(); }
class _HomeScreenState extends State<HomeScreen> {
  List<Pig> pigs = [];
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { pigs = await Storage.load(); setState((){}); checkTasks(); }
  void checkTasks() {
    for (var p in pigs) {
      final tasks = getTasksForPig(p);
      if (tasks.isNotEmpty) NotificationService.show('Task: ${p.id}', tasks.join(', '));
    }
  }
  @override Widget build(BuildContext context) {
    final todayTasks = pigs.expand((p) => getTasksForPig(p).map((t) => '${p.id} → $t')).toList();
    return Scaffold(
      appBar: AppBar(title: Text('Smart Pig Farm'), backgroundColor: Colors.green[700]),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Card(child: ListTile(leading: Icon(Icons.pets, color: Colors.pink), title: Text('Idadi ya nguruwe'), trailing: Text('${pigs.length}', style: TextStyle(fontSize:24, fontWeight: FontWeight.bold)))),
          SizedBox(height:12),
          Text('Tasks za Leo 🔥', style: TextStyle(fontSize:18, fontWeight: FontWeight.bold)),
          Expanded(child: todayTasks.isEmpty ? Center(child: Text('Hakuna task leo')) : ListView.builder(itemCount: todayTasks.length, itemBuilder: (_,i)=> Card(child: ListTile(leading: Icon(Icons.task_alt), title: Text(todayTasks[i]))))),
        ]),
      ),
      floatingActionButton: FloatingActionButton(onPressed: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => AddPigScreen())); load(); }, child: Icon(Icons.add), backgroundColor: Colors.green),
      bottomNavigationBar: BottomNavigationBar(items: [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.list), label: 'Orodha'),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Reports'),
      ], onTap: (i){ if(i==1) Navigator.push(context, MaterialPageRoute(builder: (_) => ListScreen(pigs: pigs))); if(i==2) Navigator.push(context, MaterialPageRoute(builder: (_) => ReportsScreen())); }),
    );
  }
}

class AddPigScreen extends StatefulWidget { @override _AddPigScreenState createState() => _AddPigScreenState(); }
class _AddPigScreenState extends State<AddPigScreen> {
  String gender='Dume'; DateTime dob=DateTime.now();
  Future<void> save() async {
    final pigs = await Storage.load();
    final id = 'NG${(pigs.length+1).toString().padLeft(3,'0')}';
    pigs.add(Pig(id:id, gender:gender, dob:dob));
    await Storage.save(pigs);
    Navigator.pop(context);
  }
  @override Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Add Nguruwe')), body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
      DropdownButtonFormField(value: gender, items: ['Dume','Jike'].map((e)=>DropdownMenuItem(value:e, child: Text(e))).toList(), onChanged: (v)=>setState(()=>gender=v!), decoration: InputDecoration(labelText: 'Jinsia')),
      SizedBox(height:12),
      ListTile(title: Text('Tarehe ya kuzaliwa: ${DateFormat('yyyy-MM-dd').format(dob)}'), trailing: Icon(Icons.calendar_today), onTap: () async { final d = await showDatePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime.now(), initialDate: dob); if(d!=null) setState(()=>dob=d); }),
      SizedBox(height:20),
      ElevatedButton(onPressed: save, child: Text('Hifadhi'), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, minimumSize: Size(double.infinity,50)))
    ])));
  }
}

class ListScreen extends StatelessWidget {
  final List<Pig> pigs;
  ListScreen({required this.pigs});
  @override Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Orodha ya Nguruwe')), body: ListView.builder(itemCount: pigs.length, itemBuilder: (_,i){ final p=pigs[i]; return Card(child: ListTile(title: Text(p.id), subtitle: Text('${p.gender} • ${DateFormat('yyyy-MM-dd').format(p.dob)} • Siku ${p.daysAlive}'), trailing: Icon(Icons.chevron_right), onTap: ()=> showDialog(context: context, builder: (_)=> AlertDialog(title: Text(p.id), content: Text('Tasks: ${getTasksForPig(p).join(', ') or 'Hakuna'}')))); }));
  }
}

class ReportsScreen extends StatelessWidget {
  @override Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Reports')), body: Center(child: Padding(padding: EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.bar_chart, size:80, color: Colors.green),
      SizedBox(height:16),
      Text('Gharama, Mauzo, Faida', style: TextStyle(fontSize:20)),
      SizedBox(height:8),
      Text('Hii itaunganishwa na Firebase baadaye kwa sync na backup.', textAlign: TextAlign.center),
    ]))));
  }
}
