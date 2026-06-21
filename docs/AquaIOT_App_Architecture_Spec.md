# ĐẶC TẢ CHI TIẾT: KIẾN TRÚC PHẦN MỀM ỨNG DỤNG FLUTTER (SOFTWARE ARCHITECTURE SPEC)

Tài liệu này định nghĩa toàn bộ khung sườn phần mềm (Software Architecture), các lớp dịch vụ (Service Layers), luồng dữ liệu (Data Flow) và quản lý trạng thái (State Management) cho dự án ứng dụng di động AquaIOT (Flutter). Mục tiêu là xây dựng một kiến trúc vũng chắc, không giật lag, dễ dàng mở rộng, đáp ứng chính xác 100% các yêu cầu từ Đặc tả Logic và Đặc tả UI/UX.

---

## 1. MÔ HÌNH KIẾN TRÚC TỔNG THỂ (CLEAN ARCHITECTURE & FEATURE-FIRST)

Dự án áp dụng mô hình **Feature-First Architecture** kết hợp với các nguyên lý của **Clean Architecture** để đảm bảo khả năng tách biệt hoàn toàn giữa Logic kết nối thiết bị phần cứng (MQTT/UDP) và Giao diện người dùng (UI).

### 1.1. Cấu trúc thư mục cốt lõi (Folder Structure)

```text
lib/
 ├── core/                     # Lõi dùng chung của toàn bộ ứng dụng
 │    ├── constants/           # Hằng số (Colors, Typography, Topic Names, Thresholds)
 │    ├── network/             # Lớp mạng (UDP Socket, MQTT Client)
 │    ├── storage/             # Lớp lưu trữ cục bộ (Hive, Flutter Secure Storage)
 │    ├── utils/               # Công cụ (AES Encryption, DateFormatter, LUT Helpers)
 │    └── theme/               # Cấu hình giao diện (Light/Dark mode)
 │
 ├── features/                 # Chia theo từng tính năng nghiệp vụ độc lập
 │    ├── onboarding/          # Luồng Setup mạng, UDP Config, Quét mã QR
 │    ├── dashboard/           # Giao diện màn hình chính, thẻ cảm biến
 │    ├── control/             # Logic điều khiển Relay, Kịch bản (Scenes)
 │    ├── alerts/              # Lịch sử cảnh báo, Push Notifications
 │    └── settings/            # Cài đặt phân quyền Admin/Worker, Hẹn giờ
 │
 ├── providers/                # Global State Providers (Riverpod)
 │    ├── app_state_provider.dart    # Quản lý vòng đời ứng dụng (Foreground/Background)
 │    └── device_state_provider.dart # Trạng thái kết nối (Online/Offline/LWT)
 │
 └── main.dart                 # Entry point, khởi tạo Hive, MQTT, FCM
```

---

## 2. QUẢN LÝ TRẠNG THÁI (STATE MANAGEMENT - RIVERPOD)

AquaIOT sử dụng thư viện **Riverpod** (thế hệ mới của Provider) để quản lý luồng dữ liệu thời gian thực. Riverpod giúp triệt tiêu hoàn toàn lỗi `NullPointerException` lúc biên dịch và tối ưu hóa việc vẽ lại (re-render) trên thiết bị.

### 2.1. Quy tắc sống còn khởi tạo Riverpod (ProviderScope)
Khác với `setState` hay các cơ chế truyền thống, toàn bộ cây Widget của ứng dụng Flutter khi sử dụng Riverpod bắt buộc phải được bọc trong một rào chắn `ProviderScope()` tại hàm `runApp()` ở file `main.dart`. Nếu bỏ quên lớp bọc này, ứng dụng sẽ lập tức văng lỗi màn hình đỏ (No ProviderScope found) ngay khi bất kỳ Widget nào cố gắng đọc State.

### 2.2. Phân mảnh trạng thái (Atomic States)
Tuyệt đối không gộp toàn bộ dữ liệu vào một State duy nhất. Việc chia nhỏ (Atomic) giúp giao diện chỉ re-render những phần tử thực sự thay đổi:
*   `TelemetryProvider`: Lắng nghe gói tin từ topic `telemetry`. Chỉ re-render khu vực 3 thẻ cảm biến (Oxy, pH, Temp). Tích hợp logic kiểm tra quá hạn (Time-skew).
*   `RelayStateProvider`: Lắng nghe trạng thái 6 rơ-le từ topic `status`. Chịu trách nhiệm chuyển đổi nút từ `LOADING` sang `ON/OFF`.
*   `ConfigStateProvider`: Lắng nghe gói tin cấu hình ngưỡng từ topic `aqua/config/{device_id}` (với cờ Retain=true) để vẽ lại các thanh định vị ngưỡng bảo vệ trên giao diện đồ thị, đồng bộ hóa hoàn toàn giữa Admin và Worker.
*   `PowerWarningProvider`: Lắng nghe biến `IsLostElectric`. Khi biến này chuyển sang 1, Provider phát tín hiệu khóa toàn bộ nút bấm ở `RelayStateProvider` và hiện thanh pin dự phòng.

