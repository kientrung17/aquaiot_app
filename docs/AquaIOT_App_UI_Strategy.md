# ĐẶC TẢ CHI TIẾT: CHIẾN LƯỢC GIAO DIỆN & TRẢI NGHIỆM NGƯỜI DÙNG (UI/UX STRATEGY) - AQUAIOT APP

Tài liệu này định nghĩa ngôn ngữ thiết kế, sơ đồ phân cấp thông tin, các trạng thái tương tác vi mô (micro-interactions) và luồng màn hình của ứng dụng di động AquaIOT. Mục tiêu là tạo ra một giao diện đẳng cấp công nghiệp (Industrial Grade), trực quan, dễ vận hành dưới ánh nắng mặt trời gắt ngoài đầm tôm và phản ánh chính xác 100% trạng thái logic của phần cứng ESP32 V8.

---

## 1. HỆ THỐNG THẨM MỸ CỦA DỰ ÁN (DESIGN SYSTEM & AESTHETICS)

Ứng dụng hướng tới phong cách **"Modern Industrial Cyberpunk"** pha trộn với **"Sleek Dashboard"**. Giao diện phải mang lại cảm giác công nghệ cao, chính xác, tin cậy và vô cùng trực quan.

### 1.1. Bảng màu tối ưu hóa môi trường (Dual-Theme Palette)
Môi trường đầm tôm đòi hỏi giao diện phải cực kỳ rõ ràng khi sử dụng ngoài trời (độ tương phản cao) và dịu mắt khi giám sát ban đêm.

*   **Màu Nền (Background):**
    *   *Tối (Dark Theme):* Deep Navy (`#0B101D` làm nền chính, `#121A2E` làm nền các thẻ). Mang lại chiều sâu và làm nổi bật các đèn LED chỉ thị.
    *   *Sáng (Light Theme):* Clean Slate (`#F4F6F9` làm nền chính, `#FFFFFF` cho các thẻ). Đảm bảo tính rõ ràng cao dưới ánh nắng chói.
*   **Màu Chỉ thị Trạng thái (Status Colors):**
    *   *Online/Bình thường:* Glowing Neon Green (`#00E676`) - Xanh lá phản quang thể hiện hệ thống vận hành tốt.
    *   *Offline/Sập nguồn:* Cyber Gray (`#78909C`) - Xám trung tính thể hiện trạng thái mất liên lạc.
    *   *Cảnh báo Nguy hiểm (Mất điện, sụt nguồn):* Alert Crimson (`#FF1744`) - Đỏ tươi chớp nháy thu hút sự chú ý tức thì.
    *   *Cảnh báo Ngưỡng:* Amber Gold (`#FFD600`) - Vàng hổ phách cảnh cáo các chỉ số sắp chạm mức nguy hiểm.
*   **Màu Thương hiệu & Cảm biến (Accent Colors):**
    *   *Cảm biến:* Cyber Cyan (`#00E5FF`) - Xanh ngọc công nghệ tạo cảm giác hiện đại.
    *   *Hệ thống:* Royal Blue (`#2979FF`) - Xanh dương điều hướng tạo sự tin cậy.

> [!NOTE]
> **Đặc tính màu ngoài trời:** Chế độ sáng (Light Mode) tăng cường độ tương phản văn bản lên mức `4.5:1` (chuẩn WCAG AA) để tránh lóa mắt dưới ánh nắng trực tiếp.
> **Hiệu ứng thị giác:** Áp dụng phong cách **Glassmorphism** nhẹ (nền kính mờ với viền phát quang mỏng `border-radius: 16px`, `backdrop-filter: blur(10px)`) trên nền tối để tạo chiều sâu và cảm giác cao cấp.

### 1.2. Typography & Phân cấp cỡ chữ (Typography System)
Sử dụng Font chữ **Outfit** (Google Fonts) cho tiêu đề/con số chỉ số để mang lại nét hiện đại, hình khối vuông vức công nghiệp, và font **Inter** cho các văn bản mô tả để tối ưu độ đọc.

| Cấp bậc | Kiểu dáng | Kích cỡ | Trọng lượng | Ứng dụng |
| :--- | :--- | :--- | :--- | :--- |
| **Hero Sensor** | Outfit | 40sp | ExtraBold (800) | Con số Oxy hòa tan, pH, Nhiệt độ |
| **Large Title** | Outfit | 24sp | Bold (700) | Tên thiết bị, Tiêu đề màn hình chính |
| **Card Header** | Inter | 16sp | SemiBold (600) | Tên tải (Relay), tên kịch bản |
| **Body Copy** | Inter | 14sp | Regular (400) | Trạng thái mạng, chỉ số phụ, mô tả |
| **Micro Text** | Inter | 11sp | Medium (500) | Timestamp cập nhật, chỉ số điện áp pin |

