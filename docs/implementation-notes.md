# NHẬT KÝ TRIỂN KHAI & QUYẾT ĐỊNH THIẾT KẾ (IMPLEMENTATION NOTES)

Tài liệu này ghi lại các quyết định thiết kế, điểm đánh đổi và lưu ý kỹ thuật trong quá trình tích hợp 3 cảm biến (Nhiệt độ, pH, DO) và dòng điện RMS trạm bơm.

## 1. Quyết định thiết kế giao diện (UI Layout Decisions)
*   **Vấn đề Grid Layout:** Giao diện cũ hiển thị 2 thẻ cảm biến bằng một `Row` chia đều `Expanded`. Khi thêm pH và Oxy (DO) thành 3 thẻ cảm biến, một hàng `Row` chia 3 sẽ làm chữ số và thông tin hiển thị bị co hẹp, gây lóa mắt/khó đọc khi dùng ngoài trời.
*   **Giải pháp:** 
    *   Bố trí 3 thẻ cảm biến dạng lưới: `pH` và `DO` (hai cảm biến hóa học chính của nước ao) đặt cạnh nhau ở hàng trên.
    *   `Nhiệt độ` (chỉ số vật lý ít thay đổi đột ngột hơn) đặt ở hàng dưới chiếm toàn bộ bề ngang hoặc kết hợp với Dòng RMS trạm bơm.
    *   Nhận diện dòng RMS trạm bơm (`sct_current`) được đưa xuống khu vực "Giám sát phụ tải trạm bơm" nằm ngay trên lưới rơ-le để tối ưu hóa trực quan (bật/tắt rơ-le bơm có thể thấy ngay dòng điện RMS thay đổi ở đó).

## 2. Quản lý trạng thái và Giả lập hình sin (State Management & Sine Simulation)
*   **Telemetry Model:** Định nghĩa class `TelemetryData` chứa:
    *   `temperature` (Nhiệt độ - °C)
    *   `ph` (Độ pH)
    *   `doValue` (Oxy hòa tan - mg/L)
    *   `sctCurrent` (Dòng điện RMS trạm bơm - A)
*   **Simulation Algorithm:** Giả lập dao động hình sin mượt mà:
    *   Sử dụng tần số thời gian thực (`DateTime.now()`) để tạo giá trị biến thiên hình sin thực tế.
    *   `pH` dao động từ 7.5 đến 8.5: $7.5 + (0.5 \times (\sin(time) + 1.0))$.
    *   `DO` dao động từ 5.0 đến 7.5: $5.0 + (1.25 \times (\sin(time/2) + 1.0))$.
    *   Trạng thái này được cập nhật mỗi 1 giây thông qua `StateNotifierProvider` của Riverpod, giúp giao diện người dùng re-render chính xác khu vực cảm biến mà không re-build toàn màn hình.

## 3. Điểm đánh đổi (Trade-offs)
*   *Lưu trữ tạm thời:* Trong lúc chờ Phase 3 (Hive) và Phase 4 (MQTT thật), dữ liệu giả lập hình sin được lưu hoàn toàn trong RAM và cập nhật định kỳ. Khi tích hợp Hive ở bước tiếp theo, ta chỉ cần thay đổi nguồn cấp dữ liệu trong TelemetryNotifier mà không ảnh hưởng tới UI.

## 4. Tái cấu trúc theo Phương án C (Layout Hybrid Rơ-le)
*   **Vấn đề:** Giao diện cũ hiển thị toàn bộ 6 rơ-le chiếm dụng hơn 50% diện tích màn hình, đẩy khối thông tin cực kỳ quan trọng là "LỊCH TRÌNH KẾ TIẾP" xuống cuối trang, gây cản trở trải nghiệm xem nhanh (90% thời gian là hành vi bị động).
*   **Giải pháp:** 
    *   Đưa khối **LỊCH TRÌNH KẾ TIẾP** lên vị trí đắc địa ngay dưới khối **DÒNG RMS TRẠM BƠM (SCT1)**.
    *   Chỉ hiển thị 2 rơ-le chính hay dùng nhất là **Rơ le 1** (Quạt sục khí) và **Rơ le 2** (Máy bơm nước) tại màn hình chính dưới mục **ĐIỀU KHIỂN NHANH RƠ-LE**.
    *   Tích hợp nút **Xem tất cả (6) >**. Khi người dùng nhấn nút này, một `showModalBottomSheet` sẽ trượt lên hiển thị toàn bộ 6 rơ-le đầy đủ. Điều này giúp tối ưu hóa không gian hiển thị nhưng không làm chậm quá trình phản ứng khẩn cấp đối với các thiết bị trọng yếu.

