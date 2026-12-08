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
   Còn lại: Trí nhớ "tìm đồ vật ẩn" (lật thẻ, nhớ chuỗi màu, văn hóa Việt, ô ăn quan, cờ gánh
   đã làm ở mục 1b).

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
   Đã cài VieNeu-TTS trên máy này ở C:\VieNeu-TTS (prompt `cài phần để speak tiếng việt chuẩn trên
   máy này nữa`). Bật giọng: bấm đúp chay_giong_doc.bat ở thư mục gốc.

## 1b. Bản quyền hình, góc phụ huynh, văn hóa Việt, dân gian, trí nhớ

1. `m có thể chế hoặc thay toàn bộ ảnh trong folder bằng cách biến đổi để đỡ bị bản quyền ko`
   → `thì dựa vào tên, nội dung ảnh, m thay hoặc chế bằng các ảnh khác`
   Kết quả: bỏ toàn bộ ảnh và gói câu hỏi cắt từ sách BIP KIDS / 542 câu tư duy (vẫn còn trong
   lịch sử git). Thay bằng kho hình emoji Noto (Apache 2.0) và hình vẽ bằng code: tool/own/
   (library.py tải hình, build.py sinh gói own_*.json, van_hoa.py vẽ bánh chưng, đèn ông sao, mâm
   ngũ quả). Nguồn hình: data/content/images/own/NOTICE.txt. tool/lop1.py dùng kho hình mới.
2. `bổ sung cho t những phần này` (báo cáo phụ huynh, giới hạn giờ chơi, lộ trình lớp 1 GDPT 2018,
   văn hóa Việt, trò dân gian, trí nhớ). Kết quả:
   - Góc phụ huynh (lib/screens/parent_screen.dart, khóa bằng phép nhân): báo cáo tuần
     (lib/state/report.dart), lộ trình lớp 1 (lib/data/grade1.dart), giới hạn giờ chơi.
     Mở từ tab Hồ sơ hoặc cuối tab Khám phá.
   - Nhật ký chơi theo ngày trong AppState (thời gian, kết quả theo kỹ năng); hết giờ thì hiện màn
     nghỉ (lib/widgets/play_timer.dart).
   - Khám phá: Văn hóa Việt (Tết, Trung thu, Đi chợ: lib/activities/culture.dart), Trí nhớ (Lật thẻ,
     Nhớ chuỗi màu: memory_games.dart), Dân gian (Ô ăn quan, Cờ gánh, chơi với máy hoặc 2 người:
     folk_games.dart, luật trong folk_logic.dart). Trò Tết / Trung thu tự lên đầu vào đúng mùa.
   - Nội dung trang store: docs/STORE_LISTING.md.
3. `t muốn bổ sung thêm các tranh trong phần tô màu, tô chữ, bổ sung thêm các câu hỏi và một phần
   riêng là ôn thi vào lớp 1`, sau đó gửi thêm link tham khảo dạng bài (thedeweyschools, luyenthilop1,
   bmyc, kiddihub, PDF "272 bài ôn tập các dạng toán lớp 1") và `t muốn có một hệ thống các dạng, độ
   khó phục vụ phần luyện thi vào lớp 1`. Kết quả:
   - Tô màu: 22 tranh (thêm mèo, mặt trời, cây táo, thuyền buồm, gà con, quả táo, tàu hỏa, cầu
     vồng, ốc sên, cái ô, bánh chưng, heo, dưa hấu) trong lib/activities/coloring.dart.
   - Tô chữ: thêm bộ chữ hoa còn lại (B D Đ G K N P Q R X Y Ă Â Ê Ô Ơ Ư), chữ thường (29 chữ, đọc
     theo âm: bờ, cờ...), tô hình (vuông, tam giác, thoi, chữ nhật, sao, tim, trăng).
   - Tab mới "🎓 Ôn thi" (lib/screens/exam_screen.dart): 3 mức độ (Làm quen / Vững vàng / Thử
     thách), 10 đề cố định mỗi mức + đề ngẫu nhiên, mỗi đề 10 câu (4 Toán, 3 Tiếng Việt, 2 Tư duy,
     1 TN-XH), chấm điểm /10, xem câu sai, ôn lại câu sai; màn "Ôn theo dạng bài".
   - Hệ thống dạng bài: lib/data/exam.dart, danh sách `examTypes` (51 dạng, mỗi dạng có môn và mức
     độ). Chỉ học theo DẠNG của các trang tham khảo, câu chữ tự viết. Điểm lưu trong AppState
     (`examBest`), kết quả theo kỹ năng vào báo cáo phụ huynh.
   - Test: test/exam_test.dart, test/drawings_test.dart (mỗi vùng tô đều chạm được; xem ảnh bằng
     `$env:DRAWINGS_PNG='<thư mục>'`).
