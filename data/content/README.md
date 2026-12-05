# Nội dung câu hỏi có thể chỉnh sửa

Folder này giúp bạn đổi hình ảnh, tên gọi và tự viết câu hỏi cho 120 trò chơi mà **không cần sửa code**. Sửa xong, bạn tắt app rồi chạy lại (hoặc bấm `R` trong terminal đang chạy `flutter run`).

```
data/content/
├── media.json          Tên và ảnh thay thế cho từng hình (emoji) trong app
├── questions/          Mỗi trò chơi một file: L1_G01.json … L12_G10.json
│   └── _mau.json       File mẫu đủ mọi dạng câu hỏi (app bỏ qua file bắt đầu bằng _)
├── images/             Ảnh của bạn (.png, .jpg, .webp, .gif)
└── videos/             Video của bạn (.mp4)
```

Mặc định mọi game vẫn tự sinh câu hỏi như cũ. Chỉ khi bạn sửa file thì app mới dùng nội dung của bạn.

---

## 1. Đổi hình ảnh: `media.json`

Mỗi mục trong `items` là một hình đang dùng trong game:

```json
"🐄": { "vi": "bò sữa", "en": "dairy cow", "image": "images/bo_sua.png" }
```

| Trường  | Ý nghĩa |
|---------|---------|
| `vi`, `en` | Tên dùng trong câu hỏi và khi đọc to. Để trống `""` thì giữ tên có sẵn. |
| `image` | Ảnh thay cho emoji ở **mọi** trò chơi (kể cả bóng đen, nửa hình, phóng to). Để trống `""` thì vẫn dùng emoji. |

Bạn cũng thêm được mục mới với tên riêng, rồi dùng tên đó làm đáp án trong câu hỏi:

```json
"bo_sua": { "vi": "bò sữa", "en": "dairy cow", "image": "images/bo_sua.png" }
```

Mẹo: ảnh nên vuông, nền trong suốt (PNG), cỡ khoảng 256×256.

---

## 2. Viết câu hỏi riêng: `questions/<mã game>.json`

```json
{
  "_thong_tin": { "...": "chỉ để tham khảo" },
  "code": "L1_G01",
  "mode": "mix",
  "count": 5,
  "questions": [ ... ]
}
```

| Trường | Ý nghĩa |
|--------|---------|
| `mode` | `generated`: chỉ dùng câu hỏi app tự sinh (mặc định).<br>`mix`: câu của bạn trước, thiếu thì app sinh thêm cho đủ.<br>`custom`: chỉ dùng câu của bạn. |
| `count` | (không bắt buộc) Số câu mỗi lượt chơi. |
| `questions` | Danh sách câu hỏi, xem các dạng ở dưới. |

Trường dùng chung cho mọi câu hỏi:

| Trường | Ý nghĩa |
|--------|---------|
| `type` | Dạng câu hỏi (bảng dưới). Bỏ trống = `choice`. |
| `prompt` | Câu hỏi hiện trên màn hình (bắt buộc). |
| `speech` | Câu đọc to, nếu muốn khác `prompt`. |
| `explain` | Lời giải thích khi bé trả lời. |
| `image` | Ảnh minh họa phía trên, vd. `"images/bo.png"` hoặc link `https://...` |
| `video` | Video minh họa, vd. `"videos/bai1.mp4"`. Bé chạm vào để phát/dừng. |
| `picture` | Hình minh họa bằng emoji/chữ, vd. `"🐟"` (dùng khi không có `image`/`video`). |
| `lang` | `vi` (mặc định), `en`, hoặc `all`: câu hỏi hiện ở ngôn ngữ nào. |
| `shuffle` | `false` để giữ nguyên thứ tự đáp án (mặc định: xáo trộn). |
| `do_kho` | Độ khó `1` (dễ), `2` (vừa), `3` (khó). App chọn câu hợp tuổi bé: 3–4 tuổi lấy câu 1; 4–5 tuổi câu 1–2; từ 5 tuổi câu 2–3. Không ghi = mọi tuổi. |
| `loai` | Loại câu hỏi cho menu **Chơi theo loại** (vd `tim_bong`, `me_cung`, `dem`… xem `lib/data/kinds.dart`). Không ghi = loại của trò chứa câu. |

