# VieDay
Ứng dụng quản lý chi phí và nhắc thanh toán định kỳ, ưu tiên Android, dùng chung UI Flutter với Web.

**Kiểm thử PC:** https://vieday.vercel.app (không cần cài Flutter hoặc giả lập).
**APK Android 8.0+:** https://github.com/munmeow/VieDay/releases — hướng dẫn tải, cài, cập nhật và nghiệm thu: [ANDROID.md](ANDROID.md).

## Tính năng v0.7.0
- Quản lý khoản định kỳ, một lần, trả góp, ngày kết thúc, số tiền biến đổi, tạm dừng, lưu trữ.
- Xác nhận và hoàn tác, giữ lại khoản quá hạn, không thay đổi kỳ tiếp theo khi trả sớm.
- Lịch tháng, thống kê theo danh mục/dịch vụ và dự báo 30 ngày.
- Nhắc Android theo ngày giờ, hoãn 1 giờ/1 ngày, xác nhận qua thông báo.
- Widget Android 2×2, 4×2, 4×4, tùy chỉnh màu/độ trong suốt/ẩn giá; bản xem trước trên Web.
- Xuất và khôi phục JSON, theme hệ thống/sáng/tối.
- Drift/SQLite cục bộ, Web SQLite WASM. Không đăng nhập hay đồng bộ hai thiết bị.
- Web cache offline sau khi tải lần đầu và service worker cài đặt xong.

## Thiết kế v0.6
- Design system UI/UX Pro Max: Minimalism & Swiss Style, màu navy và trạng thái rõ ràng.
- Dashboard responsive, sidebar desktop, 5 mục điều hướng mobile, lọc/tìm kiếm khoản trả.
- Theme Material 3 và component chung tại `lib/core/ui/`; tài liệu tại `design-system/vieday/`.

## Cập nhật v0.6.1
- Form thêm/sửa toàn màn hình trên điện thoại, nút lưu cố định; nhắc nhở và tùy chọn nâng cao có thể mở rộng.
- Chọn danh mục qua danh sách tìm kiếm không dấu. 22 danh mục mặc định, gợi ý theo tên offline; giữ lựa chọn thủ công và danh mục cũ.
- Nhập VNĐ có phân cách hàng nghìn và đơn vị đ, cả số tiền dự kiến lẫn số tiền thực trả.
- Menu tác vụ và xác nhận thanh toán dạng bottom sheet trên di động.

## Cập nhật v0.7.0
- 29 mẫu khoản thanh toán offline có thể tìm kiếm; điền tên, danh mục và chu kỳ, không tự điền giá hoặc ngày.
- Icon nhận diện dịch vụ theo tên/biệt danh, fallback icon danh mục; không cần ảnh hoặc kết nối mạng.
- Nhấn vào một khoản từ trang chủ, danh sách, lịch và lịch sử để xem chi tiết, chỉnh sửa, trả tiền hoặc hoàn tác.
- Chi tiết hiển thị tổng thực trả, tổng quá hạn, kỳ tiếp theo, lịch sử và kỳ chưa trả. Dữ liệu cập nhật theo database, không đổi schema.

## Cập nhật v0.7.1
- Mascot bò sữa cho icon Android, favicon/PWA, thanh tiêu đề và loading Web/Flutter. Hiệu ứng chuyển động nhẹ, tôn trọng thiết lập giảm chuyển động.

## Cập nhật 1.0 RC1
- Tiến độ trả góp và chi phí dự kiến còn lại, thực chi theo năm, dự báo 7/30/90 ngày.
- Thông báo thử, mở chi tiết từ widget/thông báo, đồng bộ lại khi đổi múi giờ.
- CI tạo APK release-mode, xác minh chữ ký và SHA-256, tự đăng prerelease nếu cả kiểm thử Web và build Android thành công.
- RC cần nghiệm thu Android thật và key ký ổn định trước bản stable.

## Cập nhật 1.1.0
- Thêm loại hoạt động định kỳ, không ảnh hưởng số liệu tiền; 12 mẫu cá nhân, chu kỳ tùy chỉnh, nhắc giờ và lịch sử hoàn thành.
- Trang Nhắc lịch có hai tab Thanh toán và Hoạt động; lịch, widget và thông báo nhận diện cả hai.
- Migration SQLite 2 → 3 giữ nguyên khoản thanh toán cũ. Backup v3 hỗ trợ nhập v2.

## Build
Flutter 3.38.5, JDK 17 cho Android.
```sh
bash scripts/prepare.sh
flutter analyze --no-fatal-infos
flutter test
bash scripts/prepare-web.sh
flutter build web --release --pwa-strategy=none --no-web-resources-cdn
python3 scripts/offline-web.py
# Android
bash scripts/prepare-android.sh
flutter build apk --release
```
Android host được sinh từ Flutter template và bổ sung native RemoteViews. CI build cả Web và APK; Vercel triển khai Web. APK cần cùng signing key nếu muốn cập nhật mà giữ dữ liệu (secret tùy chọn VIEDAY_DEBUG_KEYSTORE_B64). Sao lưu trước khi gỡ bản cũ.

## Checklist nghiệm thu
- PC: thêm kỳ ngày 31, sửa, tạm dừng, trả sớm, hoàn tác, khoản quá hạn, lịch, thống kê, xuất/nhập JSON, reload và offline.
- Android thật: cấp quyền thông báo; đặt nhắc sau vài phút; đóng app; thử nút nhắc lại và thanh toán; khởi động lại; thêm đủ 3 widget, thử ẩn giá, đổi màu, nhấn vào khoản trả.
- Widget và thông báo thật không thể kiểm thử đầy đủ trên Web. Android phụ thuộc quyền và hạn chế pin/launcher. Chưa nghiệm thu thiết bị, không coi bản RC là bản production đã nghiệm thu.
- Lịch nhắc được chuẩn bị cho 90 ngày và cập nhật khi app chạy/mở lại cùng WorkManager định kỳ (6 giờ, thời điểm thực tế tùy hệ điều hành). Cần nghiệm thu tác vụ nền trên thiết bị thật.
