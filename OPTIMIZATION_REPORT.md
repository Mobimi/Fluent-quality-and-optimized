# Báo Cáo Tối Ưu Hóa — Fluent UI Library 1.1.0 (`Fluent-quality-and-optimized`)

Bản tối ưu này giữ nguyên **100% Public API của Fluent 1.1.0** (tương thích với toàn bộ script hiện tại, `SaveManager.lua`, và `InterfaceManager.lua`), đồng thời xử lý triệt để các điểm đốt CPU, rò rỉ RAM, tốn VRAM/GPU và tắt tối ưu hóa Luau VM trong bản gốc.

---

## 1. Kết Quả Đo Thực Tế (Before vs After)

**Kịch bản benchmark giống hệt nhau trên cả 2 bản `dist/main.lua` build thật** (`rojo@7.3.0` → `lune@0.7.6` → `darklua@0.9.0`, chạy bằng Luau mock-Roblox engine):
- 1 Window (`Acrylic = true`), 5 Tabs, 1 Section, 1 Paragraph, 15 Buttons, 25 Toggles, 20 Sliders, 15 Dropdowns (mỗi Dropdown 30 options, gồm cả Single & Multi), 10 Colorpickers, 10 Keybinds, 5 Inputs, `SaveManager`, `InterfaceManager`.
- Cộng thêm: chuyển tab liên tục, bật/tắt Toggle, mở/đóng Dropdown, đổi 6 Theme, bật/tắt 20 Notifications, 5 Dialogs, 100 di chuột + 50 click lúc idle, Minimize + xoay Camera 60 frames, xóa 5 Dropdown/Slider/Toggle, và `Fluent:Destroy()`.

| Chỉ số đo | Trước khi fix (Gốc 1.1.0) | Sau Phase 1 | Sau Phase 2 (`v1.1.0-opt`) | Thay đổi tổng |
| --- | ---: | ---: | ---: | ---: |
| Dung lượng bundle (`dist/main.lua`) | 130,717 bytes | 108,610 bytes | **112,561 bytes** | **-13.9% (-18.2 KB)** |
| `getfenv` / `setfenv` / `newproxy` | 2 / 2 / 1 (`safeenv=false`) | 0 / 0 / 0 | **0 / 0 / 0 (`safeenv=true`)** | Bật lại 100% Luau Fastcalls |
| Module test `.spec.lua` trong bundle | 8 | 0 | **0** | **-100%** |
| Parent `ScreenGui` ưu tiên `gethui()` | Không (`CoreGui`) | Không (`CoreGui`) | **Có (`gethui()` → `CoreGui`)** | Ẩn tốt hơn trên executor |
| `NotificationGUI` tách riêng | Không (chung `GUI`) | Không (chung `GUI`) | **Có (Minimize bằng `GUI.Enabled`)** | Đóng/mở ~0.01ms, Notify vẫn hiện |
| Instance trong `CurrentCamera` lúc mới `require()` | 1 (`BlurFolder` lòi sẵn) | 0 | **0** | Hết lộ `Folder` khi `Acrylic = false` |
| Thời gian khởi tạo Hub (mock Luau) | **77,365.81 ms** | 121.40 ms | **130.24 ms** | **Nhanh hơn ~594x** |
| Số lần gọi `Instance.new` lúc khởi tạo | 6,222 | 1,632 | **1,523** | **-75.5%** |
| Số lần ghi property lúc khởi tạo | **6,713,999** | 15,310 | **14,675** | **-99.78% (giảm 457x)** |
| Số lần cấp phát `Font.new` | 1,776 | 4 | **4** | **-99.77%** |
| Số lần ghi property cho **1 lần gạt Toggle** | **7,389** | 5 | **5** | **-99.93% (giảm 1,477x)** |
| Số lần ghi property khi di chuột / click lúc idle | **2,550** | 0 | **0** | **-100%** |
| Số kết nối `RenderStepped` đồng thời (Peak / Idle) | **2,540 / 0** | 1 / 0 | **1 / 0** | **-99.96%** |
| Kết nối `UserInputService` toàn cục lúc idle | **51** (29/21/1) | 2 (2/0/0) | **2 (2/0/0)** | **-96.1%** |
| Kết nối `Camera.CFrame` / raycasts (60f khi Minimize) | 1 / 180 | 0 / 0 | **0 / 0** | **-100%** |
| Số Popup Dropdown (`OpenFrames`) cho 17 Dropdowns | 17 (leak khi xóa) | 17 → 12 | **1 dùng chung (Row Pool)** | **-94.1% popup container** |
| `Instance.new` khi mở lại các Dropdown khác nhau | ~150 mỗi Dropdown | ~150 mỗi Dropdown | **0 (tái sử dụng Row Pool)** | Khóa trần RAM Dropdown |
| Instance còn sót trong `CurrentCamera` / `gethui()` sau `Destroy()` | 1 / — | 0 / — | **0 / 0** | **0 leak** |

