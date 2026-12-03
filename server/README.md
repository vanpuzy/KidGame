# Máy chủ đọc giọng (tùy chọn)

App **không bắt buộc** dùng máy chủ. Mặc định app đọc câu hỏi bằng giọng có sẵn của thiết bị:

| Nền tảng | Giọng tiếng Việt | Giọng tiếng Anh |
|---|---|---|
| Android | Có, nếu đã cài *Speech Services by Google* và tải gói Tiếng Việt | Có |
| iOS / iPadOS | Có (Linh) | Có |
| Web – Edge | Có (giọng online của Microsoft) | Có |
| Web – Chrome trên máy tính | Thường **không có** | Có |

Máy chủ này dùng khi bạn muốn giọng đọc giống nhau và tự nhiên hơn trên mọi thiết bị, nhất là bản web.

## Cách hoạt động

```
App ──GET /tts?text=...&lang=vi&slow=1──▶ server ──▶ Google Cloud Text-to-Speech
                                            │
                                            └─ lưu file mp3 vào tts_cache/ (mỗi câu chỉ gọi Google 1 lần)
```

Nếu máy chủ lỗi hoặc mất mạng, app tự quay về giọng của thiết bị.

## Chạy máy chủ

1. Tạo API key trên Google Cloud và bật **Cloud Text-to-Speech API**.
2. Chạy:

```powershell
cd server
$env:GOOGLE_TTS_API_KEY = "<api-key>"
dart run bin/server.dart          # cổng 8080
```

Kiểm tra: mở `http://localhost:8080/tts?text=Xin%20chào&lang=vi` để nghe thử.

Các biến môi trường khác: `PORT`, `CACHE_DIR`, `VOICE_VI` (mặc định `vi-VN-Wavenet-A`), `VOICE_EN` (mặc định `en-US-Wavenet-F`).

Biên dịch thành một file chạy riêng để đưa lên máy chủ:

```powershell
dart compile exe bin/server.dart -o tts_server.exe
```

## Build app dùng máy chủ

```powershell
flutter build web --dart-define=TTS_SERVER=https://tts.example.com
flutter build apk --dart-define=TTS_SERVER=https://tts.example.com
```

Không có `TTS_SERVER` thì app dùng giọng của thiết bị.

> Lưu ý: Android chặn `http://` thường (không phải https). Khi thử trên điện thoại hãy dùng https, hoặc chỉ thử bản web trên máy tính với `http://localhost:8080`.
