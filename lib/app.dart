import 'package:flutter/material.dart';
import 'agents.dart';
import 'data.dart';
import 'local_database.dart';
import 'model.dart';

class IaPronosticApp extends StatelessWidget {
  const IaPronosticApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'IA PRONOSTIC',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16A36A), brightness: Brightness.dark)),
        home: const DashboardPage(),
      );
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final repository = FootballRepository();
  String league = 'F1';
  String? home, away, message, test;
  LeagueData? data;
  List<AgentReport> reports = [];
  bool busy = false;

  Future<void> guard(Future<void> Function() action) async {
    setState(() { busy = true; message = null; });
    try {
      await action();
    } catch (e) {
      message = 'Échec : vérifie ta connexion et réessaie.\n$e';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() => guard(() async {
        data = await repository.load(league);
        home = away = test = null;
        reports = [];
      });

  Future<void> analyse() => guard(() async {
        reports = AgentOrchestrator.run(Dossier(data!, home!, away!, DateTime.now()));
        await LocalDatabase.instance.save(home!, away!, reports.last.details);
      });

  Widget picker(String hint, String? value, ValueChanged<String?> onChanged) => DropdownButton<String>(
        isExpanded: true,
        hint: Text(hint),
        value: value,
        items: [for (final t in data!.teams) DropdownMenuItem(value: t, child: Text(t))],
        onChanged: busy ? null : onChanged,
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('IA PRONOSTIC')),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            DropdownButton<String>(
              isExpanded: true,
              value: league,
              items: [for (final e in leagues.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: busy ? null : (v) => setState(() { league = v!; data = null; reports = []; test = null; }),
            ),
            FilledButton(onPressed: busy ? null : load, child: const Text('Charger les données')),
            if (busy) const LinearProgressIndicator(),
            if (message != null) Text(message!),
            if (data != null) ...[
              picker('Équipe à domicile', home, (v) => setState(() { home = v; reports = []; })),
              picker('Équipe à l’extérieur', away, (v) => setState(() { away = v; reports = []; })),
              FilledButton(
                onPressed: busy || home == null || away == null || home == away ? null : analyse,
                child: const Text('Analyser le match'),
              ),
              OutlinedButton(
                onPressed: busy ? null : () => setState(() => test = backtest(data!.history)),
                child: const Text('Tester la fiabilité du modèle'),
              ),
            ],
            if (test != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(test!))),
            for (final r in reports)
              Card(child: ListTile(
                leading: Icon(r.available ? Icons.check_circle : Icons.remove_circle_outline),
                title: Text(r.agent),
                subtitle: Text(r.details),
              )),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Des probabilités, pas des certitudes. Données : football-data.co.uk.', style: TextStyle(fontSize: 12)),
            ),
          ]),
        ),
      );
}
