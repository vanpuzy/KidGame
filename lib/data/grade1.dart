/// "Chuẩn bị vào lớp 1": what each part of the app trains, next to the
/// requirements (yêu cầu cần đạt) of grade 1 in the Vietnamese general
/// education programme 2018 (Chương trình giáo dục phổ thông 2018, ban hành
/// kèm Thông tư 32/2018/TT-BGDĐT): Toán, Tiếng Việt, Tự nhiên và Xã hội,
/// Đạo đức.
///
/// The goals are summarised in plain words for parents; they are not the
/// official text. Have a teacher check them before quoting them anywhere.
class Grade1Goal {
  const Grade1Goal(this.subject, this.strand, this.goal, this.skills);

  /// Môn học: Toán, Tiếng Việt...
  final String subject;

  /// Mạch nội dung, e.g. "Số và phép tính".
  final String strand;

  /// What the child should be able to do (short, for parents).
  final String goal;

  /// Skill ids (QuestionKind ids) in the app that train it.
  final List<String> skills;
}

const grade1Source = 'Chương trình GDPT 2018 (Thông tư 32/2018/TT-BGDĐT), yêu cầu cần đạt lớp 1';

const subjectIcons = {'Toán': '🔢', 'Tiếng Việt': '📖', 'Tự nhiên và Xã hội': '🌿', 'Đạo đức': '💛'};

const grade1Goals = [
  Grade1Goal('Toán', 'Số và phép tính', 'Đếm, đọc, viết, so sánh và xếp thứ tự các số trong phạm vi 100',
      ['dem', 'so_sanh', 'chu_so']),
  Grade1Goal('Toán', 'Số và phép tính', 'Cộng, trừ (không nhớ) trong phạm vi 100; tính nhẩm; giải bài toán có lời văn',
      ['tinh_toan']),
  Grade1Goal('Toán', 'Hình học và Đo lường', 'Nhận dạng hình vuông, hình tròn, hình tam giác, hình chữ nhật, khối lập phương, khối hộp chữ nhật; ghép hình',
      ['mau_hinh', 'ghep_hinh']),
  Grade1Goal('Toán', 'Hình học và Đo lường', 'Nhận biết vị trí, định hướng: trên – dưới, phải – trái, trước – sau, ở giữa',
      ['khong_gian', 'me_cung']),
  Grade1Goal('Toán', 'Hình học và Đo lường', 'So sánh dài – ngắn, đo độ dài; xem giờ đúng; xem lịch (các ngày trong tuần)',
      ['so_sanh', 'thoi_gian']),
  Grade1Goal('Tiếng Việt', 'Đọc', 'Nhận biết chữ cái; đọc đúng âm, vần, tiếng, từ', ['chu_so', 'danh_van']),
  Grade1Goal('Tiếng Việt', 'Đọc – Viết', 'Hiểu từ và câu đơn giản; dùng dấu câu; sắp xếp từ thành câu, sự việc theo thứ tự',
      ['cau']),
  Grade1Goal('Tiếng Việt', 'Nói và nghe', 'Nghe hiểu lời nói, gọi đúng tên sự vật', ['nghe_goi_ten']),
  Grade1Goal('Tự nhiên và Xã hội', 'Thực vật và động vật', 'Nhận biết cây, con vật quanh mình; các bộ phận của cây; vật sống – vật không sống',
      ['tu_nhien', 'phan_loai']),
  Grade1Goal('Tự nhiên và Xã hội', 'Gia đình, Trái Đất và bầu trời', 'Đồ dùng trong nhà; thời tiết và cách ăn mặc phù hợp',
      ['tu_nhien']),
  Grade1Goal('Đạo đức', 'Cảm xúc và ứng xử', 'Nhận biết cảm xúc, biết cảm ơn, xin lỗi, giúp đỡ bạn', ['tu_nhien']),
];

/// Thinking skills the app trains on top of the programme (năng lực chung:
/// tư duy, giải quyết vấn đề).
const thinkingSkills = ['quy_luat', 'suy_luan', 'sudoku', 'tri_nho', 'quan_sat', 'tim_bong', 'khac_biet', 'theo_mau'];