`image`, `video`, `picture` dùng được với `choice`, `truefalse`, `fill`, `arrange`, `select`.

Trong đáp án (`options`, `pairs`, `cells`…), mỗi mục có thể là:
- emoji: `"🍎"` (tự đổi sang ảnh nếu `media.json` có ảnh)
- chữ: `"con mèo"`
- ảnh trực tiếp: `"img:images/meo.png"`
- tên riêng trong `media.json`: `"bo_sua"`

### Các dạng câu hỏi

| `type` | Bé làm gì | Trường riêng |
|--------|-----------|--------------|
| `choice` | Chọn 1 đáp án | `options` (≥2), `answer` (số thứ tự từ 0, hoặc chính đáp án), `grid` (true = ô hình lớn) |
| `truefalse` | Chọn Đúng / Sai | `answer`: `true` hoặc `false` |
| `fill` | Kéo từ vào chỗ trống | `before`, `after`, `options`, `answer`, `inline` (true = ghép liền, vd. chữ cái trong từ) |
| `arrange` | Xếp thẻ thành câu/từ | `answer` (thứ tự đúng), `distractors` (thẻ thừa), `separator` (mặc định dấu cách, `""` để ghép chữ) |
| `match` | Nối 2 cột | `pairs`: `[["🐰","🥕"], ...]` (≥3 cặp) |
| `memory` | Lật thẻ tìm cặp | `pairs` (≥2 cặp) |
| `sort` | Kéo vào nhóm | `groups`: tên nhóm; `items`: mỗi nhóm một danh sách |
| `select` | Chạm các ô đúng | `cells`, `targets` (số thứ tự hoặc nội dung ô), `cols` (số cột), `one` (true = chỉ chạm 1 ô), `chips` (true = hiện dạng thẻ chữ) |
| `maze` | Mê cung (mỗi lần chơi tạo mê cung mới) | `walker` (nhân vật), `goal` (đích), `wall` (vật cản, mặc định 🌳), `size` (3–7 ô mỗi cạnh) |
| `sudoku` | Sudoku hình (mỗi lần chơi tạo đề mới) | `symbols` (3 hoặc 4 hình), `blanks` (số ô trống) |

Ví dụ đầy đủ mọi dạng: xem `questions/_mau.json`.

### Ví dụ: thêm câu hỏi có ảnh cho trò L1_G01

1. Chép ảnh vào `data/content/images/bo_sua.png`.
2. Mở `questions/L1_G01.json`, đổi `"mode": "generated"` thành `"mix"`, rồi thêm vào `questions`:

```json
{
  "type": "choice",
  "prompt": "Đây là con gì?",
  "image": "images/bo_sua.png",
  "options": ["bò sữa", "con chó", "con gà"],
  "answer": "bò sữa"
}
```

3. Chạy lại app.

---

## Kiểm tra lỗi

Chạy `flutter test`: test sẽ báo file nào, câu hỏi số mấy bị sai (thiếu trường, đáp án không có trong `options`, ảnh/video không tồn tại…). Khi app đang chạy, file lỗi bị bỏ qua và lỗi được in ra terminal, nên một lỗi gõ nhầm không làm hỏng app.

Nếu thêm folder con mới trong `data/content/`, cần khai báo thêm folder đó ở phần `assets` của `pubspec.yaml`.

Tạo lại file còn thiếu (không ghi đè file đã có): `python tool/gen_content.py`

## Mục lục index.json (bắt buộc cập nhật)

App chỉ đọc `index.json` lúc mở, câu hỏi của mỗi trò được tải khi bé chơi trò đó.
Sau khi thêm, sửa hoặc xoá file trong `questions/` hay `packs/`, chạy lại (PowerShell):

    $env:UPDATE_INDEX='1'; flutter test test/content_index_test.dart

Nếu quên, `flutter test` sẽ báo mục lục đã cũ.
