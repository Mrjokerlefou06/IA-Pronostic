import 'dart:math';
import 'data.dart';

class Prediction {
  Prediction(this.probs, this.lambdaHome, this.lambdaAway, this.score);
  final List<double> probs; // 1 / N / 2
  final double lambdaHome, lambdaAway;
  final String score;
}

/// Poisson indépendant : forces attaque/défense, pondérées par l'ancienneté.
Prediction? predict(List<Match> history, String home, String away, DateTime at) {
  double w(Match m) => pow(0.5, at.difference(m.date).inDays / 180).toDouble();
  var total = 0.0, goalsH = 0.0, goalsA = 0.0;
  var hw = 0.0, hFor = 0.0, hAgainst = 0.0, aw = 0.0, aFor = 0.0, aAgainst = 0.0;
  var nh = 0, na = 0;
  for (final m in history) {
    if (!m.date.isBefore(at)) continue;
    final k = w(m);
    total += k;
    goalsH += k * m.hg!;
    goalsA += k * m.ag!;
    if (m.home == home) { nh++; hw += k; hFor += k * m.hg!; hAgainst += k * m.ag!; }
    if (m.away == away) { na++; aw += k; aFor += k * m.ag!; aAgainst += k * m.hg!; }
  }
  if (nh < 5 || na < 5 || goalsH == 0 || goalsA == 0) return null;
  final muH = goalsH / total, muA = goalsA / total;
  // Lissage : 5 matchs « moyens » évitent les valeurs extrêmes.
  double strength(double goals, double weight, double mu) => (goals + 5 * mu) / (weight + 5) / mu;
  final lh = muH * strength(hFor, hw, muH) * strength(aAgainst, aw, muH);
  final la = muA * strength(aFor, aw, muA) * strength(hAgainst, hw, muA);
  List<double> dist(double l) {
    final d = [exp(-l)];
    for (var i = 1; i <= 10; i++) { d.add(d.last * l / i); }
    return d;
  }
  final dh = dist(lh), da = dist(la);
  final p = [0.0, 0.0, 0.0];
  var best = 0.0;
  var score = '';
  for (var i = 0; i <= 10; i++) {
    for (var j = 0; j <= 10; j++) {
      final v = dh[i] * da[j];
      p[i > j ? 0 : i == j ? 1 : 2] += v;
      if (v > best) { best = v; score = '$i-$j'; }
    }
  }
  final sum = p[0] + p[1] + p[2];
  return Prediction(p.map((v) => v / sum).toList(), lh, la, score);
}

/// Teste le modèle sur les 300 derniers matchs, avec uniquement le passé de chacun.
/// Score de Brier : plus il est bas, meilleur c'est.
String backtest(List<Match> history) {
  var n = 0, hits = 0;
  var model = 0.0, naive = 0.0, market = 0.0;
  for (final m in history.skip(max(0, history.length - 300))) {
    final past = history.where((x) => x.date.isBefore(m.date)).toList();
    final p = predict(past, m.home, m.away, m.date);
    if (p == null || m.market == null || past.length < 100) continue;
    final real = m.hg! > m.ag! ? 0 : m.hg == m.ag ? 1 : 2;
    final base = [
      past.where((x) => x.hg! > x.ag!).length / past.length,
      past.where((x) => x.hg == x.ag).length / past.length,
      past.where((x) => x.hg! < x.ag!).length / past.length,
    ];
    double brier(List<double> q) => [0, 1, 2].fold(0.0, (s, i) => s + pow(q[i] - (i == real ? 1 : 0), 2).toDouble());
    n++;
    model += brier(p.probs);
    naive += brier(base);
    market += brier(m.market!);
    if (p.probs[real] == p.probs.reduce(max)) hits++;
  }
  if (n == 0) return 'Pas assez de données pour le test.';
  String f(double v) => (v / n).toStringAsFixed(3);
  return '$n matchs testés\nBon résultat : ${(100 * hits / n).round()} %\n'
      'Brier (plus bas = mieux)\nModèle : ${f(model)}\nRéférence naïve : ${f(naive)}\nBookmakers : ${f(market)}';
}
