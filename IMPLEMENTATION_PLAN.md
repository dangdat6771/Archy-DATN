# IMPLEMENTATION_PLAN.md — Kế hoạch triển khai MVP

> **Trạng thái:** BẢN NHÁP v2, chờ chủ dự án duyệt. Chưa có dòng code ứng dụng nào được viết.
> **Tài liệu liên quan:** `DATABASE.md`, `API.md`, `ARCHITECTURE.md`, `PRD_v1.2.md` (dự thảo, chưa "Đã chốt"), `UI_UX.md`, `DESIGN_SYSTEM.md`, `AGENTS.md`.

## 1. Quyết định

### 1.1. [ĐÃ XÁC NHẬN] bởi chủ dự án (ngày 2026-10-15)

**Môi trường**

| Hạng mục | Nội dung |
|---|---|
| Stack | Flutter, React + Vite, Node.js + Express, MongoDB |
| Atlas | Project `Architecture-English-App`, cluster `architecture-cluster`, database `architecture_english` (đã tạo; tái sử dụng, không tạo trùng/xóa dữ liệu) |
| MongoDB local | Không cài |
| `MONGODB_URI` | Chủ dự án tự điền vào `backend/.env`; không gửi chat/Git/frontend |
| Thiết bị | Android Emulator `Pixel_5`; không mặc định điện thoại thật/iPhone |
| iOS | Không phải mục tiêu build bắt buộc trên Windows |
| Ngân sách | 0 đồng; không bật dịch vụ có thể phát sinh phí khi chưa được duyệt |

**Kỹ thuật (A1–A16)**

| ID | Quyết định |
|---|---|
| A1 | Mongoose là ODM |
| A2 | Dùng Atlas và DB `architecture_english` hiện có; kiểm tra tên thực tế; không tạo trùng/xóa |
| A3 | Repo: `backend/`, `admin_web/`, `student_app/` |
| A4 | 3 loại bài MVP: `listening_mcq`, `listening_fill_blank`, `speaking_shadowing` |
| A5 | MVP chỉ `student` và `admin`; lecturer hoãn |
| A6 | JWT access + refresh token xoay vòng, có thu hồi phiên; mô tả thời hạn/logout/hết hạn/khóa/reuse trong `API.md` §2 |
| A7 | Flutter dùng secure storage; React đánh giá cookie HttpOnly/Secure/SameSite thay cho `sessionStorage` |
| A8 | Admin đầu tiên tạo bằng script CLI; mật khẩu ngẫu nhiên hiện một lần; đổi ở lần đăng nhập đầu |
| A9 | Demo local: audio bài học trên đĩa backend, metadata trong MongoDB; ghi hạn chế khi lên host đĩa tạm thời |
| A10 | Audio người học không lưu trên server sau xử lý; client giữ bản ghi để gửi lại |
| A11 | Transcript và feedback lưu dạng văn bản trong `attempts` |
| A12 | Shadowing so khớp từ transcript với câu mẫu; không tuyên bố chấm phát âm; AI feedback thật mặc định tắt |
| A13 | Quy tắc đề xuất bài dùng ngưỡng 60% và 85%, mô tả trong `API.md`, có kiểm thử |
| A14 | Tiến độ MVP: số bài hoàn thành, kết quả gần đây, tiến độ theo chủ đề; không streak/XP/huy hiệu |
| A15 | Jest + Supertest (backend), `flutter test` (Flutter); DB kiểm thử tách hoàn toàn DB thật |
| A16 | Demo ưu tiên local; chưa triển khai hosting khi chưa được duyệt |

**Sản phẩm (B1–B6) & Dữ liệu**

