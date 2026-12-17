# VieDay trên Android

## Tải và cài đặt trực tiếp

1. Mở trang [GitHub Releases](https://github.com/munmeow/VieDay/releases) trên điện thoại Android 8.0 trở lên.
2. Mở bản v1.0.0-rc.1, tải tệp `VieDay-1.0.0-rc.1.apk` trong Assets. Nếu release chưa xuất hiện, đợi [GitHub Actions](https://github.com/munmeow/VieDay/actions) hoàn tất cả hai job build và publish. Có thể dùng artifact Android khi publish bị chặn.
3. Mở APK đã tải. Nếu hệ thống yêu cầu, cho phép cài đặt ứng dụng không rõ nguồn gốc **chỉ với trình duyệt/trình quản lý tệp đang dùng**; tắt quyền này sau khi cài.
4. Mở VieDay. Cài đặt > Thông báo Android > bật, cấp quyền. Chọn Gửi thông báo thử. Nếu cần nhắc chính xác theo giờ, bật tùy chọn tương ứng và cấp quyền hệ thống.
5. Nhấn giữ khoảng trống màn hình chính > Widget > VieDay > chọn 2×2, 4×2 hoặc 4×4. Nhấn tên khoản để mở chi tiết; dấu xác nhận dùng cho khoản có giá cố định. Số tiền biến đổi mở form xác nhận.

## Chuyển dữ liệu từ Web hoặc APK cũ

Web và Android lưu local độc lập. Xuất JSON từ Cài đặt > Xuất bản sao lưu, chuyển tệp sang điện thoại rồi Cài đặt > Khôi phục từ tệp JSON. Khôi phục thay thế toàn bộ dữ liệu hiện tại. Lưu bản sao trước.

## Ký APK và cập nhật lâu dài

APK release-mode được ký bằng key sideload tương thích cấu hình mặc định của Flutter. Nếu repository đã cấu hình secret `VIEDAY_DEBUG_KEYSTORE_B64` chứa keystore debug riêng, cùng key được tái sử dụng qua các build main. Nếu không có secret, runner tạo key tạm thời. Không đưa khóa bí mật vào source hoặc phát hành dưới dạng artifact.

Kiểm tra signing-status.txt và signing-certificate.txt trong Assets. Hai APK chỉ cập nhật trực tiếp khi package ID và chứng chỉ ký giống nhau, versionCode phù hợp. Nếu Android báo xung đột chữ ký: **xuất JSON và kiểm tra tệp đã lưu trước khi gỡ app cũ**, cài APK mới, nhập JSON. Không mất dữ liệu chỉ vì tải APK khác, nhưng gỡ app sẽ xóa dữ liệu local.

## Nghiệm thu điện thoại thật (bắt buộc trước bản stable)

- Cài APK sạch, thêm khoản tháng ngày 31, một lần, trả góp, lịch nhắc và dữ liệu mẫu.
- Xác nhận thanh toán và hoàn tác; khoản quá hạn không biến mất; lịch sử cập nhật theo số thực trả.
- Test thông báo thử rồi tạo nhắc sau vài phút; khóa màn hình, đợi thông báo, thử hoãn và mở chi tiết.
- Khởi động lại máy, kiểm tra lịch nhắc; thử đổi múi giờ, bật/tắt tiết kiệm pin và kiểm tra 3 widget.
- Test offline, xuất/khôi phục JSON, đổi sáng/tối.
- Lưu ý: hệ điều hành có thể trì hoãn nhắc gần đúng/tác vụ nền; force-stop app có thể chặn nhắc cho đến khi mở lại. Không có cam kết nhắc chính xác nếu điện thoại hạn chế quyền hoặc pin.

RC chưa đồng nghĩa bản production đã nghiệm thu trên thiết bị thật. Không cần cài Android Studio hoặc giả lập để thực hiện checklist.
