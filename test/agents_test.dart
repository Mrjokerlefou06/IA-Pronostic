import 'package:flutter_test/flutter_test.dart';
import 'package:ia_pronostic/agents.dart';
import 'package:ia_pronostic/data.dart';

void main() {
  final history = [
    for (var i = 1; i <= 10; i++) Match(DateTime(2026, 11, i), 'A', 'B', 2, 1, null),
  ];
  Dossier run(String home, String away) {
    final d = Dossier(LeagueData(history, [], false), home, away, DateTime(2026, 11, 20));
    AgentOrchestrator.run(d);
    return d;
  }

  test('onze agents et probabilités cohérentes', () {
    final d = run('A', 'B');
    expect(d.reports.length, 11);
    expect(d.prediction!.probs.reduce((a, b) => a + b), closeTo(1, 1e-9));
  });

  test('aucun pronostic sans données', () {
    final d = run('B', 'A');
    expect(d.blocked, isTrue);
    expect(d.reports[9].available, isFalse);
  });

  test('lecture CSV', () {
    final m = parseCsv('Div,Date,HomeTeam,AwayTeam,FTHG,FTAG\nF1,05/12/2026,A,B,3,0').single;
    expect([m.date.month, m.hg, m.ag], [12, 3, 0]);
  });
}