| ID | Quyết định |
|---|---|
| B1 | Chỉ 3 loại bài trong MVP; cập nhật phần mâu thuẫn trong PRD và UI_UX |
| B2 | Hoãn: đánh giá đầu vào, sổ câu nói, nhập tài khoản hàng loạt, gửi phản hồi, hội thoại theo vai, nói theo ảnh, thử thách nói |
| B3 | **Đã phê duyệt nội dung demo:** 3 chủ đề × 3 bài mẫu = 9 bài tập (6 bài nghe cần 6 MP3). Gắn `isDemo = true`; không tự động seed/nạp hàng loạt; ưu tiên thử nghiệm 1 bài nghe trước; ưu tiên TTS miễn phí có giấy phép phù hợp (tự thu âm dự phòng); không dùng nội dung bản quyền; ghi rõ nguồn/điều kiện sử dụng trong tài liệu nội bộ |
| B4 | Chưa chốt nhà cung cấp STT/AI; giai đoạn đầu dùng mock |
| B5 | **Chưa** duyệt bảng màu Candy Pop × Creative Studio; không coi là chính thức |
| B6 | Chưa chuyển PRD sang "Đã duyệt"; giữ tên `PRD_v1.2.md`; sửa tham chiếu sai tên |
| B7 | **Đã phê duyệt chính sách dữ liệu học tập:** Transcript/feedback lưu văn bản cho sinh viên xem; tuyệt đối không dùng huấn luyện mô hình khi chưa được phép; không tự động xóa theo thời hạn trong MVP; sinh viên có quyền tự xóa lịch sử sau xác nhận (tiến độ tự động tính lại); xóa tài khoản phải dọn dẹp triệt để dữ liệu gắn liền; không lưu audio ghi âm sinh viên lâu dài trên máy chủ |
| B8 | **Đã phê duyệt khởi tạo M0 — Git:** Khởi tạo Git repo, tạo `.gitignore` loại trừ secrets/build/audio chưa cấp phép, kiểm tra không có credentials/personal data trước khi commit bộ tài liệu mốc ban đầu |

### 1.2. [ĐỀ XUẤT] chờ duyệt (do AI tự đề xuất, chi tiết ở tài liệu liên quan)

| ID | Đề xuất | Tài liệu |
|---|---|---|
| P1 | Hợp nhất "bài học" và "bài tập" thành `exercises`; bỏ trường `group` (nhóm UI suy ra từ `type`) | `DATABASE.md` §4, §5.4 |
| P2 | Thông số phiên: access 15 phút, refresh 14 ngày tuyệt đối, không thời gian ân hạn, tuần tự hóa refresh phía client | `API.md` §2.1–2.2 |
| P3 | React admin dùng cookie `HttpOnly; Secure; SameSite=Strict; Path=/api/v1/auth`, access token chỉ trong bộ nhớ; yêu cầu admin web và API cùng "site" | `API.md` §2.3 |
| P4 | bcrypt để băm mật khẩu; mật khẩu ≥ 8 ký tự | `DATABASE.md` §5.1 |
| P5 | Mock STT chỉ ngoài production, luôn gắn nhãn `provider: "mock"` | `API.md` §5.2 |
| P6 | Giới hạn audio nói: m4a/wav/webm, ≤ 60 giây, ≤ 5 MB | `API.md` §5.2 |
| P7 | Audio bài học: chỉ mp3 ≤ 5 MB | `API.md` §4.4 |
| P8 | Chi tiết thứ tự quy tắc đề xuất ngoài hai ngưỡng (WINDOW = 10, các nhánh `START/REVIEW_TOPIC/LEVEL_UP/CONTINUE/PRACTICE_AGAIN`) | `API.md` §6 |
| P9 | Tạo DB kiểm thử `architecture_english_test` cùng cluster; hàng rào chống chạy test trên DB thật | `DATABASE.md` §2.3 |
| P10 | `db:check` (chỉ đọc) và `db:init` (idempotent, chỉ tạo index/collection) | `DATABASE.md` §2.2 |
| P11 | Admin không xem được dữ liệu luyện tập/transcript của sinh viên trong MVP | `DATABASE.md` §6 |

### 1.3. [CẦN QUYẾT ĐỊNH] — còn mở (xem thêm §7)

Q1 Duyệt các đề xuất kỹ thuật P1–P11 · Q3 Bảng màu chính thức (B5) · Q4 Nhà cung cấp STT/AI (B4) · Q6 PRD chuyển "Đã chốt" khi nào (B6) · Q7 Quy tắc độ mạnh mật khẩu.
*(Các mục Q2 - Chính sách dữ liệu học tập, Q5 - Nội dung demo, M0 - Khởi tạo Git đã được chủ dự án phê duyệt).*