4. `phần tập tô nét t muốn bổ sung để tập tô tất cả các chữ cái`: thêm bộ "Bảng chữ hoa A→Y" và
   "Bảng chữ thường a→y" (đủ 29 chữ, đúng thứ tự sách lớp 1), "Tô dấu thanh" (sắc, huyền, hỏi, ngã,
   nặng), "Chữ F, J, W, Z" (hoa + thường). Mã trong lib/activities/tracing.dart.
5. `phần đề ôn thi vào lớp 1 cũng cần đọc câu hỏi như các phần khác vì bé chưa biết chữ`: màn làm đề
   có bạn đồng hành + bong bóng lời, nút loa và nút rùa (đọc chậm), tải trước giọng đọc của cả đề;
   đúng thì khen, sai thì đọc đáp án và lời giải thích.
6. `giờ khi chưa vào màn chơi t muốn hiển thị backgroud có các nhân vật cùng nhảy múa, và hát những bài
   hát mà trẻ em thích` + `đồng thời lưu số sao, tạo thêm vài nhân vật ẩn đằng sau mà chưa cho lộ ảnh,
   khi nào số sao đủ mức nào đó thì sẽ được các nhân vật mới`:
   - Màn "🎤 Sân khấu của bé" (lib/screens/stage_screen.dart): mở đầu khi vào app (nút "Vào học
     thôi!") và trong Khám phá. Các bạn đã gặp nhảy múa, miệng hát theo nhạc, lời chạy kiểu karaoke.
   - 5 bài (assets/songs/songs.json): giai điệu dân gian quốc tế đã hết bản quyền + 1 bài tự sáng
     tác, lời tiếng Việt tự viết. Âm thanh: `python tool/gen_songs.py` (cần ffmpeg), "dàn đồng ca"
     tổng hợp hát theo nguyên âm của từng chữ.
   - 6 nhân vật ẩn (lib/widgets/buddy.dart, `unlock`): Heo 15⭐, Ếch 40⭐, Gấu Trúc 80⭐, Cánh Cụt 130⭐,
     Kỳ Lân 200⭐, Rồng Nhí 300⭐. Chưa đủ sao chỉ thấy bóng đen + dấu "?". Đủ sao: hộp "Bạn mới!" một
     lần (AppState `metBuddies`), chọn được làm bạn đồng hành. Test: test/stage_test.dart.
7. `sao nhiều màn, ví dụ Mê Cung mãi ko vào màn chơi`: màn mở rèm bị kẹt khi chạm (lib/widgets/cartoon.dart
   `_skip` dùng `forward(from:)`). Chạm trò đang khóa thì bé được nghe nhắc và màn hình cuộn tới trò
   đang sáng. Phụ huynh có công tắc "Mở tất cả trò chơi". Test: test/intro_test.dart.
8. `những câu hỏi Mê cung t muốn bổ sung nhiều và những câu khó hơn nữa … đưa nhiều đối tượng về đích`:
   lib/data/maze.dart: mê cung hành lang 3×3→8×8 có ngõ cụt (`corridorMaze`), mê cung nhiều bạn
   (`multiMaze`, MultiPathQuestion): kéo từng bạn về đích của mình, đường không được cắt nhau.
   Dạng bài và độ khó tăng theo tuổi (`mazeFor`). Dùng ở L2_G07 và L9_G14. Kéo bằng ngón tay được
   (lib/widgets/questions/multi_path_view.dart, path_view.dart). Không thêm trò mới vào bản đồ vì
   tiến độ tính theo thứ tự trò. Test: test/maze_test.dart.
9. `tham khảo và bổ sung các game trong page này https://bmyc.vn/de-toan-cho-tre-2-tuoi/`: chỉ lấy ý
   tưởng, nội dung tự viết. Khám phá có thêm chủ đề "🧸 Cho bé nhỏ 2–3 tuổi" với "Toán giác quan"
   (lib/activities/toddler.dart): đĩa nào NHIỀU/ÍT hơn, đếm 1–3, nhận biết cảm xúc, xếp tháp to→nhỏ,
   cùng các trò dễ sẵn có (ghép cặp, bóng, to nhỏ, màu sắc). Test: test/toddler_test.dart.
10. `mấy game phép cộng trừ thì sao, ví dụ bên trai 2 hình + với bên phải 3 hình` + `ngoài cộng ra thì
    trừ hoặc so sánh chứ`: Khám phá → "➕ Toán & tư duy bằng hình" → "Cộng, trừ, so sánh bằng hình"
    (lib/activities/picture_math.dart), 3 mức đến 5 / 10 / 20, gợi ý theo tuổi. Dạng: gộp hai nhóm,
    bớt đi còn mấy, chọn phép tính đúng với tranh, chọn tranh đúng với phép tính, hộp quà che một
    nhóm, bên nào nhiều/ít hơn, kéo dấu >, <, = giữa hai nhóm hoặc giữa phép tính và số.
    Test: test/picture_math_test.dart.
11. `tham khảo và bổ sung vào các dạng câu hỏi phù hợp với lứa tuổi đang để ở trong sách 542 câu tư duy`:
    chỉ lấy dạng câu hỏi (ảnh sách đã bỏ vì bản quyền, xem mục 1b), hình tự làm bằng emoji và vẽ
    bằng code. "🧩 Câu đố tư duy" (lib/activities/thinking.dart): ma trận 3×3 (bé 3–5 tuổi đổi một
    thứ, từ 5 tuổi đổi cả màu và hình hoặc loại và cỡ), tương tự (gà → trứng thì bò → ?), dãy đồng
    hồ, bạn nhỏ đi qua các ô, tìm hình khác trong đám đông (b/d, 6/9, 🐟/🐠…). Các dạng khác trong
    sách đã có sẵn: Sudoku hình, ma trận 2×2, đếm khối, cân bằng, mật mã hình, quy luật xoay, ghép
    đối xứng, hình chồng chéo. Test: test/thinking_test.dart, test/new_activities_render_test.dart.
12. `xem các file trong folder Tailieu còn sách nào có dạng câu hỏi mà chưa cho vào app ko, nếu dính bản
    quyền thì tự chế ảnh hoặc tạo ảnh bằng code`: rà "Các dạng tư duy" (ảnh), IQ/logic, Nhận biết,
    Phương hướng, Tìm kiếm, Kumon. Dạng còn thiếu được làm lại bằng emoji và hình vẽ code
    (lib/activities/observe.dart, token mới `dots:` lưới chấm và `quad:` ô 4 màu trong glyph.dart):
    - "👀 Quan sát & định hướng": trái – phải (kể cả bước 2 ô), chạm các hình quay cùng hướng với
      mẫu, hình xoay giống mẫu, bảng mật mã hình ↔ số, chép hình trên lưới chấm và hình soi gương,
      ô màu giống hệt mẫu, xếp từ nhỏ đến to.
    - "👂 Năm giác quan, ngày và đêm" (chủ đề bé nhỏ): bộ phận nào để nghe, ngửi, nếm…, nối bộ
      phận với việc làm, xếp hình vào ban ngày / ban đêm.
    Các dạng khác trong thư mục đã có trong app (quy luật, tìm bóng, nối, tìm kiếm, đếm, mê cung,
    Sudoku, cảm xúc, đồng hồ, môi trường sống, lông da con vật…). Bỏ qua dạng cần kéo cắt, gấp
    giấy, bóc dán thật. Test: test/observe_test.dart.

## 2. Nhân vật hoạt hình

```
về mặt data game thì ok rồi, nhưng t muốn game của t giống bộ phim hoạt hình, có các nhân vật,
ví dụ khi vào 1 câu hỏi nhân vật sẽ nhảy nhót vui nhộn và animation nói đọc câu hỏi các thứ
để thu hút trẻ em
```

Kết quả: lib/widgets/buddy.dart (5 nhân vật vẽ bằng code: Cú Bông, Mèo Mướp, Thỏ Hồng, Gấu Mật,
Khủng long Bin), bong bóng lời thoại trong màn chơi, ăn mừng khi đúng, buồn khi sai, chọn nhân vật
trong Hồ sơ. Audio.speaking cho biết lúc nào giọng đọc đang phát để nhân vật mấp máy miệng.

## 2b. Hoạt hình, chuyển cảnh và nhạc

```
phần chuyển cảnh hoặc bố cục, t muốn giao diện sinh động hơn, giống kiểu cho bé đang xem một phim
hoạt hình vậy, có thể chế hoặc tạo những bài nhạc ngắn để thu hút trẻ
tham khảo những game, web lớn cùng mảng này
```

Kết quả: khung cảnh hoạt hình động lib/widgets/scene.dart (đồng cỏ, biển, hoàng hôn, đêm sao;
chạm mặt trời/mây/cá thì chúng phản ứng); lib/widgets/cartoon.dart: chuyển trang kiểu "ống kính"
mở từ chỗ bé chạm, màn mở đầu "🎬 Cấp 3 · Tập 4" với rèm sân khấu, pháo giấy khi đúng.
Nhạc tự sáng tác bằng code: tool/gen_music.py → assets/music/home.wav, lesson.wav và các đoạn
nhạc ngắn trong assets/sfx (intro, correct 1-3, combo, complete, whoosh, pop, boing, chest).
Nhạc nền tự nhỏ lại khi nhân vật đọc câu hỏi; công tắc "🎶 Nhạc nền" ở Hồ sơ.

## 2c. Tự chấm, không cần nút

```
t ko muốn bé phải ấn nút kiểm tra khi trả lời xog, t muốn app từ check rồi ví dụ trả lời đúng thì sẽ
hiển thị sao trong 3s rồi trả lời câu tiếp theo, trả lời sai thì cho bé trả lời lại nhưng sẽ trừ sao
ở cả các trò khác cũng vậy, t ko muốn bé phải nhấn nút vì bé sẽ ko biết chữ, cơ chế auto nào đó
```

Kết quả: lib/screens/lesson_screen.dart tự chấm khi câu trả lời xong (QuestionViewState.complete /
settle trong lib/widgets/questions/base.dart). Đúng: thẻ sao lớn 3 giây rồi tự sang câu sau. Sai: lắc
"không-không", "Thử lại nhé", mất 1 sao (tối thiểu 1); sai 3 lần thì hiện đáp án, câu quay lại cuối bài.
Tô màu tự chúc mừng khi tô kín; các nút trong trò chơi là hình (✅ 🔄 🏠 👉), không phải chữ.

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
- Công cụ Python sinh câu hỏi (tool/own/*.py, tool/lop1.py) cần venv có Pillow, numpy:
  `python -m venv .venv-tools` rồi `.venv-tools/Scripts/pip install pillow numpy opencv-python`.
- Phải commit và push lên git thì ở nhà mới có code mới nhất.