## 5. Tái cấu trúc toàn diện Dashboard (F5 Layout)
*   **Mục tiêu:** F5 toàn bộ giao diện theo chuẩn thiết kế Dashboard công nghiệp chuyên nghiệp, phân cấp 3 tầng rõ rệt, giải quyết dứt điểm sự "củ chuối" của giao diện cũ mà không cần dùng Bottom Sheet ẩn rơ-le.
*   **Cấu trúc 3 tầng:**
    *   **Tầng 1: Khối Cảm biến Nước tinh gọn**
        *   pH | DO | Nhiệt độ cùng nằm trên 1 hàng (Row với 3 cột).
        *   Tối ưu hóa `SensorCard` bằng cờ `isCompact: true` để ẩn vòng tròn Circular Progress to, thay thế bằng chấm LED nhỏ báo trạng thái dưới chân thẻ và thu nhỏ kích cỡ font chữ để vừa khít 1 hàng. Tiết kiệm 2/3 không gian.
    *   **Tầng 2: Khối Vận hành tự động**
        *   Gom Kịch bản vận hành nhanh và Lịch trình kế tiếp thành một cụm mỏng gọn gàng xếp chồng nhau.
    *   **Tầng 3: Khối Điện năng & Điều khiển**
        *   Gộp chung Dòng RMS trạm bơm (SCT1) đi liền với Lưới 6 Rơ-le ngay bên dưới.
        *   Khi bật/tắt rơ-le bơm, dòng điện SCT1 ngay phía trên nhảy số lập tức -> Trực quan hóa mối liên kết nghiệp vụ giữa điện áp tải và công tắc điều khiển.

## 6. Kiến trúc đa Ao nuôi (Gateway) & Đa Monitor Node (An toàn & Hiệu năng)
*   **Vấn đề Dòng SCT bị lẫn lộn:** Khi cả Gateway cha và Monitor con đều gửi dòng điện SCT, hiển thị chung sẽ gây nhầm lẫn tải.
*   **Giải pháp:** 
    *   *Dòng SCT Gateway cha (SCT1 & SCT2):* Đại diện tải trạm bơm tổng và dàn sục chính ở tủ điện, đặt ở Tầng 3 (Phần Điện Năng & Điều khiển).
    *   *Dòng SCT Monitor con:* Đại diện tải phao phụ (mô-tơ gạt nước cảm biến...), đặt trực tiếp trong từng card Monitor chi tiết (Tầng 1.5).
*   **Tránh Trung Bình Cộng ở Tầng 1 (An toàn sinh học):**
    *   Không tính trung bình cộng để tránh che giấu các điểm chết (ví dụ: DO góc cuối ao sụt xuống 2.5 mg/L gây chết tôm nhưng trung bình ao vẫn báo 5.33 mg/L xanh tốt).
    *   Thay thế bằng hiển thị **Dải đo thực tế [Min - Max]** của toàn bộ các cảm biến và đánh màu cảnh báo theo **Trị số tệ nhất (Worst-case)**. Nếu bất kỳ node nào có chỉ số nguy hiểm, cả thẻ cảm biến tổng quan lập tức đổi màu Đỏ cảnh cáo.
*   **Lưới Monitor Chi Tiết (Tầng 1.5):** 
    *   Sử dụng `ListView.builder` cuộn theo chiều ngang (`scrollDirection: Axis.horizontal`) để hiển thị chi tiết chỉ số pH, DO, Nhiệt độ, Pin dự phòng (voltage) và dòng SCT phao của từng Node con mà không gây tràn viền chiều ngang.