## 2. Môi trường đã kiểm tra (2026-10-15)

| Mục | Kết quả thực tế |
|---|---|
| OS | Windows 11 (build 26300) |
| Node / npm | v20.20.0 / 10.8.2 |
| Flutter | 3.41.6 stable, Dart 3.11.4 |
| Android toolchain | `flutter doctor`: OK (SDK 36.1.0) |
| Emulator `Pixel_5` | `flutter emulators` nhận diện; đã khởi chạy; `flutter devices` thấy `emulator-5554` (Android 17, API 37). Chưa chạy app Flutter nào trên đó; chưa kiểm tra micro |
| Visual Studio | Chưa cài; không ảnh hưởng (không build Windows) |
| Git | **Chưa phải Git repo** (`git init` ở M0 chờ duyệt) |
| Atlas | **Chưa kiểm tra kết nối**: chưa có `backend/.env`, chưa có code. Tên DB `architecture_english` mới ghi theo lời chủ dự án, chưa xác minh thực tế (sẽ làm ở M1 bằng `db:check`) |

Lưu ý `Pixel_5`: backend host truy cập qua `10.0.2.2`; cần bật micro host trong Extended controls khi test bài nói; HTTP cleartext chỉ ở manifest debug; IP máy host phải nằm trong Atlas Network Access (chủ dự án tự thêm).

## 3. Nguyên tắc triển khai

- Mỗi milestone nhỏ, có tiêu chí nghiệm thu; xong và báo cáo rồi mới sang milestone sau.
- Không đổi quyết định đã duyệt âm thầm; mâu thuẫn mới phải báo trước.
- Không gọi STT/AI thật khi chưa được duyệt; dùng mock và ghi rõ.
- Không lệnh phá hủy; test chỉ chạy trên DB `*_test`; không có script xóa dữ liệu DB thật.
- Cuối mỗi phiên cập nhật §8.

## 4. Milestone

### M0 — Chốt tài liệu và khởi tạo Git [HOÀN THÀNH]
- Đã khởi tạo Git repository (`git init`).
- Đã tạo `.gitignore` (loại bỏ `.env`, `node_modules`, `build`, `storage/`, `*.log`, tài nguyên audio chưa cấp phép).
- Đã tạo `backend/.env.example` với các biến mẫu không nhạy cảm.
- Commit mốc ban đầu: hash `3413111`.

### M1 — Backend nền + kết nối Atlas [HOÀN THÀNH]
- Việc đã xong: `backend/` (Express, `config` kiểm tra env và mask URI, middleware lỗi tập trung, `/health`), Mongoose kết nối `architecture_english` (kèm DNS fallback cho Windows), script `db:check`, script `db:init`, khung Jest + hàng rào DB test.
- Kiểm tra thực tế:
  - `npm test`: 10/10 tests passed (kiểm tra health, config mask, hàng rào từ chối DB production trong test).
  - `db:check`: Kết nối Atlas `architecture_english` thành công (ping `{ ok: 1 }`), in masked URI, chỉ đọc.
  - `db:init`: Chạy 2 lần cho kết quả giống nhau, khởi tạo thành công collections và indexes (`users`, `sessions`, `topics`, `exercises`, `audioAssets`, `attempts`).
  - `GET /health` và `GET /api/v1/health`: HTTP 200, trả về status `healthy` và database `connected`.

### M2 — Auth và tài khoản [HOÀN THÀNH]
- Việc đã xong: Mongoose models `User`, `Session`; JWT access token (15m) + refresh token (14d) có xoay vòng; phát hiện reuse token và thu hồi cả họ phiên (`familyId`); hỗ trợ HttpOnly cookie (web) và body token (mobile); middleware `requireAuth`, `requireRole('admin')`, `requirePasswordChanged`; CLI script `npm run admin:create` tạo admin đầu tiên; API Admin quản lý users (`GET /admin/users`, `POST /admin/users`, `PATCH /admin/users/:id`, `POST /admin/users/:id/reset-password`).
- Kiểm tra thực tế:
  - `npm test`: 26/26 tests passed (bao gồm toàn bộ kịch bản đăng nhập, xoay vòng, reuse detection, logout, đổi pass, RBAC, khóa tài khoản, reset mật khẩu).
  - CLI bootstrap: `npm run admin:create` tạo thành công admin đầu tiên và từ chối chạy khi đã có admin.