### 2.3. Khắc phục "Bóng ma Socket" bằng Lifecycle Watchdog
*   **Vấn đề:** Khi App chạy nền (Background), HĐH sẽ đóng băng kết nối TCP của MQTT, nhưng thư viện không nhận ra ngay khi mở lại (Resume), gây hiện tượng "chạm nút không phản hồi".
*   **Giải pháp:** `AppStateProvider` chịu trách nhiệm lắng nghe sự kiện vòng đời hệ điều hành (AppLifecycleState). Ngay khi nhận sự kiện `resumed`, Provider này lập tức gọi hàm ép buộc làm mới kết nối mạng (Force-reconnect / Ping) ở lớp MQTT Client thay vì chờ cơ chế auto-reconnect thụ động, đảm bảo giao diện luôn tương tác được ngay khi người dùng mở lại điện thoại.

### 2.4. Xử lý "Bóng Ma Giao Diện" bằng StateNotifier
Các nút bấm điều khiển sử dụng `StateNotifier` hoặc `AsyncNotifier` để duy trì trạng thái 3 chiều:
1.  **Dữ liệu thực (Real state):** Đọc từ Hive/MQTT.
2.  **Dữ liệu chờ (Optimistic/Loading state):** Trạng thái tạm thời khi người dùng vừa vuốt Slide-to-confirm hoặc bấm nút.
3.  **Hết hạn (Timeout state):** Nếu quá 5 giây (đơn lẻ) hoặc 10 giây (Kịch bản) không nhận được `STATUS_UPDATE`, Provider tự động `revert` (hủy lệnh) và trả về "Dữ liệu thực" lưu trữ gần nhất.

### 2.5. Tránh bẫy treo giao diện (Infinite Loading) ở các API Lịch sử
Đối với các tính năng lấy dữ liệu lịch sử bằng REST API (đồ thị, nhật ký sự kiện), môi trường mạng chập chờn đầm tôm sẽ rất dễ gây timeout.
*   **Quy tắc Code:** Bắt buộc sử dụng `FutureProvider` của Riverpod.
*   **Xử lý trọn vẹn 3 trạng thái:** Tầng UI (Widget) phải luôn luôn map đầy đủ hàm `.when()`:
    *   `data`: Vẽ đồ thị / Hiển thị danh sách.
    *   `loading`: Hiển thị Skeleton loading mờ.
    *   `error`: **Bắt buộc xử lý.** Khi gọi API bị timeout hoặc mất mạng, trả về một Widget hiển thị thông báo đứt kết nối kèm nút bấm `[Chạm để Thử lại]`. Tuyệt đối không để vòng tròn Spinner quay vô chậm trên màn hình.

---

## 3. LỚP GIAO TIẾP MẠNG & THIẾT BỊ (NETWORK & DEVICE LAYER)

### 3.1. Giao thức cục bộ UDP (Onboarding Mode)
*   **Thư viện:** `udp` hoặc `socket_io_client`.
*   **Nhiệm vụ:** Tìm kiếm thiết bị (Ping/Pong) qua cổng `8888` và cấu hình mật khẩu WiFi.
*   **Bảo mật:** Tích hợp bộ mã hóa `encrypt` (AES) tại thư mục `core/utils/` để mã hóa chuỗi cấu hình (SSID, Password lấy từ Form) trước khi bắn UDP unicast xuống mạch. Khóa giải mã bí mật được đọc ra từ mã QR ở "Bước 0".

### 3.2. Giao thức thời gian thực MQTT (Telemetry Mode)
*   **Thư viện:** `mqtt_client`.
*   **Cấu hình kết nối (Connection Manager):**
    *   Giữ kết nối tự động (Auto-reconnect).
    *   Gửi tin nhắn Ping/KeepAlive định kỳ mỗi 60 giây.
    *   Tự động subscribe các topic `telemetry`, `status`, `alerts` ngay khi connection thành công.
*   **Cơ chế QoS & Di chúc:** Lệnh bật/tắt rơ-le gửi với `QoS = 1`. Client lắng nghe bản tin `{"status": "offline"}` từ MQTT Broker để kích hoạt trạng thái **LWT Offline State (Màn hình xám mờ)**.

### 3.3. Giải mã nhị phân (Protobuf Decoder)
*   **Thư viện:** `protobuf`.
*   **Lợi ích:** Các bản tin telemetry được ESP32 nén thành mảng byte để chống nhiễu và tiết kiệm băng thông. Flutter sử dụng file `.pb.dart` (được sinh ra từ file cấu trúc gốc) để giải mã mảng byte này thành Object trực quan trong mili-giây.