---

## 2. PHÂN CẤP DASHBOARD MÀN HÌNH CHÍNH (PRIORITY-DRIVEN DASHBOARD)

Thiết kế Dashboard tuân thủ nghiêm ngặt nguyên lý **RTOS-Priority-Driven** (Giao diện dựa trên mức độ ưu tiên của thiết bị): **Báo động sập trước -> Chỉ số đo sau -> Công tắc vận hành cuối cùng.**

### 2.1. Phân khu 1 - Trung tâm Báo động Khẩn cấp (Critical Area)
*   **Vị trí:** Nằm ở đỉnh cao nhất của Dashboard, nằm ngay dưới Header.
*   **Hành vi hiển thị:** 
    *   **Trạng thái Bình thường:** Ẩn hoàn toàn để tối ưu không gian diện tích màn hình.
    *   **Trạng thái Sự cố (IsLostElectric == 1, Quá dòng, Mất pha):** Xuất hiện Banner màu **Alert Crimson (#FF1744)** với hiệu ứng chớp nháy viền (Pulse Animation) chu kỳ 1.5 giây.
    *   **Nội dung hiển thị:** Biểu tượng ⚠️ khẩn cấp, dòng chữ: *"Cảnh báo: Đầm tôm mất điện lưới! Hệ thống đã tự động khóa điều khiển tải công suất lớn để bảo vệ pin dự phòng."* Kèm thông số điện áp pin `voltage_pin: 3.95V` và thanh Progress Bar.
    *   **Xử lý Đồ họa Thanh Pin (LUT Logic):** Pin Lithium xả phi tuyến tính. Code UI bắt buộc phải sử dụng hàm nội suy (Look-up Table - LUT) để ánh xạ điện áp thô sang phần trăm (%) hiển thị thanh Progress Bar. (Ví dụ: 4.2V = 100%, 3.8V = 60%, 3.4V = 10%). Tuyệt đối không map tỷ lệ tuyến tính để tránh hiện tượng thanh pin tụt giả tạo gây hoang mang.

### 2.2. Phân khu 2 - Chỉ số Môi trường Thời gian thực (Sensor Matrix)
*   Hiển thị dạng lưới 3 thẻ (Card) gồm: **Oxy hòa tan (DO)**, **pH**, và **Nhiệt độ**.
*   **Thiết kế Thẻ cảm biến:**
    *   **Vòng tròn tiến trình (Radial Gauges):** Sử dụng các đường bo cong mảnh phát sáng gradient xung quanh con số sensor chính. Màu sắc của vòng tròn thay đổi theo ngưỡng cài đặt (Xanh: An toàn, Vàng: Ngưỡng cảnh cáo, Đỏ: Nguy hiểm).
    *   **Tương tác Time-skew Validation (An toàn thông tin):**
        *   *Khi $\Delta t \le 1$ phút:* Chỉ số sáng rõ, vòng tròn phát quang nhẹ nhàng (Pulsing Gradient).
        *   *Khi $\Delta t > 1$ phút:* Thẻ cảm biến bị làm mờ đi (`opacity: 0.4`), con số sensor bị thay thế bằng dấu gạch ngang `--`, xuất hiện vòng tròn Spinner quay chậm ở trung tâm thẻ và nhãn phụ chuyển sang màu xám mờ hiển thị: *"Đang đợi gói tin mới (Mất liên lạc từ lúc: {Timestamp_cũ})"*.

### 2.3. Phân khu 3 - Điều khiển kịch bản (Scenes) & 6 Rơ-le (Relay Grid)
*   **Kịch bản nhanh (Scenes):** Thiết kế dạng các nút nang (Capsule Buttons) nằm ngang. Để tránh hiện tượng chạm nhầm trong túi quần hoặc ngón tay dính nước khi đi tuần ao (Accidental Touch), các nút Kịch bản bắt buộc phải sử dụng **Cơ chế xác nhận chủ ý (Slide to Confirm)** - tức người dùng phải trượt một thanh Slide ngang qua để kích hoạt kịch bản, hoặc cơ chế **Nhấn giữ trong 2 giây (Long Press 2s)** có vòng tròn tiến trình chạy viền quanh ngón tay. Tuyệt đối không áp dụng cơ chế chạm nhấp (Instant Tap) thông thường. Khi kịch bản được kích hoạt, trạng thái chuyển màu xanh dương neon nhấp nháy.
*   **Rơ-le đơn lẻ (Relay Grid):** Bố cục ma trận lưới $2 \times 3$ trực quan. Mỗi nút Relay được thiết kế như một hộp nút công nghiệp (Industrial Toggle Card) có icon biểu tượng tải (VD: máy bơm, cánh quạt sục khí) và đèn báo trạng thái (LED Indicator).
*   **Trạng thái Liên động & Bảo vệ (Interlocking & Fallback States):**
    *   **Khi chạy Kịch bản:** Toàn bộ 6 nút Relay đơn lẻ và các nút kịch bản khác sẽ chuyển sang trạng thái mờ (`opacity: 0.5`), khóa thao tác chạm (ignore pointer) và hiển thị một icon ổ khóa 🔒 nhỏ bên góc phải.
    *   **Khi ở chế độ Pin dự phòng (IsLostElectric == 1):** Tất cả các nút điều khiển này sẽ bị **khóa cứng (disabled màu xám đậm)**. Khi người dùng cố nhấn vào, App sẽ hiển thị một Bottom Sheet cảnh báo màu vàng: *"Hệ thống đang chạy pin dự phòng, không được phép bật các thiết bị sục khí/máy bơm công suất lớn để tránh sập nguồn tủ điều khiển."*
    *   **Khi có điện lưới trở lại (Khôi phục):** Toàn bộ 6 nút Relay này sẽ được chuyển sang màu vàng hổ phách, hiển thị chữ `LOADING ổn định điện... (3s)` và không cho phép người dùng thao tác bấm. Sau 3 giây, nút mới chính thức mở khóa và hiển thị đúng màu trạng thái bật/tắt theo bản tin `STATUS_UPDATE` thực tế.

### 2.4. Trạng thái Mất kết nối hoàn toàn (LWT Offline State)
*   **Sự kiện:** Khi nhận được bản tin Di chúc LWT `{"status": "offline"}` từ Broker (mạch cạn sạch pin dự phòng hoặc đứt cáp mạng đầm).
*   **Hành vi Giao diện Bao trùm (Global Override):**
    *   Toàn bộ màn hình Dashboard (từ Sensor Matrix đến Relay Grid) bị phủ một lớp filter xám mờ (`grayscale(100%)` và `opacity: 0.6`), hệ thống chặn mọi thao tác cảm ứng trên màn hình.
    *   Xuất hiện một Banner tràn viền cực lớn ở ngay giữa tâm màn hình: *"MẤT KẾT NỐI HOÀN TOÀN: Thiết bị đã sập nguồn hoặc đứt mạng lưới. Dữ liệu trên màn hình là dữ liệu lưu trữ cuối cùng."*

### 2.5. Trạng thái Cập nhật Phần mềm từ xa (OTA Update Lock State)
*   **Sự kiện:** Khi người dùng có thẩm quyền (Admin) nhấn nút nâng cấp firmware hoặc hệ thống tự động đẩy gói tin cập nhật OTA xuống ESP32.
*   **Hành vi Giao diện Phong tỏa (Safety Overlay Lock):**
    *   Toàn bộ màn hình Dashboard bị phủ một lớp Overlay làm mờ tối hoàn toàn, chặn đứng 100% mọi thao tác chạm (IgnorePointer).
    *   Tại trung tâm màn hình, hiển thị một thanh tiến trình chạy ngang (Progress Bar) mô phỏng phần trăm % tải và nạp phần mềm thực tế nhận được từ topic MQTT tiến độ OTA, đi kèm với biểu tượng cảnh báo nhấp nháy đỏ cực mạnh.
    *   Dòng chữ cảnh báo màu Alert Crimson: *"⚠️ HỆ THỐNG ĐANG CẬP NHẬT FIRMWARE (OTA)... Tuyệt đối không tắt nguồn điện thiết bị và không rút cáp tín hiệu lúc này!"*
    *   **Cơ chế giải thoát:** Chỉ tự động gỡ bỏ Overlay phong tỏa này khi quá trình nạp thành công 100%, ESP32 tự Reboot và gửi bản tin `{"status": "online"}` lên topic `aqua/status/{device_id}`.

---

## 3. MÔ TẢ CHI TIẾT CÁC MÀN HÌNH KHÓA (SCREEN WALKTHROUGHS)

### 3.1. Màn hình Setup/Onboarding (UDP Configuration Mode)
Màn hình này được thiết kế theo luồng từng bước (Stepper UI) để người nông dân dễ vận hành nhất.

*   **Thiết kế Stepper:** Có thanh tiến trình chạy ở đỉnh đầu. 
*   **Luồng các bước (Step-by-Step Flow):**
    *   **Bước 0 (Quét mã QR):** Yêu cầu quyền truy cập Camera. Hiển thị khung quét QR để lấy thông tin `device_id` và `mật khẩu AP mặc định` của thiết bị. Chỉ khi có mật khẩu này App mới có thể tự động kết nối và đăng ký thiết bị lên Cloud thành công.
    *   **Bước 1 (Kích hoạt AP):** Tích hợp ảnh động (Lottie) hướng dẫn người dùng bật/tắt nguồn thiết bị 3 lần liên tiếp hoặc giữ nút `BOOT` trên mạch trong 3 giây cho đến khi đèn LED nháy chậm.
    *   **Bước 2 (Kết nối AP):** App sử dụng thông tin mật khẩu từ mã QR để tự động kết nối (hoặc hướng dẫn kết nối tay) vào WiFi phát ra từ ESP32.
    *   **Bước 3 (Nhập WiFi nhà):** Form điền thông tin SSID và Password của mạng WiFi nhà để cấu hình.
*   **Validation Form:** Tại Bước 3, các trường nhập liệu WiFi SSID và Password có nút mắt nhắm/mở trực quan, bắt buộc phải điền thông tin và kiểm tra ký tự trước khi cho phép bấm nút "Gửi cấu hình".

### 3.2. Màn hình chờ "Bắc cầu" (Bridge Screen - Quá độ)
Đây là màn hình xuất hiện khi điện thoại ngắt WiFi AP của ESP32 để tìm lại mạng nhà, và ESP32 đang trong quá trình Reboot tìm kết nối.

*   **Tông màu chủ đạo:** Màu xanh dương trầm huyền bí, tạo sự an tâm.
*   **Hiệu ứng thị giác:** Hiển thị một **mô hình hệ mặt trời mini dạng sóng tròn (Orbital Radar wave animation)**. Quỹ đạo ngoài cùng biểu diễn mạng Internet của điện thoại, quỹ đạo trong biểu diễn thiết bị ESP32. Hai quỹ đạo xoay tròn tiến về phía nhau tạo cảm giác đang thiết lập kết nối bắc cầu.
*   **Thanh tiến trình ngược (Timeout Countdown):** Một thanh chạy ngang đếm lùi thời gian:
    *   *15 giây đầu:* *"Đang chờ điện thoại của bạn kết nối lại Internet..."*
    *   *15 giây sau (WAITING_FOR_DEVICE_ONBOARD):* *"Đang kiểm tra kết nối thiết bị với hệ thống máy chủ Cloud..."*
*   **Xử lý Lỗi (Guided Fallback Bottom Sheet):**
    *   Nếu hết 30 giây mà không nhận được tin nhắn status `online` từ thiết bị, màn hình sẽ rung nhẹ (Haptic feedback) và trượt lên một Bottom Sheet màu đỏ cam:
    *   **Nội dung Bottom Sheet:** *"Thiết bị không thể kết nối mạng. Vui lòng kiểm tra lại tên mạng/mật khẩu"*
    *   **Hành động nút bấm:**
        1.  Nút màu đỏ: *"Quay lại cấu hình mạng"* (Trả về Form Stepper).
        2.  Nút viền mỏng: *"Kiểm tra lại modem WiFi nhà"* (Mở tài liệu hướng dẫn nhanh).

---

## 4. TƯƠNG TÁC VI MÔ & PHẢN HỒI THỊ GIÁC (MICRO-INTERACTIONS)

Những chuyển động nhỏ (Micro-movements) giúp người vận hành ngoài thực địa cảm nhận được máy móc đang hoạt động bên dưới, nâng tầm chất lượng trải nghiệm ứng dụng.

### 4.1. Phản hồi xúc giác (Haptic Feedback System)
*   **Nhấn nút điều khiển:** Rung phản hồi nhẹ dạng `SelectionClick` để người dùng xác nhận ngón tay đã chạm đúng vùng cảm ứng khi tay đang ướt hoặc đeo găng tay.
*   **Nhận cảnh báo khẩn cấp:** Điện thoại rung dồn dập chu kỳ ngắn dạng `HeavyImpact` khi đầm tôm mất điện lưới hoặc oxy hòa tan rơi vào mức báo động đỏ, kích hoạt chuông báo động tần số cao.

### 4.2. Trạng thái nút bấm chuyển đổi (Button Transitions)
Tuyệt đối không thay đổi trạng thái nút bấm ngay lập tức để tránh hiện tượng "ảo ảnh trạng thái".

*   **Luồng thay đổi:** `OFF` -> `Chạm` -> `LOADING (Xám mờ + Spinner xoay)` -> `Nhận STATUS_UPDATE` -> `ON (Xanh lá Neon + Quét dải sáng)`.
*   **Hiệu ứng chuyển đổi mượt mà (Fade & Slide Transitions):** Khi nút chuyển sang `ON`, dải sáng màu xanh neon sẽ quét từ trái sang phải nút bấm để thể hiện luồng điện đã được cấp. Khi chuyển sang `OFF`, màu sắc sẽ từ từ lịm tắt dần (Fade out) trong vòng 300ms.

### 4.3. Đồ thị trực quan thông minh (Chart Micro-UX)
*   **Tương tác vuốt ngón tay (Tooltip Hover):** Khi vuốt ngón tay trên biểu đồ lịch sử sensor, một đường chỉ thẳng đứng mảnh màu Cyber Cyan sẽ chạy theo ngón tay, đồng thời hiển thị Tooltip nổi chứa giá trị sensor chính xác và mốc thời gian cụ thể của điểm đo đó.
*   **Hiệu ứng chuyển trang (Hero Transitions):** Khi người dùng chạm vào một thẻ cảm biến (như Oxy hòa tan), thẻ đó sẽ tự phóng to toàn màn hình chuyển tiếp mượt mà (Hero animation) biến thành đồ thị chi tiết của cảm biến đó, mang lại cảm xúc liền mạch và tinh tế.

### 4.4. Cơ chế chống chạm nhầm Kịch bản (Accidental Touch Prevention)
*   **Mối nguy:** Các nút kịch bản (Scenes) như "Thay nước" hoặc "Cấp cứu oxy" tác động đồng loạt đến nhiều rơ-le công suất cao. Nếu dùng cơ chế chạm phát ăn ngay (Instant Tap), người nuôi tôm rất dễ vô tình chạm trúng khi đút điện thoại vào túi quần hoặc tay dính nước đi kiểm tra ao.
*   **Giải pháp thiết kế:**
    *   **Thanh trượt Trượt để kích hoạt (Slide to Action):** Người dùng phải vuốt trượt nút từ trái sang phải hết hành trình để phát lệnh.
    *   **Hoặc Nhấn giữ 2 giây (Long Press 2s):** Khi người dùng nhấn và giữ nút kịch bản, một vòng tròn màu Cyber Cyan sẽ chạy viền khép kín quanh ngón tay. Chỉ khi hoàn tất 2 giây, lệnh mới chính thức được phát lên Broker. Hành động thả tay giữa chừng sẽ reset quá trình ngay lập tức.

---

## 5. MA TRẬN PHÂN QUYỀN GIAO DIỆN (ADMIN VS WORKER UI MATRIX)

Để bảo vệ các cài đặt kỹ thuật cốt lõi nhưng vẫn đảm bảo tính vận hành trơn tru của nhân công ngoài thực địa, giao diện tự động cấu hình theo vai trò (Role-based UI):

| Phần tử giao diện | Giao diện Chủ hồ (Admin Role) | Giao diện Công nhân (Worker Role) |
| :--- | :--- | :--- |
| **Màn hình Dashboard** | Hiển thị đầy đủ thông số và các phím tắt cài đặt ngưỡng. | Chỉ hiển thị thông số đo đạc, ẩn các phím cấu hình sâu. |
| **Điều khiển Rơ-le / Scenes** | Hoạt động 100% kèm quyền chỉnh sửa kịch bản. | Cho phép bật/tắt rơ-le đơn lẻ (nếu có điện lưới), khóa tính năng tạo/sửa kịch bản. |
| **Cài đặt ngưỡng bảo vệ** | Hiển thị nút bấm cấu hình, cho phép nhập và chỉnh sửa giá trị rồi phát xuống mạng. | **Ẩn hoàn toàn nút chỉnh sửa**, chỉ hiển thị vạch định vị nhỏ trên đồ thị để biết ngưỡng cài đặt hiện tại. |
| **Hẹn giờ (Timer Scheduler)** | Hiển thị tab "Hẹn giờ", cho phép bật/tắt/lập lịch. | **Khóa tab hoặc mờ đi**, hiển thị nhãn: *"Chỉ xem lịch hẹn giờ do Chủ hồ thiết lập"*. |

---
*Phiên bản đặc tả thiết kế UI/UX v1.2 - Chốt cứng cơ chế khóa an toàn OTA và bảo vệ chống chạm nhầm.*