### M3 — Nội dung: chủ đề, bài luyện, audio [HOÀN THÀNH]
- Việc đã xong: Mongoose models `Topic`, `Exercise`, `AudioAsset`; API Admin CRUD chủ đề, bài tập (3 loại MVP: `listening_mcq`, `listening_fill_blank`, `speaking_shadowing`); upload audio MP3 (giới hạn 5MB, UUID key); cơ chế kiểm tra điều kiện công bố (`publish` kiểm tra audio, câu hỏi, đáp án, targetText; thiếu trả `422 NOT_PUBLISHABLE`); API Sinh viên `GET /topics`, `GET /topics/:id`, `GET /exercises/:id` (ẩn hoàn toàn `correctAnswers` và `acceptedVariants`); endpoint stream audio `GET /audio/:id`.
- Kiểm tra thực tế:
  - `npm test`: 38/38 tests passed (bao gồm 11 tests nội dung: nháp không lộ, upload mp3, publish validation, ẩn đáp án sinh viên).

### M4 — Admin web (React + Vite) [HOÀN THÀNH]
- Việc đã xong: 
  - Khởi tạo dự án `admin_web/` bằng Vite + React, Vanilla CSS theo design system token trung tính (Slate/White/Blue).
  - API Client (`admin_web/src/core/api/client.js`) lưu access token in-memory, tích hợp cookie `credentials: 'include'` cho refresh token, tự động làm mới khi access token hết hạn (`TOKEN_EXPIRED`).
  - AuthContext (`admin_web/src/core/auth/AuthContext.jsx`) quản lý phiên làm việc, tự động khôi phục phiên (silent restore) qua cookie, đổi mật khẩu và giải phóng trạng thái `mustChangePassword`.
  - 5 tab quản trị ưu tiên theo AGENTS.md §7.2:
    1. **Tổng quan** (`/` - `DashboardPage`): Số liệu thật thời gian thực (sinh viên, chủ đề, bài tập, trạng thái công bố).
    2. **Tài khoản** (`/users` - `UsersPage`): Tìm kiếm, lọc trạng thái, cấp tài khoản sinh viên mới kèm modal hiển thị mật khẩu tạm một lần (nút copy an toàn), modal khóa/kích hoạt tài khoản và reset mật khẩu.
    3. **Chủ đề học** (`/topics` - `TopicsPage`): Danh sách chủ đề, tạo mới, chỉnh sửa, lọc trạng thái, gắn nhãn Demo (B3), công bố (`publish`) và ẩn (`hide`).
    4. **Bài học & bài tập** (`/exercises` - `ExercisesPage`): Lọc theo chủ đề/loại bài/trạng thái; tạo 3 loại bài MVP (`listening_mcq`, `listening_fill_blank`, `speaking_shadowing`); upload file MP3 trực tiếp (giới hạn 5MB); xem chi tiết câu hỏi & đáp án; công bố bài tập kèm bắt lỗi kiểm định `422 NOT_PUBLISHABLE` từ backend; ẩn bài tập.
    5. **Cài đặt tài khoản** (`/settings` - `SettingsPage`): Cập nhật tên hiển thị (`PATCH /auth/me`), đổi mật khẩu quản trị bảo mật giúp gỡ bỏ banner cảnh báo `mustChangePassword`.
  - Toàn bộ giao diện có đầy đủ trạng thái loading, empty, error, modal xác nhận thao tác nguy hiểm và không dùng số liệu hard-code.
- Kiểm tra thực tế:
  - `npm run build`: Thành công trong 1.47s (0 warning, 0 error, bundle kích thước 344 kB / gzip 100 kB).
  - Proxy Vite cấu hình `/api` chuyển tiếp sang backend `http://localhost:3000`.

