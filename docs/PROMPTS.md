# Các prompt đã dùng cho dự án KidGame

Dán lại vào Claude Code (mở trong thư mục dự án) để làm tiếp hoặc làm lại.

## 1. Prompt gần nhất — nhân vật hoạt hình

```
về mặt data game thì ok rồi, nhưng t muốn game của t giống bộ phim hoạt hình, có các nhân vật,
ví dụ khi vào 1 câu hỏi nhân vật sẽ nhảy nhót vui nhộn và animation nói đọc câu hỏi các thứ
để thu hút trẻ em
```

Kết quả: lib/widgets/buddy.dart (5 nhân vật vẽ bằng code: Cú Bông, Mèo Mướp, Thỏ Hồng, Gấu Mật,
Khủng long Bin), bong bóng lời thoại trong màn chơi, ăn mừng khi đúng, buồn khi sai, chọn nhân vật
trong Hồ sơ. Audio.speaking cho biết lúc nào giọng đọc đang phát để nhân vật mấp máy miệng.

## 2. Các prompt trước (theo thứ tự)

1. Làm app Flutter học kiểu Duolingo cho bé từ `data/120_logic_language_games_3_6yo_v2.json`.
2. Thêm câu hỏi từ sách BIP KIDS "càng nhiều càng tốt", sửa ảnh, thêm đủ các dạng trò chơi.
3. Chọn tuổi của bé (4 nhóm tuổi), gắn nhãn loại câu hỏi, menu "Chơi theo loại", bỏ giới hạn 120 trò.
4. ```
   t thấy đang thiếu các dạng câu hỏi khác, trong folder data/TaiLIeu có rất nhiều sách
   ví dụ đouku, tìm kiếm điểm khác biệt, sắp xếp theo mẫu, màu sắc hình khối chưa có
   ```
5. ```
   có thể cho bé từ tiền tiểu học đến 7 tuổi, xem các dang công hỏi trong folder
   MIỄN PHÍ TẢI 200+ CUỐN WORKBOOK CHO TRẺ MẪU GIÁO LỚN VÀ TIỂU HỌC và bổ sung các dạng, các câu hỏi
   ```

## 3. Gợi ý prompt để làm tiếp

```
Đọc docs/PROMPTS.md để biết dự án đã làm gì. Nhân vật hoạt hình ở lib/widgets/buddy.dart.
Hãy [thêm nhân vật mới / thêm trang phục cho nhân vật / cho nhân vật xuất hiện ở màn chọn tuổi /
cho nhân vật nói câu động viên khi bé sai 2 lần liền ...].
```

## Lưu ý khi chạy ở máy khác

- Flutter: `flutter pub get` rồi `flutter run -d chrome --no-web-resources-cdn`.
- Công cụ Python sinh câu hỏi (tool/lop1.py, tool/bip/*.py) cần venv có Pillow, numpy, opencv:
  `python -m venv .venv-tools` rồi `.venv-tools/Scripts/pip install pillow numpy opencv-python`.
- Phải commit và push lên git thì ở nhà mới có code mới nhất.
