# Các prompt đã dùng cho dự án KidGame

Dán lại vào Claude Code (mở trong thư mục dự án) để làm tiếp hoặc làm lại.

## 1. Đợt gần nhất: giọng đọc, màn chào, Khám phá

Các prompt theo thứ tự, kèm kết quả:

1. `m ko có âm thanh chuẩn tiếng việt đc à` → `có cái nào miễn phí ko tốn phí` → `xử lý tiếp đi`
   Kết quả: giọng Piper "vais1000" offline (lib/services/piper/), tải 63MB ở tab Hồ sơ; máy chủ
   giọng miễn phí cho bản web (server/, xem server/README.md).
2. `game đang tts tiếng việt nhưng đang ko chuẩn tiếng việt` / `t chạy app trên chrome`
   Kết quả: không để giọng tiếng Anh đọc chữ Việt; chọn giọng tốt nhất của trình duyệt (Edge
   "Natural"); bản web chạy ở localhost tự dùng máy chủ giọng ở cổng 8080.
3. Lỗi tải font/CanvasKit từ Google CDN → đóng gói font Nunito, emoji (tool/subset_emoji.py) và
   CanvasKit trong app.
4. ```
   t muốn làm các trò chơi và các tùy chọn khi mới vào app, ví dụ cho phụ huynh chọn lứa tuổi,
   chọn giới tính bé, từ đó sẽ có những trò chơi, câu hỏi phù hợp
   ```
   Kết quả: màn chào lib/screens/onboarding_screen.dart (tên, giới tính chỉ dùng cho ảnh đại
   diện, tuổi, sở thích, kỹ năng muốn rèn, ngôn ngữ & giọng). Sở thích làm hình bé thích xuất hiện
   nhiều hơn trong câu hỏi (lib/data/profile.dart, G.pick/G.sample); tên bé xuất hiện trong câu
   đố; tab Luyện tập có "Gợi ý cho bé".
5. ```
   t muốn tham khảo thêm các trò chơi và xây giao diện web,app dạng này https://churrokids.com/en/
   tham khảo cả các game các mục trong web này nữa https://trehocvui.com/, t muốn ưu tiên làm bản web trước
   ```
   Chọn: làm cả 4 nhóm trò (Sáng tạo; Trí nhớ & phản xạ; Văn hóa Việt theo mùa; Trò chơi dân gian
   2 người) và thêm tab "Khám phá". Chỉ lấy ý tưởng thể loại và bố cục, hình và nhân vật là của app.
   Đã làm: tab Khám phá (lib/screens/explore_screen.dart, menu bên trái khi màn hình rộng),
   lib/activities/: tô màu (coloring.dart), tập tô nét / chữ số / chữ cái (tracing.dart).
   Còn lại: Trí nhớ (lật thẻ, nhớ chuỗi màu, tìm đồ vật ẩn), Văn hóa Việt (Tết, Trung thu, đi chợ),
   dân gian 2 người (ô ăn quan, cờ gánh).

6. `có giọng đọc nào cute hơn không` → công tắc "Giọng bé con" (nâng cao độ giọng).
7. ```
   giọng đọc vẫn hơi bị google, có giọng đọc nào khác hoặc có api AI nào hỗ trọ đọc chuẩn tiếng Anh, tiếng Việt hơn ko
   t cần nói offline được / có offline Microsoft thì tốt
   t sẽ cài máy chủ, web FrontEnd load về đc ko ? vì sau sẽ làm cả app di động nữa
   ```
   Chọn: VieNeu-TTS (giọng Việt + Anh tự nhiên, offline, Apache 2.0) chạy trên máy tính trong nhà.
   Máy chủ server/bin/server.dart giờ vừa đọc giọng (VieNeu, dự phòng Piper) vừa phục vụ bản web
   cho mọi thiết bị trong Wi-Fi. App di động nhập địa chỉ máy chủ ở tab Hồ sơ. Xem server/README.md.