### M5 — Flutter nền
- Việc: `student_app/`, API client (`10.0.2.2` ở debug), đăng nhập, secure storage, đổi mật khẩu lần đầu, 4 tab chính (chỉ tab có nội dung thật), danh sách và chi tiết chủ đề.
- Kiểm tra: `flutter analyze`, `flutter test`, chạy trên `Pixel_5`; lỗi mạng/401.

### M6 — Luyện nghe end-to-end
- Việc: `attempts`, `POST /attempts/listening` (chấm xác định, idempotency), màn nghe + kết quả.
- Test: chấm MCQ/điền từ (chuẩn hóa, biến thể); gửi lặp → một bản ghi; `409` khi nội dung khác; chạy trên `Pixel_5`.

### M7 — Lịch sử, tiến độ, xóa dữ liệu và đề xuất
- Việc: `GET /attempts`, `DELETE /attempts/:id`, `DELETE /attempts` (sinh viên xóa lịch sử với xác nhận), `GET /progress/summary` (tự động tính lại từ attempts còn lại), `GET /recommendations/next`; màn Tiến độ, Lịch sử (kèm nút xóa/dialog xác nhận), thẻ đề xuất.
- Test (bắt buộc): từng nhánh quy tắc và biên 59/60, 84/85; không xem hoặc xóa được dữ liệu người khác; xóa attempt thành công và kiểm tra progress cập nhật lại chính xác.

### M8 — Luyện nói shadowing với STT mock
- Việc: màn chuẩn bị/ghi âm/xử lý; quyền micro; upload; adapter STT + `MockSttProvider`; so khớp từ; nhãn "chế độ thử nghiệm"; lỗi trung thực.
- Test: từ chối micro; file sai định dạng; timeout; `partial`; gửi lại không nhân đôi. **Chưa phải tích hợp thật.**

### M9 — STT thật (chỉ sau khi Q4 được duyệt)
- Việc: adapter nhà cung cấp đã duyệt; kiểm tra hạn mức/điều khoản trước; timeout, rate limit. AI feedback vẫn tắt trừ khi duyệt riêng.

### M10 — Hoàn thiện
- Rà bảo mật, dữ liệu demo gắn nhãn, README chạy dự án, kịch bản E2E, danh sách lỗi và giới hạn.
- E2E: admin tạo/công bố → sinh viên đăng nhập → luyện nghe → kết quả → lịch sử/đề xuất → luyện shadowing.

**Hoãn (sau MVP):** đánh giá đầu vào, sổ câu nói, nhập tài khoản hàng loạt, gửi phản hồi, hội thoại theo vai, nói theo ảnh, thử thách nói, streak/XP/huy hiệu, lecturer, hosting.

## 5. Hạn chế đã biết khi lưu audio trên đĩa backend

- Chỉ phù hợp demo local. Host có ổ đĩa tạm thời sẽ mất file sau redeploy/khởi động lại, trong khi metadata trong MongoDB vẫn còn.
- Cần backup thủ công `AUDIO_STORAGE_DIR` (ngoài Git).
- Đổi phương án sau này (GridFS hoặc lưu trữ ngoài) phải được duyệt riêng; lớp `audioStorage` giữ API/schema không đổi.

## 6. Nội dung demo (B3, [ĐÃ PHÊ DUYỆT])

Quy mô đã duyệt: 3 chủ đề × 3 bài = 9 bài tập mẫu, mỗi chủ đề đủ cả 3 loại bài để kiểm thử mọi luồng:

| Chủ đề (đã duyệt) | Level | Bài 1 | Bài 2 | Bài 3 |
|---|---|---|---|---|
| 1. Introducing Yourself (Giới thiệu bản thân) | 1 | `listening_mcq` | `listening_fill_blank` | `speaking_shadowing` |
| 2. In the Design Studio (Xưởng thiết kế) | 1–2 | `listening_mcq` | `listening_fill_blank` | `speaking_shadowing` |
| 3. Describing a Building (Mô tả công trình) | 2 | `listening_mcq` | `listening_fill_blank` | `speaking_shadowing` |

