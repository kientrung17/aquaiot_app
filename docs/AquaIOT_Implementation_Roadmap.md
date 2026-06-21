# LỘ TRÌNH TRIỂN KHAI CODE THỰC CHIẾN (IMPLEMENTATION ROADMAP) - AQUAIOT APP (V3.0)

> Phiên bản v3.0 — Phản ánh tiến độ thực tế và luồng giao tiếp với phần cứng ESP32.

---

## PHASE 1: KHỞI TẠO DỰ ÁN & LẬP DÀN GIÁO (✅ HOÀN THÀNH)
*Mục tiêu: Dọn dẹp nhà cửa, cài thư viện, tạo cấu trúc thư mục.*

- Thiết lập cấu trúc thư mục Feature-First (`core/`, `features/`, `providers/`).
- Cài đặt thư viện lõi: `flutter_riverpod`, `mqtt_client`, `protobuf`, `typed_data`.
- Bọc toàn bộ App trong `ProviderScope`.

---

## PHASE 2: VẼ GIAO DIỆN TĨNH VÀ MÔ PHỎNG (✅ HOÀN THÀNH)
*Mục tiêu: Dựng toàn bộ giao diện dựa trên dữ liệu giả (Mock UI) để đảm bảo trải nghiệm người dùng mượt mà trước khi ráp với mạch cứng.*

- Xây dựng **Dashboard Screen**:
  - Giao diện 3 cụm thẻ cảm biến (pH, DO, Nhiệt độ) vòng tròn bo màu cảnh báo.
  - Giao diện giám sát tủ điện (Dòng điện, Trạng thái pha, Mất điện lưới).
  - Lưới 6 nút điều khiển rơ-le (Bật/Tắt).
- Cấu hình Riverpod tĩnh (`telemetryProvider`) ban đầu để giả lập dữ liệu nhảy ngẫu nhiên.
- Màn hình thêm thiết bị (`device_setup_screen.dart`): Chạy đếm ngược 30s giả lập để quay lại trang chủ.

---

## PHASE 3: TÍCH HỢP MQTT & PROTOBUF (✅ VỪA HOÀN THÀNH)
*Mục tiêu: Kết nối App với HiveMQ Cloud để nhận dữ liệu thật từ mạch và gửi lệnh điều khiển. **Đây là phần giải quyết việc giao tiếp khi mạch đã có mạng Internet.***

**Vấn đề Phase 3 giải quyết:**
1. Mạch ESP32 đã có mạng thì gửi dữ liệu lên đâu? -> Lên MQTT Broker.
2. Dữ liệu ESP32 gửi bị nén nhị phân thì App đọc kiểu gì? -> Dùng Protobuf để dịch ngược lại thành số.
3. App hiển thị số thật như nào? -> Đẩy dữ liệu vừa dịch vào Riverpod để cập nhật tự động lên màn hình.

**Công việc đã làm:**
- Dùng `protoc` chuẩn của Google để biên dịch file `aquacontrol.proto` thành `aquacontrol.pb.dart`.
- Viết `MqttService` để tự động kết nối `0a4a8b1e715a4ce5a3bd5e78451cdba8.s1.eu.hivemq.cloud`.
- Viết lại `TelemetryProvider`:
  - Lắng nghe Topic `devices/<id>/telemetry` → Cập nhật Dòng điện, Trạng thái pha của Tủ điện tổng.
  - Lắng nghe Topic `devices/<id>/telemetry/monitor` → Cập nhật pH, DO, Nhiệt độ của thiết bị đo thả dưới nước.
- Tính năng điều khiển: Bấm nút trên App -> Đóng gói `ControlRelayData` (Protobuf) -> Bắn vào topic `commands` -> Mạch ESP32 nhận lệnh và đóng/ngắt Rơ-le thật.

---

## PHASE 4: UDP SMART CONFIG - CẤU HÌNH WIFI CHO MẠCH (🚀 CHUẨN BỊ LÀM)
*Mục tiêu: Giải quyết bài toán "Làm sao để mạch có mạng Internet ở lần đầu cắm điện?".*

**Tình trạng hiện tại:** Mạch mới mua về phát ra WiFi `aqua_control`. Nếu không cho nó biết mật khẩu WiFi nhà bạn, nó sẽ vĩnh viễn không lên được Internet, dẫn tới Phase 3 vô dụng.
**Công việc cần làm:**
- [ ] Lấy file `aissystem.proto` từ firmware, biên dịch ra `aissystem.pb.dart` để lấy cấu trúc gói tin Cấu hình hệ thống.
- [ ] Viết `UdpProvisioningService`: Mở cổng mạng UDP 8080 để kết nối trực tiếp với mạch.
- [ ] Cập nhật `device_setup_screen.dart`: Bỏ đếm ngược 30s giả lập. 
- [ ] Khi người dùng nhập tên WiFi/Mật khẩu trang trại -> Mã hóa thành Protobuf -> Bắn thẳng qua UDP vào mạch.
- [ ] Mạch nhận được -> Lưu vào Flash -> Tự khởi động lại -> Kết nối mạng nhà bạn -> Sáng đèn trên App (Kích hoạt Phase 3).

---

## PHASE 5: HOÀN THIỆN (PUSH NOTIFICATION & OTA)
*Mục tiêu: Đưa app vào trạng thái Production Ready.*

- [ ] **Push Notification (FCM):** Đăng ký Firebase. Khi có sự cố (Mất pha, Mất điện lưới), cảnh báo sẽ kêu chuông điện thoại ngay cả khi tắt App.
- [ ] **Lịch sử & Hẹn giờ:** Đẩy dữ liệu lưu cục bộ hoặc lên database để vẽ biểu đồ và cho phép hẹn giờ chạy quạt.
- [ ] **Nạp Firmware từ xa (OTA):** Nhấn nút trên App để mạch tự tải code mới từ Internet về tự nâng cấp.