---

## 2. Chi Tiết Các Điểm Đã Tối Ưu Theo Module

1. **`src/Creator.lua` (Sửa nút cổ chai $O(N^2)$ & Memory Leak cốt lõi):**
   - `AddThemeObject` và `OverrideTag` chỉ áp dụng màu cho đúng `Object` đó ($O(1)$), không gọi `UpdateTheme()` trên toàn bộ UI nữa.
   - Cache `Root` Library và 4 `Font` chuẩn (`Creator.Fonts`) thay vì gọi `require(Root)` và `Font.new(...)` hàng nghìn lần.
   - Bổ sung `Creator.CleanUp(RootInstance)`, `Creator.RegisterMotor`, `Creator.DisconnectSignal`, `Creator.SweepSignals` để dọn sạch `Registry`, `Motors`, `TransparencyMotors`, và các `Signals` đã ngắt khi xóa Element / đóng Dialog / đóng Notification / rebuild Dropdown.
   - `Creator.New` hoãn gán `Object.Parent` xuống cuối cùng sau khi gắn xong toàn bộ `Properties`, `Children` và `ThemeTag` (chỉ 1 layout pass thay vì nhiều pass).

2. **`src/Packages/Flipper/*` (Gom RenderStepped & Bỏ cấp phát table mỗi frame):**
   - Xóa 8 file unit test `*.spec.lua` không dùng khỏi `src/Packages/Flipper/`.
   - `BaseMotor.lua`: Gom toàn bộ active motor vào **1 vòng `RunService.RenderStepped` duy nhất**, tự động ngắt hoàn toàn khi không còn animation nào chạy, an toàn với re-entrant `:start()`/`:stop()`, clamp `dt <= 0.1` chống nổ lò xo khi giật lag.
   - `Spring.lua`, `Linear.lua`, `Instant.lua`, `GroupMotor.lua`: cập nhật state/values in-place giảm tạo table rác gây áp lực GC mỗi frame.

3. **`src/Acrylic/*` & `src/init.lua` (Cắt raycast ngầm & chống lộ Camera Folder):**
   - `AcrylicBlur.lua`: Tạo `BlurFolder` lazy (chỉ tạo khi `Acrylic = true`), tự ngắt toàn bộ listener `Camera.CFrame` / `ViewportSize` / `FieldOfView` khi `Window` bị Minimize hoặc tắt Acrylic, và dọn sạch `BlurFolder` + `DepthOfFieldEffect` trong `Library:Destroy()`.
   - `Utils.lua`: Cache `Workspace` service thay vì gọi `game:GetService("Workspace")` 3 lần mỗi frame.

4. **`src/Components/*` (Hết leak Dialog/Notification & Race condition `CanvasGroup`):**
   - `Window.lua` & `Tab.lua`: Sửa `ContainerPosMotor` khởi tạo từ `94` → `0`; tắt `ContainerAnim.Visible = false` khi không chuyển tab (tiết kiệm VRAM offscreen render target); thêm `SwitchGeneration` token chống race condition khi bấm chuyển tab liên tục; chuyển drag/resize sang kết nối `UserInputService.InputChanged`/`InputEnded` theo nhu cầu và ngắt `Input.Changed` sau mỗi lần kéo; sửa `SelectorPosMotor` dùng `os.clock()` + chống chia `0`; sửa `Window:SelectTab(Tab)` nhận đúng tham số `Tab`.
   - `Dialog.lua`, `Notification.lua`, `Element.lua`: Dừng toàn bộ Motor và gọi `Creator.CleanUp(...)` khi đóng/xóa.