*   **Giải quyết Tràn viền Header (AppBar Overflow):**
    *   Tên ao nuôi chọn qua Dropdown dễ gây overflow chữ trên các dòng máy màn hình nhỏ. Khắc phục bằng cách bọc widget Dropdown trong `Expanded`, cấu hình `isExpanded: true` và đặt `overflow: TextOverflow.ellipsis` cho text hiển thị của DropdownMenuItem.
*   **Tối ưu hiệu năng (Single Global Timer):**
    *   Tất cả logic tính toán hình sin của 2 Ao nuôi và 5 Monitor con được gộp chung vào 1 Timer duy nhất chạy định kỳ 1 giây tại `TelemetryNotifier` để giảm thiểu CPU overhead và tránh re-build widget tree chồng chéo.

## 7. Tối ưu hóa Typography & Layout cho Monitor Node ngoài trời (Outdoor Legibility)
*   **Vấn đề:** Màn hình Monitor Node hiển thị ngoài trời bị lóa sáng, phông chữ 10.5sp cho tên Node và 9.5sp cho thông số nước (pH, DO, Nhiệt độ) cực kỳ khó đọc khi sử dụng thực tế.
*   **Giải pháp:**
    *   **Tên Node:** Tăng kích thước phông chữ từ `10.5sp` lên `16sp` và giữ định dạng `bold` (in đậm). Để tối ưu không gian hiển thị, tên hiển thị được rút gọn từ `'Node Cảm Biến #X'` thành `'Node #X'` tránh tràn viền hàng đầu.
    *   **Chỉ số hóa lý (pH, DO, T°):** Tăng cỡ chữ hiển thị từ `9.5sp` lên `18sp` (bold). Các nhãn chỉ số cũng tăng từ `7.5sp` lên `10sp` để giữ tỉ lệ hài hòa.
    *   **Tải phụ SCT Phao:** Tăng kích thước nhãn từ `8sp` lên `9sp` và trị số từ `8.5sp` lên `9.5sp`.
    *   **Mở rộng kích thước Card:** Để không bị chồng chéo hoặc che khuất (Vertical/Horizontal Overflow) do chữ to lên, chiều cao vùng cuộn ngang tăng từ `100px` lên `135px`, và chiều rộng mỗi thẻ Monitor Node được nới rộng từ `155px` lên `190px`, cùng padding tăng từ `10px` lên `12px` tạo khoảng trống thoáng đãng hơn.

## 8. Tối ưu hóa Bộ Chọn Ao Nuôi (Gateway Dropdown & Rename Feature)
*   **Vấn đề:** 
    *   Tên ao nuôi trong danh sách Dropdown bị cắt ngắn (ellipsis `...`) do bị giới hạn bởi bề ngang hẹp của AppBar.
    *   Chưa có tính năng sửa tên nhanh cho các ao nuôi (Gateways) ngay tại trang Dashboard chính.
*   **Giải pháp:**
    *   **selectedItemBuilder cho Dropdown:** Tách biệt layout hiển thị:
        *   Khi dropdown đóng lại: Sử dụng `overflow: TextOverflow.ellipsis` để tên ao vừa vặn với không gian nhỏ trên AppBar.
        *   Khi dropdown mở ra (Popup Menu List): Hiển thị đầy đủ tên ao không bị cắt ngắn để người dùng dễ đọc.
    *   **Nút Sửa Tên Nhanh (Rename Gateway):** Thêm một nút icon bút chì (`edit_note_rounded`) kế bên dropdown. Nhấn vào sẽ hiển thị một `AlertDialog` đẹp đẽ, cho phép người dùng thay đổi tên ao hiện tại và lưu trạng thái vào StateNotifierProvider của Riverpod, đồng thời thông báo qua SnackBar bóng bẩy.

