import 'dart:math';
import 'data.dart';
import 'model.dart';

class AgentReport {
  const AgentReport(this.agent, this.available, this.details);
  final String agent, details;
  final bool available;
}

/// Dossier partagé : chaque agent lit ce que les précédents ont produit.
class Dossier {
  Dossier(this.data, this.home, this.away, this.now);
  final LeagueData data;
  final String home, away;
  final DateTime now;
  final reports = <AgentReport>[];
  final warnings = <String>[];
  Prediction? prediction;
  List<double>? market;
  bool blocked = false;
}

class AgentOrchestrator {
  static const names = [
    '1. Form Analyst', '2. Head-to-Head Analyst', '3. Statistics Analyst', '4. Lineup Analyst',
    '5. Context Analyst', '6. Betting Market Analyst', '7. Source Verifier', '8. Data Auditor',
    '9. Critical Analyst', '10. Chief Prediction Officer', '11. Report Manager'];

  static List<AgentReport> run(Dossier d) {
    final agents = <String? Function(Dossier)>[
      _form, _h2h, _stats, (_) => null, (_) => null, _market,
      _source, _audit, _critic, _chief, _report];
    for (var i = 0; i < agents.length; i++) {
      try {
        final text = agents[i](d);
        d.reports.add(AgentReport(names[i], text != null, text ?? 'Aucune donnée gratuite disponible.'));
      } catch (e) {
        d.blocked = true;
        d.reports.add(AgentReport(names[i], false, 'Erreur : $e'));
      }
    }
    return d.reports;
  }

  static String? _form(Dossier d) {
    String form(String team) {
      final last = d.data.history.reversed.where((m) => m.home == team || m.away == team).take(5);
      return last.map((m) {
        final diff = m.home == team ? m.hg! - m.ag! : m.ag! - m.hg!;
        return diff > 0 ? 'V' : diff == 0 ? 'N' : 'D';
      }).join(' ');
    }
    return '${d.home} : ${form(d.home)}\n${d.away} : ${form(d.away)}\n(du plus récent au plus ancien)';
  }

  static String? _h2h(Dossier d) {
    final list = d.data.history.reversed
        .where((m) => {m.home, m.away}.containsAll([d.home, d.away])).take(5).toList();
    if (list.isEmpty) return null;
    return list.map((m) => '${m.home} ${m.hg}-${m.ag} ${m.away}').join('\n');
  }

  static String? _stats(Dossier d) {
    final p = d.prediction = predict(d.data.history, d.home, d.away, d.now);
    if (p == null) return null;
    return 'Buts attendus : ${p.lambdaHome.toStringAsFixed(2)} - ${p.lambdaAway.toStringAsFixed(2)}';
  }

  static String? _market(Dossier d) {
    for (final m in d.data.fixtures) {
      if (m.home == d.home && m.away == d.away) d.market = m.market;
    }
    return d.market == null ? null : 'Cotes converties : ${percent(d.market!)}';
  }

  static String? _source(Dossier d) {
    final last = d.data.history.last.date;
    final age = d.now.difference(last).inDays;
    if (age > 21) d.warnings.add('Dernier résultat vieux de $age jours.');
    if (d.data.offline) d.warnings.add('Hors ligne : données en cache.');
    return 'football-data.co.uk, dernier match : ${last.day}/${last.month}/${last.year}';
  }

  static String? _audit(Dossier d) {
    final keys = d.data.history.map((m) => '${m.date}|${m.home}|${m.away}').toSet();
    d.blocked = d.blocked || d.prediction == null || d.home == d.away || keys.length != d.data.history.length;
    return d.blocked ? 'Contrôle échoué : données insuffisantes ou incohérentes.' : '${keys.length} matchs contrôlés.';
  }

  static String? _critic(Dossier d) {
    final p = d.prediction, m = d.market;
    if (p != null && m != null && [0, 1, 2].any((i) => (p.probs[i] - m[i]).abs() > 0.10)) {
      d.warnings.add('Écart de plus de 10 points avec le marché : prudence.');
    }
    d.warnings.add('Compositions, blessures et contexte non pris en compte.');
    return d.warnings.join('\n');
  }

  static String? _chief(Dossier d) {
    final p = d.prediction;
    if (d.blocked || p == null) return null;
    final top = p.probs.reduce(max);
    final label = top < 0.5 ? 'match ouvert' : 'tendance : ${[d.home, 'nul', d.away][p.probs.indexOf(top)]}';
    return '${percent(p.probs)}\nScore le plus probable : ${p.score}\nAvis : $label';
  }

  static String? _report(Dossier d) {
    final decision = d.reports[9];
    return '${d.home} – ${d.away}\n${decision.available ? decision.details : 'Pas de pronostic publié.'}';
  }

  static String percent(List<double> p) =>
      '1 : ${(p[0] * 100).round()} %  N : ${(p[1] * 100).round()} %  2 : ${(p[2] * 100).round()} %';
}
