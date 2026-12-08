import '../data/grade1.dart';
import '../data/kinds.dart';
import 'app_state.dart';

/// One skill in the report: questions asked and answered right on the
/// first try.
class SkillStat {
  const SkillStat(this.id, this.right, this.total);
  final String id;
  final int right;
  final int total;

  double get rate => total == 0 ? 0 : right / total;
  int get percent => (rate * 100).round();
  String get name => QuestionKind.skillName(id)?.$1 ?? id;
  String get icon => QuestionKind.skillName(id)?.$2 ?? '⭐';
}

/// Weekly report for parents: the last 7 days against the 7 before.
class WeeklyReport {
  WeeklyReport(AppState s, [DateTime? now]) {
    final all = s.lastDays(14, now);
    prev = all.sublist(0, 7);
    week = all.sublist(7);
    final sk = <String, (int, int)>{};
    for (final (_, d) in week) {
      for (final e in d.skills.entries) {
        final (r, t) = sk[e.key] ?? (0, 0);
        sk[e.key] = (r + e.value.$1, t + e.value.$2);
      }
    }
    skills = [for (final e in sk.entries) SkillStat(e.key, e.value.$1, e.value.$2)]..sort((a, b) => b.total - a.total);
    final total = <String, (int, int)>{};
    for (final (_, d) in s.lastDays(AppState.logDays, now)) {
      for (final e in d.skills.entries) {
        final (r, t) = total[e.key] ?? (0, 0);
        total[e.key] = (r + e.value.$1, t + e.value.$2);
      }
    }
    allTime = {for (final e in total.entries) e.key: SkillStat(e.key, e.value.$1, e.value.$2)};
    focus = s.focusKinds;
    name = s.callName;
  }

  /// A skill needs this many questions before the report judges it.
  static const minQuestions = 5;

  late final List<(String, DayLog)> week;
  late final List<(String, DayLog)> prev;
  late final List<SkillStat> skills;
  late final Map<String, SkillStat> allTime;
  late final Set<String> focus;
  late final String name;

  int _sum(List<(String, DayLog)> days, int Function(DayLog) f) => days.fold(0, (a, d) => a + f(d.$2));

  int get minutes => (_sum(week, (d) => d.seconds) / 60).round();
  int get prevMinutes => (_sum(prev, (d) => d.seconds) / 60).round();
  int get lessons => _sum(week, (d) => d.lessons);
  int get prevLessons => _sum(prev, (d) => d.lessons);
  int get activeDays => week.where((d) => d.$2.seconds >= 60 || d.$2.lessons > 0).length;
  int get asked => skills.fold(0, (a, k) => a + k.total);
  int get right => skills.fold(0, (a, k) => a + k.right);
  int get percent => asked == 0 ? 0 : (right * 100 / asked).round();

  bool get empty => asked == 0 && lessons == 0 && minutes == 0;

  /// Best skills: enough questions and at least 80% right first time.
  List<SkillStat> get strengths =>
      ([for (final k in skills) if (k.total >= minQuestions && k.rate >= 0.8) k]..sort((a, b) => b.rate.compareTo(a.rate)))
          .take(3)
          .toList();

  /// Skills to practise: enough questions and under 70% right first time.
  List<SkillStat> get weaknesses =>
      ([for (final k in skills) if (k.total >= minQuestions && k.rate < 0.7) k]..sort((a, b) => a.rate.compareTo(b.rate)))
          .take(3)
          .toList();

  /// Skills the parent chose in the welcome steps but the child did not try this week.
  List<String> get untriedFocus => [
        for (final id in focus)
          if (!skills.any((k) => k.id == id && k.total > 0)) id,
      ];

  /// Skill ids to practise next, most useful first.
  List<String> get suggestions => [
        for (final k in weaknesses) k.id,
        for (final id in untriedFocus)
          if (!weaknesses.any((k) => k.id == id)) id,
      ].take(3).toList();

  /// Progress on a grade 1 goal: all questions of its skills in the log.
  SkillStat goalProgress(Grade1Goal g) {
    var r = 0, t = 0;
    for (final id in g.skills) {
      r += allTime[id]?.right ?? 0;
      t += allTime[id]?.total ?? 0;
    }
    return SkillStat(g.goal, r, t);
  }

