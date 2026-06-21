# ĐẶC TẢ CHI TIẾT: LUỒNG LOGIC CỐT LÕI (CORE LOGIC) - AQUAIOT APP

Tài liệu này đi sâu vào logic vận hành của ứng dụng, tập trung vào việc xử lý các tình huống thực tế tại hiện trường (nhiễu, mất mạng, quá tải CPU).

---

## 1. QUẢN LÝ TRẠNG THÁI MẠNG (NETWORK STATE MACHINE)

App sử dụng một máy trạng thái (FSM) để quản lý việc kết nối, tránh xung đột giữa chế độ LAN và WAN.

### 1.1. Các trạng thái mạng (Network States)
*   **DISCONNECTED:** Không có bất kỳ kết nối nào (WiFi/Mobile off).
*   **LOCAL_AP_CONNECTED:** Đang kết nối vào WiFi phát ra từ ESP32 (Không có Internet).
*   **TRANSITIONING:** Trạng thái quá độ (Vừa ngắt AP, đang chờ điện thoại tìm lại mạng nhà/4G).
*   **STABLE_INTERNET:** Đã có Internet và đường truyền ổn định. Trong trạng thái này, dựa vào biến telemetry `IsLostElectric`, App sẽ phân tách thành 2 chế độ hiển thị:
    *   **Chế độ Pin dự phòng (`IsLostElectric == 1`):** Hiển thị icon cảnh báo mất điện và giá trị điện áp pin (`voltage_pin`). **Khóa cứng (disable)** toàn bộ nút điều khiển 6 Relay và Kịch bản (Scenes) nhằm bảo vệ năng lượng pin dự phòng của ESP32 (ngăn hao tổn do cuộn hút rơ-le) và ngăn thao tác vô ích khi tải công suất lớn không thể chạy.
    *   **Chế độ Khôi phục Điện lưới (`IsLostElectric == 0`):** Hoạt động đầy đủ tính năng. **Lưu ý an toàn:** Khi biến vừa chuyển từ 1 về 0, dòng điện ngoài đầm thường chập chờn. App bắt buộc giữ các nút bấm ở trạng thái `LOADING` trong 3 giây để chờ dòng điện ổn định. Sau đó, trạng thái bật/tắt của 6 nút phải được đồng bộ 100% theo gói tin `STATUS_UPDATE` thực tế từ mạch gửi lên, tuyệt đối không tự ý khôi phục theo bộ nhớ đệm cũ.

### 1.2. Logic Chuyển giao (Handover Logic)
1.  **Kết thúc Mode 1:** Sau khi nhận `AQUA_CONFIG_SUCCESS` qua UDP.
2.  **Action:** App chủ động gọi `socket.close()` và `disconnectWifi()`.
3.  **UI Transition:** Hiện màn hình "Bridge" với thông báo: *"Đang khởi động lại thiết bị. Vui lòng đợi trong khi điện thoại tìm lại kết nối Internet..."* (Timeout 15s).
4.  **Verification:** App dùng `ConnectivityPlus` kết hợp với lệnh `ping` (ví dụ tới `8.8.8.8`) để xác nhận Internet đã thông suốt. Sau đó kích hoạt luồng MQTT.
5.  **Trạng thái chờ thiết bị (WAITING_FOR_DEVICE_ONBOARD):** App giữ kết nối MQTT và đợi bản tin status đầu tiên từ thiết bị (Timeout 30s).
    *   **Thành công (nhận được tin nhắn):** Chuyển sang `STABLE_INTERNET` và hiện Dashboard.
    *   **Thất bại (hết 30s không nhận được tin):** Báo lỗi *"Thiết bị không thể kết nối mạng. Vui lòng kiểm tra lại tên mạng/mật khẩu"* và đẩy người dùng quay lại Form cấu hình mạng.

---

## 2. CƠ CHẾ GIAO TIẾP UDP (MODE 1) - BẢO MẬT VÀ CHỐNG NHIỄU CÔNG NGHIỆP

Để bảo vệ thông tin mạng nội bộ và đối phó với nhiễu EMI từ động cơ sục khí, App áp dụng cơ chế kích hoạt đồng bộ, mã hóa và thuật toán lùi thời gian.

