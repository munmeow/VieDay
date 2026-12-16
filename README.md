# VieDay – Flutter
Ứng dụng quản lý khoản thanh toán định kỳ Android-first và Web Preview. Mã nguồn Flutter thay thế bản Kotlin cũ trên main. Không có backend, tài khoản hoặc đồng bộ thiết bị.

## Kiến trúc
- Dart + Material 3 + Riverpod, responsive desktop/mobile.
- Drift / SQLite: local database trên Android, SQLite WASM trên web.
- Features: bills, recurrence, dashboard, history; platform services là interface cho native scheduler/widget ở phase sau.
- Dữ liệu Web và Android độc lập. Web có thể mất dữ liệu nếu xóa storage; chưa đảm bảo khởi động offline, chưa có backup.
- Bản đầu: thêm, sửa tên/số tiền/danh mục (giữ chu kỳ gốc), tạm dừng/tiếp tục, lưu trữ, trả kỳ, hoàn tác, lịch sử, số liệu theo tháng. Demo là thao tác tùy chọn trong Cài đặt nếu database trống.
- Xác nhận thanh toán không dời ngày kỳ tiếp theo; quá hạn giữ lại; tính ngày 31 theo mốc gốc; ID kỳ unique theo bill + due_day.
- Chưa có lịch đầy đủ, thống kê nâng cao, gửi thông báo, widget thực tế, backup hay edit lịch nhắc. Chế độ giao diện chỉ giữ trong phiên.

## Build
Flutter 3.38.5 / Dart 3.10.4, không cần SDK cài trên PC để dùng Vercel.
```sh
bash scripts/prepare.sh
flutter analyze --no-fatal-infos
flutter test
bash scripts/prepare-web.sh
flutter build web --release
# Android (Android SDK, JDK 17)
bash scripts/prepare-android.sh
flutter build apk --debug
```
Script Android sinh host chính thức Flutter; chưa đưa file nhị phân wrapper lên source. Vercel chạy script web, GitHub Actions kiểm thử và xuất Web/APK. Không chuyển dữ liệu Kotlin cũ vì chưa có bản APK ổn định. Muốn cài đè APK giữa các build, cần secret debug signing key cố định (VIEDAY_DEBUG_KEYSTORE_B64); không đưa khóa lên GitHub.

## Kiểm thử
Mở URL Vercel trên PC. Tạo dữ liệu thử trong Cài đặt hoặc nhập khoản mới. Kiểm tra thêm/sửa, thanh toán, hoàn tác, reload trình duyệt, ngày đến hạn và tình trạng quá hạn. APK tải trong Actions.
