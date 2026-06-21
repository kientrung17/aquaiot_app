# TƯ VẤN THIẾT KẾ LOGIC VÀ GIAO DIỆN APP AQUAIOT (PHỐI HỢP VỚI KIẾN TRÚC V8)

Tài liệu này tổng hợp các đề xuất về luồng logic, trải nghiệm người dùng (UX) và kiến trúc phần mềm cho ứng dụng Flutter, nhằm tương thích tối đa với hệ thống phần cứng AquaIOT V8 (Industrial Grade).

---

## 1. LUỒNG LOGIC CỐT LÕI (DUAL-MODE ARCHITECTURE)

App cần xử lý linh hoạt giữa hai môi trường mạng để đảm bảo tính sẵn sàng và dễ dàng cài đặt.

### 1.1. Chế độ Local (UDP LAN Discovery & Config)
*   **Mục tiêu:** Cấu hình thiết bị mới mà không cần Internet.
*   **Luồng xử lý:**
    1.  User kết nối vào WiFi AP của ESP32.
    2.  App gửi **UDP Broadcast (Port 8888)**: `AQUA_DISCOVERY_PING`.
    3.  Lắng nghe phản hồi `PONG` để lấy ID và IP thiết bị.
    4.  Giao diện hiện form nhập SSID/Pass của mạng nhà.
    5.  Gửi **UDP Unicast** lệnh `AQUA_CONFIG`.
    6.  Xác nhận thành công và yêu cầu thiết bị khởi động lại.
*   **Phản biện/Cần tối ưu:** Làm sao để xử lý nhiễu hoặc mất gói UDP? (Giải pháp: Retry mechanism 3-5 lần).

### 1.2. Chế độ Cloud (MQTT + Protobuf Telemetry)
*   **Mục tiêu:** Giám sát và điều khiển từ xa qua Internet.
*   **Luồng xử lý:**
    1.  App kết nối MQTT Broker với thông tin định danh người dùng.
    2.  **Subscribe** các topic: `telemetry`, `alerts`, `status`.
    3.  **Decode Protobuf:** Sử dụng thư viện Protobuf để giải mã dữ liệu nhị phân từ ESP32 nhằm tiết kiệm băng thông và tăng tốc độ xử lý.
    4.  **Publish** lệnh điều khiển rơ-le với QoS = 1 để đảm bảo lệnh được gửi tới thiết bị.

---

## 2. CHIẾN LƯỢC GIAO DIỆN (UI/UX STRATEGY)

Giao diện phải được thiết kế theo hướng **"Priority-Driven"** (Dựa trên mức độ ưu tiên), tương đồng với RTOS trên thiết bị.

### 2.1. Phân cấp Dashboard (Màn hình chính)
*   **Cấp 1 - Cảnh báo (Critical):** Hiển thị lỗi Mất điện, Quá dòng, Mất pha. Sử dụng hiệu ứng chớp đỏ hoặc Popup chặn thao tác khi có sự cố nghiêm trọng.
*   **Cấp 2 - Chỉ số môi trường (Real-time):** Oxy hòa tan, Nhiệt độ, pH. Hiển thị dạng số to kèm màu sắc trạng thái (Xanh: Tốt, Vàng: Ngưỡng, Đỏ: Nguy hiểm).
*   **Cấp 3 - Điều khiển (Action):** Công tắc 6 Relay. Nút bấm phải có phản hồi thị giác (Loading state) khi lệnh đang được gửi đi.

### 2.2. Trạng thái kết nối (Connection Awareness)
*   **Online:** Mọi tính năng hoạt động bình thường.
*   **Offline:** Mờ các nút điều khiển, hiển thị thời gian cập nhật cuối cùng.
*   **Local Mode:** Hiển thị biểu tượng "Kết nối trực tiếp" khi đang cấu hình qua LAN.

---

## 3. KIẾN TRÚC PHẦN MỀM ĐỀ XUẤT (FLUTTER)

### 3.1. Quản lý trạng thái (State Management)
*   Sử dụng **Riverpod** hoặc **BLoC** để tách biệt logic xử lý mạng và logic hiển thị.
*   **Atomic States:** Chia nhỏ state (VD: `OxyProvider`, `RelayStateProvider`) để tối ưu hóa việc re-render.

### 3.2. Cấu trúc thư mục (Feature-First)
```text
lib/
 ├── core/
 │    ├── network/ (MQTT Client, UDP Socket, Protobuf Decoder)
 │    └── constants/ (Topic names, Thresholds)
 ├── features/
 │    ├── dashboard/ (Màn hình chính, Widget cảm biến)
 │    ├── config/ (Luồng setup WiFi UDP)
 │    └── alerts/ (Lịch sử báo động, Nhật ký)
 └── main.dart
```

---

## 4. CÁC ĐIỂM CẦN PHẢN BIỆN & THẢO LUẬN

1.  **Cơ chế ACK Điều khiển:** Khi App nhấn nút Bật Relay, chúng ta nên đợi phản hồi MQTT từ ESP32 rồi mới đổi trạng thái nút trên App, hay đổi trạng thái nút ngay lập tức và revert nếu lỗi?
2.  **Đồ thị lịch sử:** Nên lấy dữ liệu lịch sử từ Database trên Cloud (Firebase/InfluxDB) hay App tự lưu trữ một phần dữ liệu khi đang mở?
3.  **Bảo mật:** Làm sao để ngăn chặn người lạ kết nối vào UDP LAN để đổi cấu hình thiết bị? (Cần Password/Secret key khi cấu hình).
4.  **Scene Logic:** Kịch bản "Cho cá ăn" (tắt sục khí, bật đèn) nên để App gửi 6 lệnh MQTT riêng lẻ hay gửi 1 lệnh "Scenario ID" để ESP32 tự xử lý? (Khuyến nghị: ESP32 tự xử lý để đảm bảo đồng bộ).

---
*Bản thảo v1.0 - Sẵn sàng thảo luận.*