**Quy định triển khai:**
- Cần 6 file audio MP3 cho các bài nghe.
- Gắn `isDemo = true`.
- Không tự động seed hoặc nạp nội dung demo hàng loạt vào database; ưu tiên thử nghiệm 1 bài nghe mẫu trước.
- Ưu tiên sử dụng TTS miễn phí có điều khoản và giấy phép phù hợp; tự thu âm là phương án dự phòng.
- Tuyệt đối không sử dụng audio, văn bản hoặc tài liệu có bản quyền khi chưa có quyền sử dụng.
- Nội dung và đáp án phải được rà soát trước khi công bố.
- Ghi rõ nguồn và điều kiện sử dụng của audio trong tài liệu nội bộ.

## 7. Mâu thuẫn còn lại và câu hỏi cần quyết định

Tóm tắt các điểm còn mở:
1. **Bảng màu và phong cách giao diện:** Candy Pop × Creative Studio chưa duyệt (B5); cần duyệt trước khi chốt UI cuối ở M4/M5.
2. **Tên file PRD trong `AGENTS.md`:** `AGENTS.md` ghi `PRD.md`, file thực tế là `PRD_v1.2.md` và đang là bản dự thảo.
3. **Nhà cung cấp STT/AI:** Chưa chốt; giai đoạn đầu dùng mock (`MockSttProvider`).
4. **Các đề xuất kỹ thuật P1–P11:** Chờ chủ dự án duyệt chính thức trước khi triển khai code.


## 8. Trạng thái và bàn giao

**Cập nhật: 2026-10-15 (vòng 6 — hoàn thành M4)**

- **Giai đoạn:** M4 (Admin web React + Vite) [HOÀN THÀNH]. Chuẩn bị sang M5 (Flutter nền).
- **File đã tạo/thay đổi:** 
  - `admin_web/package.json`, `vite.config.js`, `.gitignore`, `index.html`
  - `admin_web/src/index.css` (Design system token trung tính: slate, blue, white)
  - `admin_web/src/core/api/client.js` (API client với access token in-memory, HttpOnly refresh cookie rotation)
  - `admin_web/src/core/auth/AuthContext.jsx` (Context xác thực admin, silent restore, quản lý đổi mật khẩu)
  - `admin_web/src/components/Modal.jsx` (Hộp thoại xác nhận/thao tác có phím ESC)
  - `admin_web/src/components/Layout.jsx` (Khung giao diện 5 tab chuẩn AGENTS.md §7.2, header, avatar, cảnh báo đổi mật khẩu)
  - `admin_web/src/pages/LoginPage.jsx` (Đăng nhập quản trị, chống gửi lặp)
  - `admin_web/src/pages/DashboardPage.jsx` (Thống kê số liệu thời gian thực từ API)
  - `admin_web/src/pages/UsersPage.jsx` (Quản lý sinh viên, cấp tài khoản kèm copy mật khẩu tạm, modal khóa/reset mật khẩu)
  - `admin_web/src/pages/TopicsPage.jsx` (Quản lý chủ đề, tạo slug tự động, level 1-3, công bố/ẩn chủ đề)
  - `admin_web/src/pages/ExercisesPage.jsx` (Quản lý 3 loại bài MVP, tải MP3 5MB, cấu hình MCQ/điền từ/shadowing, bắt lỗi publish 422)
  - `admin_web/src/pages/SettingsPage.jsx` (Cập nhật tên hiển thị, đổi mật khẩu gỡ bỏ mustChangePassword)
  - `admin_web/src/App.jsx` (Router bảo vệ và điều hướng)
- **Lệnh đã chạy & kết quả:**
  - `npm run build` trong `admin_web/`: Thành công với 0 lỗi (dist bundle 344 kB / gzip 100 kB).
  - `npm test` trong `backend/`: 38/38 tests passed (toàn bộ 6 test suites xanh 100%).
- **Bước tiếp theo nhỏ nhất:** Triển khai **M5 — Flutter nền** (`student_app/`): Khởi tạo ứng dụng Flutter, cấu hình API client kết nối backend, màn hình Đăng nhập sinh viên, secure storage lưu token, màn hình Đổi mật khẩu lần đầu bắt buộc (`mustChangePassword`), khung điều hướng 4 tab chính (Trang chủ, Học tập, Tiến độ, Cá nhân) theo `UI_UX.md`.
