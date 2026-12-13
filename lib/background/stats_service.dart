import '../core/disk/book_store.dart';

/// 阅读统计：累计时长、阅读天数、章节数、连续天数。仅本地（用户决策：不做云备份）。
class StatsService {
  StatsService(this._store);

  final BookStore _store;

  int seconds = 0;
  int chapters = 0;
  int days = 0;
  String lastDay = '';
  int streak = 0;

  Future<void> load() async {
    final p = await _store.profile();
    final s = p?['stats'];
    if (s is Map) {
      seconds = (s['seconds'] as num?)?.toInt() ?? 0;
      chapters = (s['chapters'] as num?)?.toInt() ?? 0;
      days = (s['days'] as num?)?.toInt() ?? 0;
      lastDay = '${s['lastDay'] ?? ''}';
      streak = (s['streak'] as num?)?.toInt() ?? 0;
    }
  }

  Future<void> bumpRead({int seconds = 0, int chapters = 0}) async {
    this.seconds += seconds;
    this.chapters += chapters;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (today != lastDay) {
      days += 1;
      final y = DateTime.now().subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);
      streak = lastDay == y ? streak + 1 : 1;
      lastDay = today;
    }
    await _persist();
  }

  Future<void> _persist() async {
    final p = await _store.profile();
    final m = p == null ? <dynamic, dynamic>{} : Map<dynamic, dynamic>.from(p);
    m['stats'] = {
      'seconds': seconds,
      'chapters': chapters,
      'days': days,
      'lastDay': lastDay,
      'streak': streak,
    };
    await _store.saveProfile(m);
  }

  String get readable {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return h > 0 ? '$h 小时 $m 分' : '$m 分钟';
  }
}
