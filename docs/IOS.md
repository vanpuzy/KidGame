# Cài app Bé Thông Minh lên iPhone (bằng máy Mac, Apple ID miễn phí)

Apple chỉ cho build app iOS trên **macOS + Xcode**. Với Apple ID thường (chưa mua Apple Developer
99 USD/năm) vẫn cài được lên iPhone của mình, nhưng:

- phải cắm iPhone vào Mac để cài;
- app **hết hạn sau 7 ngày**: cắm lại và chạy lại bước 5 là dùng tiếp (dữ liệu của bé vẫn còn);
- chưa đưa được lên TestFlight / App Store (cần tài khoản trả phí).

## 1. Chuẩn bị máy Mac (một lần)

1. Cài **Xcode** từ App Store (khoảng 10 GB), mở lên một lần để nó cài thêm thành phần.
2. Mở Terminal:
   ```bash
   sudo xcodebuild -runFirstLaunch
   # Homebrew (nếu chưa có): https://brew.sh
   brew install --cask flutter
   brew install cocoapods
   flutter doctor
   ```
   `flutter doctor` phải có dấu ✓ ở mục **Xcode**. Dự án dùng Flutter 3.41: `flutter --version` để xem.

## 2. Lấy code về Mac

Cách 1, qua GitHub (cần commit và push code mới nhất từ máy Windows trước):
```bash
git clone https://github.com/vanpuzy/KidGame.git
cd KidGame
```
Cách 2: chép cả thư mục GameKid sang Mac bằng USB/ổ mạng (bỏ qua `build/`, `.dart_tool/`).

```bash
flutter pub get
cd ios && pod install && cd ..
```

## 3. Ký app bằng Apple ID của bạn (một lần)

1. `open ios/Runner.xcworkspace` (mở file **.xcworkspace**, không phải .xcodeproj).
2. Bên trái chọn **Runner** → tab **Signing & Capabilities**.
3. **Team** → *Add an Account…* → đăng nhập Apple ID → chọn "(Personal Team)".
4. **Bundle Identifier**: đổi `com.gamekid.gameKid` thành tên riêng, ví dụ `com.tenban.bethongminh`
   (Apple ID miễn phí không dùng được tên đã có người đăng ký).

## 4. Chuẩn bị iPhone (một lần)

1. Cắm iPhone vào Mac bằng cáp, bấm **Tin cậy** trên iPhone.
2. iOS 16 trở lên: **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển** → bật, máy khởi động lại.

## 5. Cài app

```bash
flutter devices                 # thấy tên iPhone
flutter run --release           # chọn iPhone nếu được hỏi
```

Lần đầu, iPhone báo "Nhà phát triển không được tin cậy": vào **Cài đặt → Cài đặt chung → Quản lý VPN
& thiết bị** → chọn Apple ID của bạn → **Tin cậy**, rồi mở app.

`--release` để app chạy được khi đã rút cáp. Lần build đầu mất 5–15 phút.

## 6. Giọng đọc trên iPhone

Tốt nhất trước:

1. **Máy chủ EC2 (VieNeu)**: trong app, tab **Hồ sơ** → **Máy chủ giọng** → nhập `https://<tên miền>`
   → **Kết nối** (xem deploy/ec2/README.md). App tải sẵn giọng của từng bài và giữ lại để nghe
   offline. Có thể build sẵn địa chỉ:
   `flutter run --release --dart-define=TTS_SERVER=https://<tên miền> --dart-define=VOICE_PACK=https://<tên miền>/voice/`
2. **Giọng "Linh" Nâng cao của iPhone** (offline): **Cài đặt → Trợ năng → Nội dung được đọc →
   Giọng nói → Tiếng Việt → Linh** → tải bản **Nâng cao**. App tự dùng bản này nếu có.
3. **Giọng Piper** (offline): tab **Hồ sơ** → tải giọng tiếng Việt (63 MB).

Lần đầu kết nối máy chủ trong mạng nhà, iPhone hỏi quyền **Mạng cục bộ**: chọn **Cho phép**.

## Lỗi thường gặp

| Lỗi | Cách sửa |
|---|---|
| `No profiles for 'com.gamekid.gameKid'` / `Failed to register bundle identifier` | Đổi Bundle Identifier (bước 3.4) |
| `CocoaPods not installed` / lỗi `pod install` | `brew install cocoapods`, rồi `cd ios && pod install --repo-update` |
| `Could not launch ... Developer Mode` | Bật Chế độ nhà phát triển (bước 4.2) |
| App không mở sau 7 ngày | Cắm lại vào Mac, chạy lại `flutter run --release` |