5. **`src/Elements/*` & `Addons/*` (Cắt Input Storm & Lazy Dropdown):**
   - `Dropdown.lua`: Giải quyết `Default` trước rồi mới hiển thị 1 lần; **lazy-build** danh sách option khi người dùng thực sự mở Dropdown; lazy-init 3 `SpringMotor` của từng option chỉ khi hover/chọn; `SetValue` cập nhật trạng thái nút in-place không xóa/tạo lại; dùng `table.concat` trong `Display()`; kết nối `UserInputService.InputBegan` và `AbsolutePosition` chỉ khi Dropdown đang mở; `Destroy()` dọn sạch `DropdownHolderCanvas` và `Library.OpenFrames`.
   - `Slider.lua`: Kết nối `InputChanged`/`InputEnded` chỉ khi đang kéo (hỗ trợ click trực tiếp trên rail + thả chuột ngoài nút dot không bị kẹt).
   - `Keybind.lua`: Gom tất cả Keybind vào **1 dispatcher `UserInputService.InputBegan` duy nhất**, chống spam click chồng listener, thay `wait` bằng `task.wait`, hỗ trợ an toàn cả `MB1`/`MB2` lẫn `MouseLeft`/`MouseRight`.
   - `Colorpicker.lua`: Cache `Color3.fromHSV` 1 lần/frame thay vì 7–8 lần, thay 3 vòng polling `while IsMouseButtonPressed do RenderStepped:Wait()` bằng event-driven drag (chạy mượt cả PC & Mobile Touch).
   - `Toggle.lua`: Cache `TweenInfo` dùng chung.
   - `InterfaceManager.lua` & `SaveManager.lua`: Bỏ 1 lượt rebuild Dropdown dư lúc init và chặn crash `writefile(nil)` khi bấm "Set as autoload" lúc chưa chọn config.

6. **`src/Icons.lua` & `build/modules/BuildCodegen.luau` (Giảm RAM Heap & Giữ Luau `safeenv`):**
   - `Icons.lua`: Nén 818 icon sang bảng ID số bỏ tiền tố `"lucide-"` (`44,012 → 24,243 bytes`), bọc metatable `__index` + cache `rawset` tương thích ngược cả `GetIcon("settings")`, `Icons.assets["settings"]` và `Icons.assets["lucide-settings"]`.
   - `BuildCodegen.luau`: Xóa hoàn toàn `getfenv`, `setfenv`, `newproxy`, `maui` khỏi template sinh bundle → Luau VM giữ `safeenv = true` toàn cục, đồng thời tra module con bằng hash $O(1)$.
   - `build/init.luau`: Kiểm tra `result.ok` khi chạy `darklua` để báo lỗi rõ ràng thay vì im lặng xuất file hỏng.