### 2.1. Kích hoạt Mạch phát Mạng cục bộ (AP Mode Trigger)
*   **Nguyên lý kích hoạt trên ESP32:** ESP32 mặc định tìm cấu hình WiFi cũ trong NVS để kết nối (Mode 2). Để ép mạch bật trạm phát WiFi cục bộ (Mode 1), thiết bị hỗ trợ 2 phương thức kích hoạt song song:
    1.  **Mẹo Nguồn điện (Power-cycling):** Bật/tắt nguồn thiết bị liên tục **3 lần** (mỗi lần cách nhau dưới 3 giây). Chip sẽ nhận diện chu kỳ và tự kích hoạt trạm phát AP cục bộ.
    2.  **Nút bấm Vật lý (BOOT Button):** Nhấn giữ nút `BOOT` trên mạch trong **3 giây**. Đèn LED trạng thái màu xanh lá chuyển sang nháy chậm (1.5s/nhịp) báo hiệu AP đã sẵn sàng.
*   **Đồng bộ trên App:** Màn hình cài đặt của App Flutter phải hiển thị hướng dẫn trực quan bằng hình vẽ động mô tả 2 thao tác này, giúp người nuôi tự kích hoạt đồng bộ trước khi bấm nút kết nối UDP.

### 2.2. Bảo mật Gói tin Cấu hình (Encryption)
*   **Vấn đề:** Giao thức UDP mặc định truyền dữ liệu dạng Plaintext, tiềm ẩn nguy cơ lộ mật khẩu WiFi khi truyền trong mạng nội bộ.
*   **Giải pháp:** App Flutter phải thực hiện mã hóa (ví dụ: AES-128/256 hoặc mã hóa nhị phân custom) toàn bộ chuỗi thông tin (SSID, Password) trước khi đóng gói gửi qua UDP. Phía ESP32 sẽ dùng chung một Secret Key để giải mã.

### 2.3. Thuật toán Exponential Backoff + Jitter
*   **Nguyên tắc:** Nếu không nhận được `PONG` hoặc `SUCCESS`, App sẽ thử lại theo chu kỳ tăng dần:
    *   **Lần 1:** Chờ 1s + $random(200ms)$.
    *   **Lần 2:** Chờ 2s + $random(400ms)$.
    *   **Lần 3:** Chờ 4s + $random(800ms)$.
*   **Mục tiêu:** Cho phép `AdcReaderTask` của ESP32 xử lý xong các chu kỳ tính toán True RMS mà không bị ngắt quãng bởi dồn dập gói tin UDP mức ưu tiên thấp.

### 2.4. Luồng xử lý lỗi hướng dẫn (Guided Fallback)
Nếu sau 3 lần thử vẫn thất bại:
1.  **Dừng retry.**
2.  **Hiển thị Bottom Sheet hướng dẫn:**
    *   *Bước 1:* Thực hiện lại thao tác Bật/Tắt nguồn 3 lần hoặc giữ nút BOOT 3 giây để đảm bảo đèn xanh đang nháy chậm.
    *   *Bước 2:* Đảm bảo điện thoại cách mạch không quá 2 mét.
    *   *Bước 3:* Tắt/Bật lại WiFi trên điện thoại và thử lại.

---

## 3. QUẢN LÝ DỮ LIỆU TELEMETRY (MODE 2) - TỐI ƯU BỘ NHỚ

Phân rã luồng dữ liệu để tránh làm phình bộ nhớ và tăng tốc độ hiển thị.

### 3.1. Luồng dữ liệu Dashboard (Real-time)
*   **MQTT Topic:** `aqua/telemetry/{device_id}`
*   **Payload:** Protobuf (Nanopb).
*   **Processing:**
    1.  Nhận gói tin MQTT.
    2.  Giải mã Protobuf sang Dart Object.
    3.  **Hive Write:** `box.put('latest_${device_id}', data)`. (Phân định theo ID thiết bị để tránh ghi đè dữ liệu giữa nhiều khu vực, lưu duy nhất 1 bản ghi mới nhất cho mỗi ID).
    4.  **UI Notify:** Dashboard cập nhật giá trị mới từ Hive theo từng ID tương ứng.
*   **Xử lý Dữ liệu Quá hạn (Time-skew Validation):** Khi mở App, thực hiện kiểm tra theo thứ tự 2 bước:
    *   **Bước 1 - Kiểm tra Null (Bảo vệ khởi động):** Đọc Hive Box theo key `latest_${device_id}`. Nếu giá trị là `null` (người dùng mới cài App, chưa có dữ liệu): **Bỏ qua toàn bộ bước tính toán $\Delta t$**, hiển thị màn hình chờ kết nối trống và đợi gói tin MQTT đầu tiên đổ về mới ghi vào Hive. Tránh hoàn toàn lỗi `Null Pointer Exception` gây sập App.
    *   **Bước 2 - Kiểm tra Thời gian (Nếu dữ liệu tồn tại):** Tính $\Delta t = t_{\text{current}} - t_{\text{timestamp}}$.
        *   **$\Delta t \le 1 \text{ phút}$:** Hiển thị dữ liệu bình thường.
        *   **$\Delta t > 1 \text{ phút}$:** Làm mờ các chỉ số cảm biến (Opacity 0.5) hoặc hiện dấu `--`, kèm biểu tượng loading ngầm cho đến khi nhận được gói tin MQTT mới nhất. Đảm bảo người dùng không đưa ra quyết định sai dựa trên dữ liệu cũ.

