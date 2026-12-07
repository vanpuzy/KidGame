# Máy chủ trong nhà: giọng đọc + bản web

Máy chủ này chạy trên một máy tính trong nhà và **không cần Internet**. Nó làm hai việc:

1. **Phục vụ bản web.** Máy tính, máy tính bảng, điện thoại trong cùng Wi-Fi mở `http://<địa chỉ máy tính>:8080` là chơi được.
2. **Đọc câu hỏi** bằng giọng tốt nhất đang có:

| Thứ tự | Giọng | Đọc được | Ghi chú |
|---|---|---|---|
| 1 | **VieNeu-TTS** (khuyên dùng) | Tiếng Việt + tiếng Anh, rất tự nhiên | Chạy riêng trên cùng máy tính, offline, miễn phí (Apache 2.0) |
| 2 | Piper "vais1000" | Tiếng Việt | Có sẵn trong máy chủ, tự dùng khi VieNeu chưa bật |
| 3 | Google Cloud | Tiếng Việt + tiếng Anh | Chỉ khi đặt `GOOGLE_TTS_API_KEY`, cần Internet, có tính phí |

Mỗi câu chỉ tạo âm thanh một lần, sau đó lấy từ `tts_cache/`.

App trên điện thoại vẫn đọc được khi không có máy chủ: dùng giọng Piper tải trong tab Hồ sơ, hoặc giọng của máy.

## Bước 1: cài VieNeu-TTS (một lần)

Cần Python 3.10 trở lên. Mở PowerShell:

```powershell
# Cài uv (trình quản lý Python nhanh)
powershell -c "irm https://astral.sh/uv/install.ps1 | iex"

# Tải VieNeu-TTS về một thư mục bất kỳ, ví dụ C:\VieNeu-TTS
cd C:\
git clone https://github.com/pnnbao97/VieNeu-TTS.git
cd VieNeu-TTS
uv sync
```

Lần chạy đầu VieNeu tự tải mô hình (vài trăm MB). Sau đó không cần mạng nữa.

Nếu gặp lỗi:

- `uv : The term 'uv' is not recognized`: đóng PowerShell, mở cửa sổ mới (hoặc chạy
  `$env:Path = "$env:USERPROFILE\.local\bin;$env:Path"`).
- `Failed to download ... operation timed out`: mạng chậm hoặc bị chặn tới `files.pythonhosted.org`.
  Chạy lại `uv sync` với thời gian chờ dài hơn, tải ít file một lúc:
  `$env:UV_HTTP_TIMEOUT=300; $env:UV_CONCURRENT_DOWNLOADS=2; uv sync`.
  Máy ở công ty có proxy thì đặt thêm `$env:HTTPS_PROXY="http://<proxy>:<cổng>"`.

## Bước 2: mỗi lần cho bé chơi

**Cách nhanh (Windows):** bấm đúp `chay_giong_doc.bat` ở thư mục gốc của app. File này mở hai cửa sổ
bên dưới giúp bạn.

Mở **hai** cửa sổ PowerShell:

```powershell
# Cửa sổ 1: giọng VieNeu (cổng 8000)
cd C:\VieNeu-TTS
uv run python -m apps.openai_speech
```

```powershell
# Cửa sổ 2: máy chủ của app (cổng 8080)
cd <thư mục GameKid>\server
dart pub get          # chỉ lần đầu
dart run bin/server.dart
```

Máy chủ in ra địa chỉ để mở trên các thiết bị, ví dụ:

```
Voice: vieneu  (VieNeu-TTS found at http://localhost:8000)
Web app: ...\build\web
  Open on any device on this Wi-Fi: http://192.168.1.10:8080
```

Bật VieNeu sau cũng được: máy chủ tự phát hiện trong vòng 30 giây. Tắt VieNeu thì máy chủ tự chuyển về Piper.

Lần đầu Windows có thể hỏi cho phép Dart qua tường lửa: chọn **Private networks** (mạng riêng) để điện thoại trong nhà kết nối được.

## Bản web

Build bản web một lần (và mỗi khi có code mới) trong thư mục app:

```powershell
flutter build web
```

Máy chủ phục vụ thư mục `build/web`. Mở trang từ máy chủ thì app tự dùng giọng của máy chủ, không cần cấu hình.

Khi lập trình bằng `flutter run -d chrome`, app cũng tự tìm máy chủ ở `localhost:8080`.

## App điện thoại

Trong app: tab **Hồ sơ** → **Máy chủ giọng trong nhà** → nhập địa chỉ máy tính (ví dụ `192.168.1.10`) → **Kết nối**. Điện thoại phải dùng cùng Wi-Fi với máy tính.

## Bộ giọng đọc sẵn (nghe hay ở mọi nơi, kể cả offline)

VieNeu chỉ chạy trên máy tính trong nhà. Để điện thoại ra ngoài vẫn có giọng hay, máy chủ đọc trước
**mọi câu** của app một lần và lưu thành file mp3 nhỏ (thư mục `voice_pack/`). App dùng các file này
trước tiên: mỗi khi mở một bài, app tải sẵn âm thanh của bài đó. Điện thoại giữ lại các file đã tải,
nên bài đã chơi một lần thì lần sau chơi offline vẫn có giọng hay. Câu nào không có sẵn (ví dụ câu có
tên bé) thì app đọc bằng máy chủ, Piper hoặc giọng của máy như cũ.

