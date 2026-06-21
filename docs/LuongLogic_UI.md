1. Luồng Logic (Logic Flow) cốt lõi của App
Hệ thống của bạn có 2 môi trường mạng tách biệt (LAN và WAN). Do đó, App phải có khả năng xử lý Dual-Mode (Chế độ kép):

Mode 1: Local Discovery & Config (Giao tiếp UDP LAN)
Logic: Khi người dùng mua thiết bị mới về, App phải có một luồng "Thêm thiết bị". Lúc này, App yêu cầu người dùng kết nối WiFi vào điểm phát (AP) của ESP32. Sau đó, App gửi UDP Broadcast (Port 8888) -> Nhận tín hiệu PONG -> Hiển thị form điền WiFi nhà -> Gửi UDP Unicast cấu hình -> Nhận báo thành công.
Tối ưu: Luồng này cần làm dạng Stepper (từng bước) rõ ràng. Vì giao thức UDP có thể bị mất gói, App cần cơ chế retry tự động (VD: gửi broadcast 3 lần cách nhau 1s nếu không thấy thiết bị phản hồi).
Mode 2: Cloud Telemetry & Control (Giao tiếp MQTT + Protobuf)
Logic: Mọi dữ liệu đẩy lên và điều khiển từ xa đều qua MQTT. Thiết bị dùng Protobuf để tối ưu băng thông.
Tối ưu: App Flutter cũng phải tích hợp bộ giải mã Protobuf tương ứng. Khi App mở lên, luồng chạy nền sẽ khởi tạo MQTT Client kết nối đến Broker, subscribe (đăng ký) các topic tương ứng của user đó.
2. Quản lý trạng thái (State Management)
Với dữ liệu realtime và nhiều nguồn (MQTT, UDP, HTTP), việc chọn State Management là sống còn.

Khuyến nghị: Sử dụng Riverpod hoặc BLoC.
Cấu trúc State:
DeviceConnectionState: (Online, Offline, Connecting, LocalMode). Cực kỳ quan trọng vì WiFi của đầm tôm rất chập chờn. Nếu mất sóng, UI phải làm xám (disable) ngay các nút điều khiển để tránh user bấm liên tục gây lỗi bất đồng bộ.
TelemetryState: Lưu trữ giá trị Oxy, Nhiệt độ, Dòng điện. Dữ liệu này update liên tục, nên chỉ build (render) lại đúng các Widget hiển thị số đó, tuyệt đối không re-build cả màn hình.
EmergencyAlertState: Lắng nghe gói E-Stop có QoS=1.
3. Tối ưu Giao diện người dùng (UI/UX) theo đặc thù V8
Hệ thống V8 ưu tiên "An toàn" (Fail-safe) lên hàng đầu, giao diện App cũng phải thể hiện được sự tin cậy này:

Màn hình chính (Dashboard): Phân cấp thông tin
Cấp 1 (Sinh tử - To nhất): Trạng thái Mất điện / Mất pha, Cảnh báo Oxy thấp/Dòng điện cao. Nếu có gói tin "Dying Gasp" (mất điện), màn hình phải chớp đỏ và hiện Popup toàn màn hình không cho thao tác gì ngoài việc xác nhận đã đọc.
Cấp 2 (Realtime): Các thông số Oxy, Nhiệt, Dòng điện hiển thị to, rõ, có màu sắc thay đổi (Xanh -> Vàng -> Đỏ) theo ngưỡng cấu hình.
Cấp 3 (Điều khiển): Các nút bật/tắt 6 Relay. Nút bấm nên có trạng thái "Loading" (xoay xoay) trong thời gian chờ (latency < 1s) từ lúc bấm đến lúc nhận lại MQTT ACK từ phần cứng để báo là Relay đã thực sự đóng/cắt.
Màn hình Cấu hình ngưỡng (Threshold Config):
Vì thiết bị lưu NVS nên App cần có màn hình để kéo thanh trượt (Slider) cài đặt mức Dòng điện cắt khẩn cấp, mức Oxy tối thiểu. Khi người dùng bấm "Lưu", App gửi gói MQTT xuống, ESP32 sẽ lưu vào NVS (bởi PowerManagerTask).
Offline UX:
Khi App không nhận được gói tin MQTT từ phần cứng quá 15 giây (Timeout), giao diện tự động chuyển sang màu xám (Grayscale), các thông số hiển thị dấu --, nút bấm bị mờ đi. Kèm theo dòng chữ nhỏ "Thiết bị mất kết nối lúc hh:mm".
4. Kiến trúc Thư mục Flutter đề xuất
Để bắt đầu code, mình đề xuất cấu trúc thư mục dạng Feature-First (hoặc Clean Architecture thu gọn) để dễ scale:

text
lib/
 ├── core/
 │    ├── network/ (UDP Client, MQTT Client)
 │    ├── proto/ (Các file sinh ra từ Protobuf .proto)
 │    └── theme/ (Dark mode, Colors)
 ├── features/
 │    ├── onboarding/ (Quét QR, Setup UDP WiFi)
 │    ├── dashboard/ (Hiển thị Oxy, Nhiệt, Dòng, Relay)
 │    └── settings/ (Cấu hình NVS, OTA)
 └── main.dart
Tóm lại: Việc bạn sử dụng UDP cho Local config, MQTT + Protobuf cho Cloud, và Deep Sleep/Hardware Wakeup cho E-Stop là một combo cực kỳ "xịn". App Flutter sẽ đóng vai trò như một "bảng điều khiển vô lăng", chỉ cần bạn xử lý tốt việc lắng nghe MQTT, bắt lỗi mất kết nối và giải mã Protobuf nhanh, trải nghiệm người dùng sẽ vô cùng tuyệt vời.
