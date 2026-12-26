import 'dart:convert';
import 'package:dio/dio.dart';
import 'local_database.dart';

/// Source : fichiers CSV gratuits de football-data.co.uk (aucune clé API).
const leagues = {'E0': 'Premier League', 'F1': 'Ligue 1', 'SP1': 'La Liga', 'I1': 'Serie A', 'D1': 'Bundesliga'};
const _base = 'https://www.football-data.co.uk';

class Match {
  Match(this.date, this.home, this.away, this.hg, this.ag, this.market);
  final DateTime date;
  final String home, away;
  final int? hg, ag;
  final List<double>? market; // probabilités implicites 1 / N / 2
}

List<Match> parseCsv(String text, {String? division}) {
  final lines = const LineSplitter().convert(text.replaceAll('\uFEFF', ''));
  if (lines.isEmpty) return [];
  final head = lines.first.split(',');
  final out = <Match>[];
  for (final line in lines.skip(1)) {
    final c = line.split(',');
    String get(String key) {
      final i = head.indexOf(key);
      return i >= 0 && i < c.length ? c[i].trim() : '';
    }
    final d = get('Date').split('/');
    if (d.length != 3 || get('HomeTeam').isEmpty) continue;
    if (division != null && get('Div') != division) continue;
    final day = int.tryParse(d[0]), month = int.tryParse(d[1]);
    var year = int.tryParse(d[2]);
    if (day == null || month == null || year == null) continue;
    if (year < 100) year += 2000;
    final odds = ['AvgH', 'AvgD', 'AvgA'].map((k) => double.tryParse(get(k))).toList();
    List<double>? market;
    if (odds.every((o) => o != null && o > 1)) {
      final inverse = odds.map((o) => 1 / o!).toList();
      final total = inverse.reduce((a, b) => a + b);
      market = inverse.map((v) => v / total).toList();
    }
    out.add(Match(DateTime(year, month, day), get('HomeTeam'), get('AwayTeam'),
        int.tryParse(get('FTHG')), int.tryParse(get('FTAG')), market));
  }
  return out;
}

class LeagueData {
  LeagueData(this.history, this.fixtures, this.offline);
  final List<Match> history, fixtures;
  final bool offline;
  List<String> get teams => history.expand((m) => [m.home, m.away]).toSet().toList()..sort();
}

class FootballRepository {
  final _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 30)));
  bool _offline = false;

  Future<String> _fetch(String url) async {
    try {
      final r = await _dio.get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
      final body = utf8.decode(r.data!, allowMalformed: true);
      await LocalDatabase.instance.putCache(url, body);
      return body;
    } on DioException {
      final cached = await LocalDatabase.instance.getCache(url);
      if (cached == null) rethrow;
      _offline = true;
      return cached;
    }
  }

  Future<LeagueData> load(String league) async {
    _offline = false;
    final now = DateTime.now();
    final start = now.month >= 7 ? now.year : now.year - 1;
    String two(int y) => (y % 100).toString().padLeft(2, '0');
    final history = <Match>[];
    for (var y = start - 2; y <= start; y++) {
      final body = await _fetch('$_base/mmz4281/${two(y)}${two(y + 1)}/$league.csv');
      history.addAll(parseCsv(body).where((m) => m.hg != null && m.ag != null));
    }
    history.sort((a, b) => a.date.compareTo(b.date));
    var fixtures = <Match>[];
    try {
      fixtures = parseCsv(await _fetch('$_base/fixtures.csv'), division: league);
    } on DioException {
      // Les cotes à venir sont facultatives.
    }
    return LeagueData(history, fixtures, _offline);
  }
}