## 9. Đo lường Mất pha cục bộ (Local Phase Loss) trên Monitor Node
*   **Vấn đề:** 
    *   Mạch Monitor Node cũng được trang bị cảm biến đo mất pha y hệt mạch Control cha. Cần hiển thị trực quan thông tin mất pha cấp độ cục bộ này mà không gây rối mắt hoặc làm đảo lộn bố cục 3 tầng F5.
*   **Giải pháp:**
    *   **Giải mã Protobuf Bitmask:** Trường `IsPowerLostPhare` (từ 0 đến 7) được map vào `MonitorState`. Dùng phép toán bitwise `&` để bóc tách 3 trạng thái mất pha: `phaseALost` (bit 0), `phaseBLost` (bit 1), `phaseCLost` (bit 2).
    *   **LED 3 Pha Cục Bộ (A, B, C):** Thêm 3 đèn LED mini tương tự như Gateway nhưng với tỷ lệ nhỏ mịn (`fontSize: 7.5`, `borderWidth: 0.5`) đặt ở hàng dưới cùng của Card Monitor Node, cạnh thông số dòng tải phụ.
    *   **Cảnh Báo Viền Đỏ Khẩn Cấp:** Khi phát hiện bất kỳ pha nào bị mất (`isPowerLostPhare != 0`), thuộc tính `isNodeNormal` sẽ tự động chuyển sang `false`, ngay lập tức đổi viền của Card Monitor đó sang màu Đỏ (`AppColors.alertCrimson.withOpacity(0.5)`) để người dùng nhận ra ngay thiết bị nào đang có sự cố điện bờ ao.
    *   **Simulation Demo:** Trên giao diện thử nghiệm, Node 2 của Ao 1 được cấu hình cố định mất pha B (`isPowerLostPhare = 2`) để làm mẫu so sánh trực tiếp với các node bình thường khác.