### 3.2. Luồng dữ liệu Biểu đồ (Historical Data)
*   **Cơ chế:** On-demand (Chỉ lấy khi cần).
*   **Protocol:** REST API (HTTPS GET).
*   **Processing:**
    1.  User vào màn hình Biểu đồ.
    2.  App gọi API lên Cloud lấy mảng dữ liệu (ví dụ: 100 điểm dữ liệu cuối).
    3.  Lưu vào biến cục bộ trong RAM.
    4.  Vẽ biểu đồ.
    5.  **Exit:** Khi user thoát màn hình, biến RAM tự động bị xóa. **Tuyệt đối không lưu vào Hive.**

### 3.3. Luồng Đồng bộ Cấu hình Ngưỡng (Config Sync - Admin/Worker)
*   **Vấn đề:** Khi Admin thay đổi ngưỡng cảnh báo (Oxy, dòng điện) và bắt xuống NVS của ESP32, App của Nhân viên (Worker) không tự động biết và sẽ hiển thị sai ngưỡng cũ. Nếu Worker đang offline (hết pin, mất mạng, đóng App) lúc Admin đổi cấu hình, gói tin truyền đi dạng tức thời sẽ bị thất lạc vĩnh viễn.
*   **Giải pháp - Kênh Config với cờ Retain:**
    1.  Sau khi `PowerManagerTask` (ESP32) ghi cấu hình mới vào NVS thành công, thiết bị phát ngay gói tin xác nhận lên topic riêng: `aqua/config/{device_id}` với cờ **`Retain = true`**.
    2.  Broker sẽ lưu trữ gói cấu hình mới nhất này làm dữ liệu tĩnh. Bất kể khi nào App của Worker kết nối mạng trở lại, Broker sẽ lập tức tự động đẩy gói tin được giữ (retained message) này xuống.
    3.  Tất cả App của mọi người dùng đang làm việc với thiết bị đó (cả Admin và Worker) đều subscribe topic `aqua/config/{device_id}` này.
    4.  Ngay khi nhận được gói tin, App cập nhật lại bộ ngưỡng hiển thị trên giao diện đồng thời ghi vào Hive để lưu bền vững (đảm bảo offline vẫn đúng ngưỡng).
*   **Tóm tắt luồng:** `Admin App` -> `MQTT Publish Command` -> `ESP32 (PowerManagerTask ghi NVS)` -> `MQTT Publish Config (Retain=true)` -> `aqua/config/{device_id}` -> `Broker lưu trữ` -> `Đẩy xuống Worker App ngay khi online trở lại`.

---

## 4. CƠ CHẾ ĐIỀU KHIỂN RƠ-LE (FEEDBACK LOOP)

Đảm bảo trạng thái trên App luôn khớp với trạng thái thực của phần cứng và triệt tiêu hoàn toàn nguy cơ xung đột điều khiển.

1.  **User Action:** Nhấn nút điều khiển đơn lẻ (bật máy bơm, sục khí) hoặc Kích hoạt "Kịch bản" tổng.
2.  **App:** Chuyển phần tử giao diện tương ứng sang trạng thái `LOADING`. Gửi lệnh MQTT (QoS=1).
3.  **ESP32:** Thực hiện đóng Relay -> Gửi tin nhắn MQTT `STATUS_UPDATE`.
4.  **App:** Nhận `STATUS_UPDATE` -> Chuyển nút sang `ON`.
5.  **Khóa cứng giao diện khi chạy Kịch bản (Interlocking Controls):**
    *   **Rủi ro:** Khi kích hoạt kịch bản tổng, ESP32 thực hiện thuật toán Khởi động mềm (Inrush Delay 1.5s/relay). Nếu người dùng bấm chen ngang một nút đơn lẻ trong 10-12s này, luồng phản hồi trạng thái sẽ bị loạn, gây nhảy nút liên tục trên UI.
    *   **Giải pháp:** Ngay khi kích hoạt Kịch bản tổng, App **khóa cứng và chuyển toàn bộ 6 nút điều khiển đơn lẻ cùng tất cả nút kịch bản khác về trạng thái LOCKED/LOADING**. Người dùng không thể bấm bất cứ nút nào cho đến khi kết thúc thời gian chờ 10-12 giây hoặc nhận đủ toàn bộ trạng thái phản hồi `STATUS_UPDATE` từ thiết bị.