  static String tipFor(String skill) => _tips[skill] ?? 'Chơi cùng bé vài lượt ngắn, hỏi bé vì sao chọn đáp án đó.';

  static const _tips = {
    'dem': 'Đếm đồ vật thật cùng bé: số bát trên bàn, số bậc cầu thang, chỉ tay vào từng thứ khi đếm.',
    'tinh_toan': 'Dùng que tính, hạt đậu: thêm vào là cộng, bớt đi là trừ. Nhẩm cùng bé khi đi chợ.',
    'so_sanh': 'Cho bé so hai đồ vật thật: cái nào dài hơn, nặng hơn, nhiều hơn.',
    'mau_hinh': 'Đi dạo tìm hình tròn, hình vuông quanh nhà; gọi tên màu của đồ vật.',
    'khong_gian': 'Chơi "trốn tìm đồ vật": giấu dưới gối, sau rèm, bên trái tủ rồi tả cho bé tìm.',
    'thoi_gian': 'Treo lịch và đồng hồ kim ở chỗ bé thấy; hỏi "Bây giờ là mấy giờ?" vào giờ chẵn.',
    'chu_so': 'Đọc to biển hiệu, nhãn hộp cùng bé; tìm chữ cái đầu tên của bé.',
    'danh_van': 'Đọc truyện tranh ngắn, chỉ tay theo chữ; tách tiếng: "mèo" là m – eo – mèo.',
    'cau': 'Kể lại một việc trong ngày theo thứ tự: trước tiên, sau đó, cuối cùng.',
    'nghe_goi_ten': 'Chơi "Mẹ nói, con chạm": mẹ gọi tên đồ vật, bé chạy tới chạm vào.',
    'tu_nhien': 'Cùng bé tưới cây, quan sát con vật; hỏi trời hôm nay nên mặc gì.',
    'quy_luat': 'Xếp dãy hạt, cúc áo theo quy luật (đỏ – xanh – đỏ…) rồi để bé xếp tiếp.',
    'suy_luan': 'Đố vui khi đi đường, khuyến khích bé nói ra cách nghĩ.',
    'tri_nho': 'Chơi "Cái gì biến mất?": bày 4–5 đồ vật, cất đi một cái để bé đoán.',
    'quan_sat': 'Tìm điểm khác nhau giữa hai bức tranh trong sách, hay hai đồ vật giống nhau.',
    'tim_bong': 'Chiếu đèn pin lên đồ chơi để bé xem bóng và đoán đồ vật.',
    'ghep_hinh': 'Cắt một tấm thiệp cũ thành 3–4 mảnh để bé ghép lại.',
    'phan_loai': 'Nhờ bé cất đồ: quần áo một chỗ, đồ chơi một chỗ, sách một chỗ.',
    'me_cung': 'Vẽ đường đi đơn giản trên giấy cho bé dùng bút tô theo.',
    'sudoku': 'Xếp 3 đồ vật khác nhau thành hàng, đố bé xếp sao cho không hàng nào trùng.',
    'van_hoa': 'Kể cho bé nghe về Tết, Trung thu; cho bé phụ bày mâm ngũ quả, làm đèn lồng.',
    'dan_gian': 'Chơi ô ăn quan, cờ gánh với bé trên giấy, dùng sỏi hay hạt nhãn làm quân.',
  };

  /// Plain text to send to the other parent (Zalo, Messenger...).
  String shareText() {
    final b = StringBuffer('📊 Báo cáo tuần của $name (Bé Thông Minh)\n');
    b.writeln('⏱️ Thời gian chơi: $minutes phút, $activeDays/7 ngày');
    b.writeln('🎮 Bài đã chơi: $lessons');
    if (asked > 0) b.writeln('✅ Trả lời đúng ngay lần đầu: $right/$asked câu ($percent%)');
    if (strengths.isNotEmpty) {
      b.writeln('🌟 Làm tốt: ${strengths.map((k) => '${k.name} (${k.percent}%)').join(', ')}');
    }
    if (weaknesses.isNotEmpty) {
      b.writeln('💪 Cần luyện thêm: ${weaknesses.map((k) => '${k.name} (${k.percent}%)').join(', ')}');
    }
    for (final id in suggestions) {
      b.writeln('👉 ${QuestionKind.skillName(id)?.$1 ?? id}: ${tipFor(id)}');
    }
    return b.toString().trimRight();
  }
}