## 11. Tái thiết kế Đồ thị Lịch sử chi tiết (Comparative Multi-line History Charts)
*   **Vấn đề:** Đồ thị lịch sử cũ quá đơn giản, chỉ hỗ trợ xem 2 thông số (Nhiệt độ, Dòng RMS) và chỉ hiển thị một đường vẽ đơn lẻ, chưa tương xứng với hệ thống đa cảm biến (pH, DO, Temp) và đa Monitor Node.
*   **Giải pháp:**
    *   **Lưới 2x2 Grid Chọn Thông Số:** Thay thế tab chọn ngang bằng một Grid 2x2 tuyệt đẹp để lựa chọn 4 thông số: `Nhiệt độ nước`, `Độ pH ao nuôi`, `Oxy hòa tan DO`, và `Dòng RMS Tải`.
    *   **Đồ thị so sánh Đa Node (Multi-line Chart):**
        *   Khi xem các chỉ số hóa lý (`Nhiệt độ`, `pH`, `DO`): Vẽ đồng thời **3 đường biểu diễn tương ứng với 3 vị trí (Node #1, Node #2, Node #3)** bằng 3 tông màu khác nhau (Cyan, Blue, Gold) để người nuôi so sánh chênh lệch sinh học giữa các vị trí ao nuôi.
        *   Khi xem `Dòng RMS Tải`: Vẽ đồng thời 3 đường tải tương ứng với **SCT1 (Bơm chính)**, **SCT2 (Phụ tải)** và **SCT Phao (Node)**.
    *   **Bổ sung Legend & Ngưỡng An Toàn Hive:**
        *   Thêm chú thích dòng vẽ (Legend) chỉ rõ ý nghĩa từng màu đường kẻ.
        *   Đồng bộ hiển thị thông tin ngưỡng an toàn lưu từ Hive (Ví dụ: pH [7.5 - 8.5], DO >= 5.0, Temp [26.0 - 31.0]) ngay phía dưới đồ thị để làm hệ quy chiếu trực quan.


## 10. Đồng bộ giao diện Cảnh báo Mất pha & Khắc phục Lỗi tràn viền Card con
*   **Đồng bộ Tầng 3 (Control/Gateway Hub):** 
    *   *Vấn đề:* Khi có lỗi mất pha, Card Monitor Node đổi màu nền đỏ rực rỡ nhưng khối "ĐIỆN NĂNG & TRẠNG THÁI PHA" của Control Hub bên dưới vẫn hiển thị nền trắng/xám mặc định, chưa tạo sự đồng nhất cảnh báo khẩn cấp hệ thống.
    *   *Giải pháp:* Đồng bộ hóa nền của Container Control Hub thành màu đỏ sậm (`0xFF331619` ở Dark Mode) hoặc hồng nhạt (`0xFFFFEBEC` ở Light Mode) tương tự như Node con khi có bất kỳ pha nào bị mất ở Gateway cha.
*   **Khắc phục Overflow ở tiêu đề Card con:**
    *   *Vấn đề:* Thẻ Monitor Node khi có thêm nhãn `'LỖI PHA'` và chỉ báo pin `4.05V` bị tràn viền phải (`RIGHT OVERFLOWED BY 0.x PIXELS`) do không đủ bề ngang.
    *   *Giải pháp:* 
        1. Nới rộng chiều rộng Card từ `190` lên `195`.
        2. Hạ kích thước chữ tên Node từ `16.0` xuống `15.0` (vẫn cực kỳ to rõ ngoài trời).
        3. Thu nhỏ phông chữ nhãn `LỖI PHA` xuống `8.0`.
        4. Bọc toàn bộ Row tên Node và Huy hiệu cảnh báo trong widget `Expanded` kết hợp `Flexible` và thuộc tính `overflow: TextOverflow.ellipsis` để triệt tiêu vĩnh viễn nguy cơ tràn viền trên mọi kích thước màn hình.

## 11. Giao diện Thêm Thiết Bị Ao Nuôi (Add Gateway / Pond Form)
*   **Bối cảnh:** Không sử dụng các bước quét QR giả lập và Wi-Fi SmartConfig giả lập gây cản trở tốc độ kiểm thử UI. Cần tập trung hoàn thiện giao diện điền thông tin thật để người dùng sẵn sàng tích hợp logic API nghiệp vụ.
*   **Giải pháp:**
    *   Tích hợp nút `+` (IconButton `Icons.add_circle_outline_rounded`) trên AppBar cạnh nút chỉnh sửa tên ao nuôi.
    *   Mở một `AlertDialog` chứa các trường nhập liệu chuẩn: Gateway ID (ID Control Hub), Tên ao nuôi, và các nút `ChoiceChip` để cấu hình nhanh số lượng Node cảm biến con (từ 1 đến 5). Khi ấn thêm, thông tin lập tức cập nhật vào danh sách của Telemetry Provider giúp thay đổi giao diện real-time.

## 12. Giao diện Cài Đặt Hẹn Giờ Tự Động Thực Tế (Interactive Scheduler Dialog)
*   **Vấn đề:** Nút "THÊM LỊCH HẸN GIỜ" trước đó chỉ hiển thị SnackBar giả lập, không cho phép chọn giờ và thêm lịch thật làm hỏng trải nghiệm tương tác của người dùng.
*   **Giải pháp:**
    *   Thiết lập hàm `_showAddTimerDialog` mở hộp thoại cấu hình lịch hẹn giờ đầy đủ.
    *   **Tên thiết bị / Rơ-le:** Cho phép nhập trực tiếp tên thiết bị tải qua TextField.
    *   **Thời gian hoạt động:** Sử dụng `showTimePicker` mặc định của Flutter để chọn mốc thời gian "Từ" và "Đến" một cách trực quan, chính xác.
    *   **Lặp lại:** Lựa chọn chế độ lặp lại "Mỗi ngày" hoặc tự chọn các ngày trong tuần (T2 đến CN) qua danh sách ChoiceChips đa chọn.
    *   **Cập nhật danh sách:** Sau khi nhấn thêm, đối tượng `AutoTimer` được đẩy trực tiếp vào state và render cập nhật ngay tức thì lên danh sách lịch hẹn giờ.