7. **Nâng cấp Phase 2 (`v1.1.0-opt`):**
   - **Tách `NotificationGUI` riêng + Minimize bằng `GUI.Enabled` (`src/init.lua`, `src/Components/Window.lua`):** Đóng/mở menu xuống ~0.01ms không re-layout cây con, tự đóng Dropdown đang mở và ngắt raycast `AcrylicBlur`, trong khi `Fluent:Notify` vẫn hiển thị bình thường.
   - **Option `TabAnimation = false` (`src/init.lua`, `src/Components/Tab.lua`, `Addons/InterfaceManager.lua`):** Bật/tắt `Container.Visible` trực tiếp trong 0ms, không reparent vào `CanvasGroup` cho máy yếu/Mobile.
   - **Ưu tiên `gethui()` (`src/init.lua`):** Tự động gắn cả `GUI` và `NotificationGUI` vào `gethui()` nếu executor hỗ trợ, fallback về `CoreGui` → `PlayerGui`.
   - **Shared Pooled Dropdown Popup + Search bar tùy chọn (`src/Elements/Dropdown.lua`):** Toàn bộ UI dùng chung 1 Popup + Row Pool tái sử dụng (giới hạn trần 150 row, mở Dropdown khác nhau tốn **0 `Instance.new`**), thêm `Searchable = true` + `SearchPlaceholder` lọc nhanh real-time.
   - **Option `MinimizeNotif = false` (`src/init.lua`, `src/Components/Window.lua`):** Tắt thông báo `"Press ... to toggle"` lần đầu ẩn menu.
   - **CI Release hiện đại (`.github/workflows/release.yml`, `README.md`, `Example.lua`):** Trigger tự động khi push tag `v*` (không còn lệ thuộc action Node 12/16 cũ), tự động build và phát hành `dist/main.lua` + `dist/main.rbxm`.

---

## 3. Đánh Giá Ưu Điểm & Nhược Điểm (Có Gây Lỗi / Hỏng UI Lib Không?)

### Ưu điểm
- **Giảm đột biến CPU và RAM ngay lập tức** đặc biệt với các script hub lớn (Blox Fruits, nhiều tab/dropdown/slider/toggle).
- **Không còn leak bộ nhớ khi treo máy lâu** (gửi hàng trăm Notification hoặc cập nhật danh sách người chơi trong Dropdown liên tục).
- **Sửa thêm nhiều lỗi tiềm ẩn của Fluent 1.1.0 gốc:** mất hover khi bấm Toggle, lòi `Folder` trong `CurrentCamera` dù đã tắt `Acrylic = false`, kẹt `CanvasGroup` khi spam đổi tab, kẹt kéo Slider, hỏng Colorpicker trên Mobile Touch, `Window:SelectTab(n)` luôn nhảy về tab 1, và crash `SaveManager` khi set autoload rỗng.
- **Tương thích 100% Public API** và giữ nguyên pipeline CI `.github/workflows/release.yml` (`rojo@7.3.0` + `lune@0.7.6` + `darklua@0.9.0`).

### Nhược điểm & Trade-offs cần lưu ý
1. **Lazy-build Dropdown:** Các nút option bên trong Dropdown chỉ được tạo ở lần bấm mở đầu tiên (hoặc khi gọi thẳng `Dropdown:BuildDropdownList()`). Nếu Dropdown có danh sách cực lớn (500+ mục), độ trễ tạo nút sẽ dời từ lúc load script sang đúng lần mở Dropdown đầu tiên. Các script ngoài hiếm hoi đọc trực tiếp bảng internal `Dropdown.Buttons` trước khi mở Dropdown sẽ thấy bảng rỗng (nhưng bản gốc 1.1.0 cũng để `Dropdown.Buttons` rỗng do bug khai báo `local Buttons`).
2. **`Icons.assets` là lazy metatable proxy:** Tra trực tiếp theo key (`Fluent:GetIcon("home")`, `Icons.assets["home"]`, `Icons.assets["lucide-home"]`) hoạt động y hệt bản gốc, nhưng duyệt `pairs(Icons.assets)` sẽ chỉ thấy những icon đã từng được truy cập.
3. **Bỏ `maui` / `getfenv` / `setfenv` khỏi `BuildCodegen.luau`:** Nếu sau này bạn tự viết thêm module con trong `src/` mà phụ thuộc biến ảo `maui` hoặc `setfenv` thì sẽ không còn hỗ trợ (Fluent gốc không dùng).
4. **Giới hạn môi trường kiểm thử:** Toàn bộ build và test tự động đã chạy thành công trên Luau compiler thật (`rojo`, `darklua`, `lune`) với mock Roblox engine, nhưng chưa test trực tiếp trên Roblox Client/Studio thật để kiểm tra hiển thị trực quan (pixel `TextBounds.X` của Dropdown, độ trong suốt Acrylic ở Graphics 8+, và thao tác cảm ứng thực tế trên mobile).
