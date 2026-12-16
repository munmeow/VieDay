# VieDay · 0.1.0 — Phase 1

Android native, giao diện tiếng Việt, màu xanh navy / Material 3 theo chế độ sáng tối hệ thống. Không cần tài khoản, internet hoặc máy chủ. Đây là mã nguồn phát triển ban đầu, chưa phải APK đã được xác minh.

## Tính năng được triển khai trong mã nguồn

- Trang chủ: tổng kỳ phải trả tháng hiện tại, đã trả, chưa trả, danh sách theo ngày; lọc 7 ngày / quá hạn.
- Quản lý khoản: thêm, tìm kiếm, sửa, tạm dừng, tiếp tục hoặc lưu trữ (nút Xóa giữ lại lịch sử và kỳ đã đến hạn).
- Chu kỳ một lần, tuần, tháng, quý, năm, mỗi N ngày; ngày kết thúc tùy chọn.
- Tính ngày luôn theo mốc ban đầu (31/1 → 28/2 → 31/3; năm nhuận).
- Khi mở/tiếp tục dùng app, tạo các kỳ đến hết tháng hiện tại và thêm một kỳ tiếp theo. Các kỳ quá hạn được giữ cho đến khi xác nhận.
- Xác nhận số tiền thực trả, hoàn tác và xem lịch sử. Mỗi kỳ chỉ có một bản ghi thanh toán; mọi thay đổi dữ liệu theo giao dịch Room.
- Sửa chỉ ảnh hưởng kỳ tương lai chưa trả; giữ nguyên kỳ đến hạn và lịch sử. Khi tiếp tục khoản tạm dừng, bỏ qua các kỳ phát sinh trong lúc tạm dừng.
- Lưu riêng cấu hình ngày/giờ nhắc; chưa lập báo thức hay gửi thông báo.
- Dữ liệu cục bộ Room, không có quyền Internet. Chưa sao lưu; xóa dữ liệu ứng dụng hoặc gỡ app sẽ làm mất dữ liệu.

## Mở và build (Windows / Android Studio)

1. Giải nén và mở thư mục VieDay bằng Android Studio (Open).
2. Cài JDK 17, Android SDK Platform 35 và Build Tools 35.0.0 qua SDK Manager.
3. Dùng Gradle 8.9 (bản cài đặt có sẵn hoặc cài từ https://gradle.org/releases/). Trong Android Studio chọn Gradle distribution local nếu cần. Bản nguồn này chưa có Gradle wrapper.
4. Từ terminal tại thư mục gốc:

   ```powershell
   gradle :app:testDebugUnitTest :app:lintDebug :app:assembleDebug
   ```

5. APK debug: `app/build/outputs/apk/debug/app-debug.apk`.
6. Kiểm thử database trên emulator/thiết bị đã kết nối: `gradle :app:connectedDebugAndroidTest`.

## Kiểm thử trên PC không cần bộ công cụ phát triển

1. Mở [GitHub Actions](https://github.com/munmeow/VieDay/actions).
2. Chọn **VieDay Android CI**, chọn lượt chạy thành công mới nhất trên main.
3. Tại **Artifacts**, tải file `VieDay-v<version>-<commit>-debug`, giải nén rồi cài APK trên giả lập Android hoặc điện thoại.
4. Có thể chạy thủ công bằng **Run workflow**, bật `run_device_tests` nếu muốn chạy kiểm thử Room trên Android Emulator API 30.
5. Báo cáo test/lint được lưu tách riêng kể cả khi build lỗi. APK có checksum SHA-256 và được kiểm tra chữ ký trước khi tải lên.

CI chạy khi mã nguồn/cấu hình thay đổi trên main hoặc PR, bỏ qua cập nhật tài liệu và hủy lượt cũ cùng ref khi có lượt mới. Gradle 8.9, JDK 17 và Android SDK 35 được cố định; dùng cache Gradle để giảm thời gian build.

**Cài đè giữa các bản:** mặc định mỗi runner có thể tự sinh debug key khác nhau. Android sẽ không cài đè khi chữ ký đổi; gỡ app làm mất dữ liệu cục bộ. Để cài cập nhật không mất dữ liệu, cấu hình repository Actions secret `VIEDAY_DEBUG_KEYSTORE_B64` bằng nội dung base64 của một debug keystore cố định, alias `androiddebugkey` và mật khẩu debug chuẩn `android`. Giữ bản sao key ở nơi riêng tư, không commit vào repo và không dùng cho bản phát hành chính thức. PR không được nhận secret. Chưa có secret thì dùng APK kiểm thử mới trên máy ảo/dữ liệu giả.

## Kiến trúc

- domain/Recurrence.kt: hàm chu kỳ độc lập Android.
- data/Models.kt: bảng bills, bill_cycles, payments. ID kỳ ổn định từ ID khoản và epoch day, unique constraints chống trùng. Cấu hình reminder hiện là trường trên bill, danh mục cố định ở phase này.
- data/VieDatabase.kt: DAO và Room.
- data/BillRepository.kt: giao dịch nghiệp vụ.
- ui/: ViewModel, Compose theme, trang chủ, trình tạo khoản và lịch sử.
- test/: 8 kiểm thử chu kỳ; androidTest/: 3 kiểm thử tích hợp repository.
- Phase 2 có thể tách scheduler/receiver và cấu hình nhắc mà không đổi logic tính ngày. Phase 3 dùng Glance đọc cùng nguồn dữ liệu. Phase 4 thêm lịch, thống kê nâng cao, danh mục tùy chỉnh và sao lưu.

## Kiểm thử thủ công trước release

- Tạo một khoản tháng 31/1: kiểm tra tháng 2 và tháng 3.
- Tạo khoản đã quá hạn, chuyển tháng: vẫn nhìn thấy kỳ cũ.
- Thanh toán trước hạn: ngày kỳ sau không bị dời.
- Nhấn xác nhận nhiều lần: không tạo thanh toán trùng; hoàn tác từ lịch sử.
- Sửa khoản: kỳ đã trả giữ nguyên tên và số tiền.
- Tạm dừng: không tạo kỳ mới; tiếp tục bỏ qua kỳ đã tạm dừng.
- Đóng/mở app, bật chế độ máy bay, kiểm tra dữ liệu vẫn còn.
- Thử giao diện tối/sáng và font hệ thống lớn.

## Trạng thái kiểm chứng

Môi trường tạo mã có Java nhưng thiếu Android SDK, Gradle và Kotlin compiler; tải dependencies thất bại do kết nối. Chưa chạy được compile, unit test, instrumentation test, lint hoặc emulator. Cần chạy CI/Android Studio và sửa mọi lỗi phát hiện trước khi dùng dữ liệu thật. Phase 2 (notification) và Phase 3 (widget) chưa thực hiện.