8. ```
   nếu web nặng, thì có thể hiệu chỉnh tách bớt về phía server ví dụ các chặng sẽ load data 1 lần,
   server thì có thể dùng dart, fastAPI hoặc nodejs tùy m
   ```
   Kết quả: lúc mở app chỉ tải mục lục data/content/index.json (28 KB, thay vì 2,7 MB câu hỏi);
   câu hỏi của mỗi trò được tải một lần khi bé mở trò đó (ContentPack.ensure, loadGames/loadKind
   trong lib/data/kinds.dart), từ chính máy chủ đang phục vụ web. Ảnh vốn đã tải theo nhu cầu.
   Sau khi thêm/sửa file câu hỏi phải tạo lại mục lục:
   `$env:UPDATE_INDEX='1'; flutter test test/content_index_test.dart` (PowerShell).

9. ```
   có cách nào m load tất cả các text có thể rồi tạo những file tiếng chuẩn trước ko
   t có thể bung server lên Aws để ở đâu cũng dùng đc ko / t muốn build hệ thống trên Ec2
   ```
   Kết quả: bộ giọng đọc sẵn. test/voice_texts_test.dart liệt kê mọi câu app đọc (~7.000 Việt,
   ~5.000 Anh); `dart run bin/server.dart prerender` đọc trước bằng VieNeu thành mp3 (voice_pack/);
   app dùng file có sẵn trước tiên, tải theo bài và giữ trên điện thoại (lib/services/voice_pack.dart).
   Triển khai EC2: deploy/ec2/ (upload.ps1, setup.sh, README.md): VieNeu + máy chủ + Caddy HTTPS,
   giới hạn /tts 60 câu mới/phút mỗi người.
   Lưu ý: mạng công ty chặn PyPI và Hugging Face nên không cài được VieNeu trên máy này.

## 2. Nhân vật hoạt hình

```
về mặt data game thì ok rồi, nhưng t muốn game của t giống bộ phim hoạt hình, có các nhân vật,
ví dụ khi vào 1 câu hỏi nhân vật sẽ nhảy nhót vui nhộn và animation nói đọc câu hỏi các thứ
để thu hút trẻ em
```

Kết quả: lib/widgets/buddy.dart (5 nhân vật vẽ bằng code: Cú Bông, Mèo Mướp, Thỏ Hồng, Gấu Mật,
Khủng long Bin), bong bóng lời thoại trong màn chơi, ăn mừng khi đúng, buồn khi sai, chọn nhân vật
trong Hồ sơ. Audio.speaking cho biết lúc nào giọng đọc đang phát để nhân vật mấp máy miệng.

## 3. Các prompt trước (theo thứ tự)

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

## 4. Gợi ý prompt để làm tiếp

```
Đọc docs/PROMPTS.md để biết dự án đã làm gì. Làm tiếp các trò còn lại ở mục 1.5
(Trí nhớ, Văn hóa Việt, dân gian 2 người) trong lib/activities/ và đưa vào tab Khám phá.
```

```
Đọc docs/PROMPTS.md. Lấy thêm câu hỏi từ sách trong data/Tailieu bằng tool/bip/extract.py,
càng nhiều càng tốt, ưu tiên các cuốn chưa có câu nào: Nối, Trí nhớ, Sudoku, Tìm điểm khác biệt,
Mê cung, Kumon, Nhận biết, Ghép hình, Tìm kiếm, Phương hướng, IQ.
```

```
Đọc docs/PROMPTS.md. Nhân vật hoạt hình ở lib/widgets/buddy.dart.
Hãy [thêm nhân vật mới / thêm trang phục cho nhân vật / cho nhân vật nói câu động viên khi bé
sai 2 lần liền ...].
```

Số câu hỏi từ sách hiện có (data/content/packs + questions): khoảng 6.270, chủ yếu từ lop1 (2.345),
BIP Trò chơi cho bé (1.857), BIP Màu sắc (1.305), Tìm bóng (471), Quy luật (232).

## Lưu ý khi chạy ở máy khác

- Flutter: `flutter pub get` rồi `flutter run -d chrome --no-web-resources-cdn`.
- Giọng tiếng Việt trên Chrome: chạy `cd server` rồi `dart run bin/server.dart` trước khi mở app.
- Thêm emoji mới vào app thì chạy lại `python tool/subset_emoji.py ...` (xem đầu file).
- Công cụ Python sinh câu hỏi (tool/lop1.py, tool/bip/*.py) cần venv có Pillow, numpy, opencv:
  `python -m venv .venv-tools` rồi `.venv-tools/Scripts/pip install pillow numpy opencv-python`.
- Phải commit và push lên git thì ở nhà mới có code mới nhất.
