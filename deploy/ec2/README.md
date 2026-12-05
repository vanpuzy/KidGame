# Chạy Bé Thông Minh trên AWS EC2

Một máy EC2 chạy cả hệ thống, dùng được ở mọi nơi có Internet:

- **VieNeu-TTS**: giọng Việt + Anh tự nhiên, chỉ chạy bên trong máy (người ngoài không gọi thẳng được).
- **Máy chủ của app** (`server/`): phục vụ bản web, đọc câu (`/tts`), bộ giọng đọc sẵn (`/voice`).
- **Caddy** đứng trước: mở cổng 80/443, tự lấy chứng chỉ HTTPS nếu có tên miền.

Cả ba chạy như dịch vụ, tự bật lại khi máy khởi động lại.

## 1. Tạo máy EC2 (trên trang AWS)

| Mục | Chọn |
|---|---|
| Hệ điều hành | **Ubuntu Server 24.04 LTS** (x86_64) |
| Loại máy | `c7i.2xlarge` (8 CPU, 16 GB): đọc nhanh hơn. Thử rẻ hơn: `c7i.xlarge` (4 CPU, 8 GB) |
| Ổ đĩa | 40 GB gp3 |
| Key pair | Tạo mới, tải file `.pem` về (ví dụ `C:\keys\gamekid.pem`) |
| Security group | SSH (22) **chỉ từ IP của bạn**; HTTP (80) và HTTPS (443) từ mọi nơi. **Không mở 8000, 8080** |

Nên gắn **Elastic IP** để địa chỉ không đổi khi tắt/bật máy.

Có tên miền (ví dụ `be.example.com`)? Tạo bản ghi **A** trỏ về Elastic IP. Cần tên miền để có HTTPS:
iPhone và trình duyệt chặn một số thứ trên trang `http://`.

## 2. Đẩy app lên (trên máy Windows, PowerShell, trong thư mục app)

```powershell
.\deploy\ec2\upload.ps1 -Server ubuntu@<Elastic-IP> -Key C:\keys\gamekid.pem -Texts
```

Script build bản web, liệt kê các câu cho bộ giọng (`-Texts`), nén lại (~90 MB) rồi chép lên EC2.

Mạng công ty chặn SSH (cổng 22) thì chạy lệnh này từ mạng khác (Wi-Fi điện thoại, ở nhà).
PowerShell báo "running scripts is disabled": chạy trước `Set-ExecutionPolicy -Scope Process Bypass`.

## 3. Cài đặt (một lần, trên EC2)

```powershell
ssh -i C:\keys\gamekid.pem ubuntu@<Elastic-IP>
```
```bash
DOMAIN=be.example.com bash ~/gamekid/deploy/ec2/setup.sh     # có tên miền
bash ~/gamekid/deploy/ec2/setup.sh                            # chưa có: dùng http://<IP>
```

Mất khoảng 10–20 phút (cài Dart, Caddy, VieNeu, tải mô hình giọng). Xong, script in địa chỉ để mở.
Kiểm tra: `https://be.example.com/health` phải trả về `{"engine":"vieneu","langs":["vi","en"]}`.

## 4. Bộ giọng đọc sẵn (nên làm)

Đọc trước mọi câu (~7.000 tiếng Việt + 5.000 tiếng Anh, 2 giọng) thành mp3. App dùng các file này
trước tiên: nghe ngay không phải chờ, và điện thoại giữ lại để chơi offline.

```bash
cd ~/gamekid/server
tmux new -s render 'dart run bin/server.dart prerender voice_texts.json --limit 50'   # thử, xem tốc độ
tmux new -s render 'dart run bin/server.dart prerender voice_texts.json'             # tất cả
```

Thoát tmux mà lệnh vẫn chạy: `Ctrl+B` rồi `D`. Xem lại: `tmux attach -t render`.
Làm tiếng Việt giọng bé con trước: thêm `--lang vi --only-cute`. Dừng lúc nào cũng được, chạy lại thì làm tiếp.

## 5. Dùng

- **Web**: mở `https://be.example.com` (hoặc `http://<IP>`) ở bất cứ đâu.
- **App điện thoại**: tab **Hồ sơ** → **Máy chủ giọng** → nhập `https://be.example.com` → **Kết nối**.

## Cập nhật code / câu hỏi mới

```powershell
.\deploy\ec2\upload.ps1 -Server ubuntu@<Elastic-IP> -Key C:\keys\gamekid.pem -Texts
```
Máy chủ tự khởi động lại. Có câu hỏi mới thì chạy lại lệnh `prerender` ở bước 4 (chỉ đọc câu mới).

## Quản lý

| Việc | Lệnh (trên EC2) |
|---|---|
| Xem log máy chủ | `sudo journalctl -u gamekid -f` |
| Xem log VieNeu | `sudo journalctl -u vieneu -f` |
| Khởi động lại | `sudo systemctl restart gamekid vieneu` |
| Đổi giọng VieNeu | `sudo systemctl edit gamekid` → thêm `[Service]` + `Environment=VIENEU_VOICE_CUTE=<tên giọng>`, rồi xoá `server/voice_pack` và chạy lại `prerender` |

## Chi phí và an toàn

- Máy EC2 tính tiền theo giờ khi đang chạy (giá xem trên trang AWS cho vùng bạn chọn). Không dùng thì
  **Stop** máy: chỉ còn tiền ổ đĩa và Elastic IP. Có bộ giọng đọc sẵn rồi có thể dùng máy nhỏ hơn,
  vì phần lớn câu không cần VieNeu đọc lại.
- `/tts` bị giới hạn 60 câu mới mỗi phút cho mỗi người (`TTS_RATE`), câu đã đọc rồi thì không tính;
  hàng chờ VieNeu quá dài thì app tự dùng giọng khác. Chỉ Caddy mở ra Internet.
- Hồ sơ của bé (tên, tuổi, sở thích) chỉ lưu trên máy của bé. Máy chủ chỉ nhận câu cần đọc;
  câu có tên bé (lời chào) cũng được gửi lên để đọc và lưu trong `tts_cache/` trên EC2.