```powershell
# 1. Trong thư mục app: liệt kê mọi câu app có thể đọc (vài phút)
$env:VOICE_TEXTS='server/voice_texts.json'; flutter test test/voice_texts_test.dart

# 2. Bật VieNeu (cửa sổ 1 ở trên), rồi trong thư mục server:
dart run bin/server.dart prerender
```

- Khoảng 7.000 câu tiếng Việt + 5.000 câu tiếng Anh, mỗi câu 2 giọng (thường và "bé con").
  Trên máy không có card đồ hoạ việc này mất nhiều giờ: lệnh in ra thời gian còn lại. Dừng (Ctrl+C)
  lúc nào cũng được, chạy lại thì làm tiếp phần còn thiếu.
- Muốn có kết quả sớm: chỉ làm giọng bé con tiếng Việt trước:
  `dart run bin/server.dart prerender --lang vi --only-cute`.
- Thử nhanh 50 câu để xem tốc độ: thêm `--limit 50`.
- Cần `ffmpeg` để nén mp3 (`winget install ffmpeg`); không có thì lưu WAV, nặng hơn khoảng 10 lần.
- Thêm câu hỏi mới hoặc đổi code: chạy lại bước 1 rồi bước 2 (chỉ đọc câu mới).
- Đổi giọng VieNeu: xoá thư mục `voice_pack/` rồi chạy lại bước 2.

Máy chủ phục vụ bộ giọng ở `/voice/`; app tự tìm thấy, không cần cấu hình.

## Đưa lên Internet (AWS S3 + CloudFront)

Không cần chạy máy chủ trên AWS: bản web, câu hỏi và bộ giọng đều là file tĩnh.

1. Build bản web: `flutter build web --no-web-resources-cdn` (trong thư mục app).
2. Chép thư mục `server/voice_pack` vào `build/web/voice` (để có `build/web/voice/info.json`).
3. Tải cả thư mục `build/web` lên một S3 bucket, tạo CloudFront trỏ vào bucket (có sẵn HTTPS).
   Ví dụ: `aws s3 sync build/web s3://<bucket> --delete`.
4. Mở địa chỉ CloudFront là chơi được ở mọi nơi.

App điện thoại: nhập địa chỉ CloudFront (ví dụ `https://xxxx.cloudfront.net`) ở tab **Hồ sơ** →
**Máy chủ giọng trong nhà**, hoặc build sẵn bằng `--dart-define=VOICE_PACK=https://xxxx.cloudfront.net/voice/`.

Trên AWS không có `/tts`, nên câu không có sẵn sẽ đọc bằng Piper hoặc giọng của máy. Hồ sơ của bé
(tên, tuổi, sở thích) chỉ lưu trên máy của bé, không gửi lên đâu cả.

## Giọng đọc

VieNeu có khoảng 23 giọng (Bắc, Trung, Nam). Đổi giọng bằng biến môi trường trước khi chạy máy chủ:

```powershell
$env:VIENEU_VOICE = "Ngọc Huyền"       # giọng thường
$env:VIENEU_VOICE_CUTE = "Ngọc Linh"   # khi bật "Giọng bé con"
dart run bin/server.dart
```

Xem danh sách giọng: mở `http://localhost:8000/v1/voices`. Nghe thử một câu: `http://localhost:8080/tts?text=Xin%20chào&lang=vi`.

Đổi giọng không xóa âm thanh cũ: giọng mới có bộ nhớ riêng trong `tts_cache/`. Bộ giọng đọc sẵn
(`voice_pack/`) thì phải tạo lại (xem trên).

## Biến môi trường (không bắt buộc)

| Biến | Mặc định | Ý nghĩa |
|---|---|---|
| `PORT` | 8080 | Cổng |
| `WEB_DIR` | `../build/web` | Bản web cần phục vụ |
| `TTS_CACHE_DIR` | `tts_cache` | Nơi lưu âm thanh đã tạo |
| `VOICE_DIR` | `voice_pack` | Bộ giọng đọc sẵn (lệnh `prerender`) |
| `VIENEU_URL` | `http://localhost:8000` | Địa chỉ VieNeu-TTS |
| `VIENEU_VOICE` | `Ngọc Huyền` | Giọng VieNeu thường |
| `VIENEU_VOICE_CUTE` | `Ngọc Linh` | Giọng VieNeu khi bật "Giọng bé con" |
| `PIPER_DATA` | `../assets/piper/vi` | tokens.txt + espeak-ng-data (lấy từ app) |
| `PIPER_MODEL` | `voices/vi_VN-vais1000-medium.onnx` | File giọng Piper (tự tải 63MB nếu chưa có) |
| `SHERPA_LIB_DIR` | tự tìm | Thư mục thư viện sherpa-onnx |
| `GOOGLE_TTS_API_KEY` | | Dùng Google Cloud thay cho VieNeu/Piper |

## Bản quyền giọng

- VieNeu-TTS v3: mã nguồn và mô hình Apache 2.0, dùng được cả mục đích thương mại.
- Piper "vais1000": dữ liệu VAIS-1000, giấy phép CC BY 4.0 (app đã ghi nguồn ở tab Hồ sơ); chạy bằng sherpa-onnx (Apache 2.0).