### 3.4. Luồng truyền tải OTA tối ưu (OTA HTTP/MQTT Hybrid)
*   **Vấn đề (Nút thắt cổ chai MQTT):** Việc cố đẩy file firmware ESP32 `.bin` dung lượng lớn (~1.5MB) qua MQTT là sai mục đích sử dụng giao thức, sẽ gây nghẽn Broker và bị ngắt kết nối.
*   **Giải pháp kiến trúc lai:**
    1. App Flutter đẩy file firmware `.bin` lên một Server lưu trữ đám mây (Firebase Storage / AWS S3).
    2. Server trả về một **Direct HTTP Download Link**.
    3. App nén link này vào một gói MQTT siêu nhẹ gửi cho thiết bị: `{"cmd": "update_ota", "url": "https://..."}`.
    4. ESP32 nhận link, tự khởi tạo HTTP Client để tải trực tiếp file về từ Cloud, nhường đường truyền MQTT lại cho telemetry.

---

## 4. CƠ CHẾ LƯU TRỮ VÀ BẢO MẬT (STORAGE & SECURITY)

### 4.1. Bộ nhớ đệm tốc độ cao (Hive NoSQL)
*   **Thư viện:** `hive_flutter`.
*   **Nhiệm vụ:** Lưu trữ toàn bộ chỉ số cảm biến (`latest_telemetry`), cấu hình ngưỡng bảo vệ (`latest_config`), và trạng thái thiết bị cuối cùng. Việc lưu trữ cấu hình giúp tài khoản Worker vẫn thấy được các đường vạch ngưỡng trên đồ thị ngay cả khi khởi động App trong môi trường mất mạng hoàn toàn.
*   **Cơ chế khởi tạo an toàn (Splash Screen Barrier):** Việc mở hộp dữ liệu `Hive.openBox()` là một tác vụ bất đồng bộ (Asynchronous) cần thời gian đọc từ ổ cứng cứng điện thoại. Để tránh lỗi **Race Condition** (lỗi `HiveError: Box not found` gây sập app ngay lập tức), ứng dụng bắt buộc phải đi qua một **Màn hình Splash (Splash Screen)**. Màn hình này sẽ sử dụng lệnh `await` để chờ toàn bộ quá trình khởi tạo Hive và nạp Secure Storage hoàn tất 100% rồi mới cho phép chuyển hướng (navigate) vào Dashboard để gọi `Hive.box('aqua_data').get()`.

### 4.2. Bảo mật thông tin nhạy cảm (Secure Storage)
*   **Thư viện:** `flutter_secure_storage`.
*   **Dữ liệu được lưu:** 
    *   Mật khẩu MQTT Broker (Password).
    *   Khóa giải mã AES của thiết bị (Lấy từ QR code).
    *   Token định danh phân quyền (Admin/Worker).

---

## 5. DỊCH VỤ CHẠY NỀN VÀ THÔNG BÁO (BACKGROUND & NOTIFICATIONS)

### 5.1. Firebase Cloud Messaging (FCM)
*   Vì ứng dụng di động sẽ bị hệ điều hành "giết" (kill) khi chạy nền để tiết kiệm pin, MQTT connection sẽ không thể duy trì 24/7.
*   **Giải pháp kiến trúc:**
    *   Ứng dụng Flutter tích hợp thư viện `firebase_messaging`.
    *   Node-RED Backend trên Cloud đóng vai trò "Kẻ canh gác" (Watchdog). Khi quét thấy `IsLostElectric == 1`, Backend trực tiếp gọi API của FCM.
    *   FCM đánh thức điện thoại và hiển thị thông báo đẩy (Push Notification) cảnh báo mất điện ngay cả khi App AquaIOT đang đóng.

### 5.2. Chống dội bom tin nhắn (Debouncing Filter)
*   Backend Node-RED kết hợp với Giao diện ứng dụng để loại bỏ các cảnh báo nhiễu. App Flutter chỉ hiển thị cảnh báo đẩy tối đa 1 lần/3 phút nếu điện lưới nhấp nháy, giúp người dùng không hoang mang.

---

## 6. XỬ LÝ TOÁN HỌC TRÊN UI (UI MATHEMATICS & LOOK-UP TABLES)

### 6.1. Thuật toán xử lý nội suy Pin (LUT)
Do đặc tuyến xả pin không tuyến tính, tầng UI (tại `core/utils/battery_lut.dart`) phải sử dụng mảng nội suy để biến đổi:
```dart
double calculateBatteryPercentage(double voltage) {
  if (voltage >= 4.20) return 100.0;
  if (voltage >= 4.00) return 80.0;
  if (voltage >= 3.80) return 60.0;
  if (voltage >= 3.70) return 40.0; // Điểm uốn
  if (voltage >= 3.50) return 20.0;
  if (voltage <= 3.40) return 5.0; // Cảnh báo đỏ
  return 0.0;
}
```

### 6.2. Tính toán độ trễ (Time-skew Validation)
*   Tầng UI kiểm tra thời điểm nhận gói tin cuối cùng.
*   $\Delta t = DateTime.now().difference(last_timestamp).inSeconds$
*   Nếu $\Delta t > 60$ giây, Provider ra lệnh mờ đi các thẻ cảm biến và hiển thị Spinner như đã quy định trong file UI/UX Strategy.

---
*Phiên bản kiến trúc phần mềm v1.3 - Cập nhật quy tắc ProviderScope.*