6.  **Timeout Động (Dynamic Timeout):**
    *   **Điều khiển đơn lẻ:** Thời gian chờ tối đa **5 giây**.
    *   **Kích hoạt Kịch bản (Scenes):** Thời gian chờ tối đa **10 - 12 giây** (bảo vệ bằng bộ đệm vô hiệu hóa giao diện ở bước 5).
    *   Nếu hết thời gian chờ không có phản hồi, App tự động mở khóa giao diện, hiện thông báo lỗi: *"Không thể điều khiển kịch bản/thiết bị. Vui lòng kiểm tra kết nối."* và trả các nút bấm về trạng thái thực tế gần nhất lưu trong Hive.

---

## 5. CẢNH BÁO KHẨN CẤP VÀ GIÁM SÁT TRẠNG THÁI (LWT & FCM)

Để đảm bảo App luôn phản ánh đúng trạng thái thực tế và người dùng nhận được cảnh báo ngay cả khi đóng App, kiến trúc tích hợp thêm các cơ chế sau:

### 5.1. Quản lý trạng thái Sống/Chết bằng LWT & Trạng thái Online
*   **Cơ chế LWT Mới (Hộp đen cạn năng lượng):** Do ESP32 chạy Full Speed bằng pin khi mất điện, năng lượng sẽ cạn nhanh. Bản tin Di chúc (LWT) tại topic `aqua/status/{device_id}` với payload `{"status": "offline"}` nay đóng vai trò là "Hộp đen cạn năng lượng".
*   **Luồng xử lý sập nguồn (Offline):** LWT sẽ tự động kích hoạt khi viên pin dự phòng cạn sạch hoàn toàn khiến chip sụp nguồn đột ngột (Brownout), hoặc khi mạng WiFi trang trại sập hoàn toàn. Khi nhận được LWT, giao diện App lập tức chuyển sang chế độ xám (Offline) báo hiệu hệ thống mất liên lạc.
*   **Luồng xử lý hồi phục (Online):** Ngay khi ESP32 có nguồn điện trở lại (hoặc kết nối lại mạng thành công), hành động đầu tiên của tác vụ truyền thông trên ESP32 là **chủ động gửi bản tin `{"status": "online"}`** lên chính topic `aqua/status/{device_id}`.
*   **Trên App:** Khi App kết thúc trạng thái chờ quá độ `WAITING_FOR_DEVICE_ONBOARD` hoặc đang hiển thị màn hình xám, chỉ khi nhận được payload `{"status": "online"}` từ topic này, App mới chính thức mở khóa giao diện hoàn toàn và khôi phục hiển thị bình thường.

### 5.2. Thông báo đẩy độc lập qua FCM (Quét biến IsLostElectric & Chống dội bom tin nhắn)
*   **Vấn đề:** Kết nối MQTT bị ngắt khi chạy nền/tắt, cần dùng FCM. Tuy nhiên, điện lưới vùng đầm tôm thường xuyên chập chờn, chớp tắt liên tục trong thời gian ngắn, gây rác tin nhắn cảnh báo (Push Notification Spam).
*   **Giải pháp & Bộ lọc Chống lặp (Anti-spam Debounce Filter):**
    1.  Cloud Backend (Bot Server/Node-RED) liên tục quét biến dữ liệu `IsLostElectric` từ luồng telemetry của thiết bị.
    2.  **Bộ lọc thời gian 3 phút (Debounce Filter):** Khi phát hiện trạng thái thay đổi sang mất điện lưới (`IsLostElectric` chuyển từ `0` sang `1`), Server kiểm tra mốc thời gian gửi cảnh báo trước đó của ID thiết bị đó. **Chỉ cho phép gọi Firebase API bắn thông báo đẩy tối đa 1 lần trong vòng 3 phút**. Mọi sự thay đổi chớp nháy sau đó trong khoảng thời gian này sẽ bị Server bỏ qua.
    3.  Firebase (FCM) đẩy duy nhất một Push Notification chất lượng xuống điện thoại.
    4.  Người dùng nhận thông báo an tâm: *"Cảnh báo: Đầm tôm mất điện lưới! Hệ thống đã chuyển sang chạy bằng pin dự phòng và đang bỏ qua chập chờn nguồn (nếu có)"*.

---
*Phiên bản đặc tả chi tiết v1.4 - Logic tối ưu công nghiệp. Sẵn sàng thiết kế Giao diện (UI/UX).*
