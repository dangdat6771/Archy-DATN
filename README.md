# Archy — Hệ thống Giao tiếp Tiếng Anh Cơ bản cho Sinh viên Kiến trúc

> **Đồ án Tốt nghiệp ngành Công nghệ Thông tin**  
> **Trường Đại học Kiến trúc Đà Nẵng — Khoa Công nghệ Thông tin**  
> - **Sinh viên thực hiện:** Đặng Thành Đạt (`MSSV: 2251220273`)  
> - **Giảng viên hướng dẫn:** TS. Đặng Hùng Vĩ  
> - **Video Demo hệ thống (5 phút):** [https://youtu.be/qAEsvRyz3oU](https://youtu.be/qAEsvRyz3oU)

---

## 1. Giới thiệu tổng quan

**Archy** là nền tảng luyện tập kỹ năng **Nghe – Nói tiếng Anh giao tiếp cơ bản (chuẩn CEFR A1–A2)** thiết kế riêng cho sinh viên Kiến trúc. Hệ thống kết hợp mô hình sư phạm theo tiến độ (**Học theo Lộ trình 3 giai đoạn**, **Thi vượt 4 phần**, **Học tự chọn có kiểm soát**), trí tuệ nhân tạo đa phương thức **Google Gemini Multimodal API** (nhận dạng giọng nói chống ảo giác, hội thoại nhập vai theo hạn mức) và mô hình đánh giá **Human-in-the-Loop** (Giảng viên Khoa Ngoại ngữ chấm bài Nói theo tình huống bằng thang Rubric 4 tiêu chí).

---

## 2. Kiến trúc 03 Phân hệ

```text
Archy/
├── backend/       # Máy chủ RESTful API (Node.js / Express.js + PostgreSQL 20 bảng + Cloudflare R2 + Gemini AI)
├── admin_web/     # Cổng Web Giảng viên Khoa Ngoại ngữ & Quản trị viên (React + Vite, phân quyền RBAC)
└── student_app/   # Ứng dụng di động đa nền tảng cho Sinh viên (Flutter — Candy Pastel 3D UI)
```

### Tính năng nổi bật theo 03 đối tượng (RBAC tách bạch nhiệm vụ)
- **Sinh viên (`student_app` — Flutter):**
  - **Học theo Lộ trình 3 giai đoạn** (*Làm quen → Hiểu → Vận dụng*): hoàn thành Nghe (`≥80%`) & Nói (*Gần đúng/Rõ*) để bật sáng từng giai đoạn và mở khóa bài học tiếp theo; hỗ trợ lưu phiên làm dở (`Pause/Resume 24h`) và Ôn tập bù lỗ hổng (*Remediation*).
  - **Thi vượt 4 phần liên tục** (*MCQ → Điền từ → Sắp xếp từ → Shadowing*, 2 câu/dạng do Giảng viên chọn), giới hạn `1 lượt/24h`.
  - **Học tự chọn có kiểm soát:** Trọn bộ **8 dạng bài Nghe – Nói** (5 Nghe + 3 Nói) đồng bộ khóa mở theo Lộ trình.
  - **Luyện nói AI & Tiện ích:** Shadowing chống ảo giác STT, Hội thoại AI tự do theo tình huống (Rubric 3 tiêu chí), Từ điển AI nổi `Aa`, Lịch sử luyện tập và **Góp ý & Báo lỗi** hai chiều.
- **Giảng viên Khoa Ngoại ngữ (`admin_web` — vai trò `lecturer`):**
  - Biên soạn Chủ đề, Bài học, 8 dạng bài luyện tập, quản lý tệp Audio/Hình ảnh trên **Cloudflare R2** và gửi kiểm duyệt.
  - Cấu hình **Ngân hàng Thi vượt** (tối đa 2 câu/dạng).
  - **Chấm bài Nói theo tình huống** (nghe trực tiếp tệp WAV từ R2, xem bản gỡ băng AI, chấm **Rubric 4 tiêu chí** & gửi nhận xét đồng bộ về app Sinh viên).
- **Quản trị viên (`admin_web` — vai trò `admin`):**
  - Quản lý người dùng & phân quyền **RBAC** (xác thực JWT xoay vòng Refresh Token qua HttpOnly Cookie, mã hóa Bcrypt).
  - Kiểm duyệt xuất bản học liệu, cấu hình dịch vụ **Gemini AI**, giám sát **Nhật ký kiểm toán (`Audit Logs`)** và **Quản lý Phản hồi & Đề xuất từ Sinh viên**.

---

## 3. Công nghệ sử dụng

| Phân hệ | Công nghệ chính |
| :--- | :--- |
| **Backend API** | Node.js (≥ 20), Express.js, PostgreSQL (20 bảng + JSONB), JWT, Bcrypt |
| **AI & Lưu trữ Đám mây** | Google Gemini Multimodal API, Cloudflare R2 (S3-compatible Object Storage) |
| **Cổng Web (`admin_web`)** | React 19, Vite, React Router, Lucide Icons |
| **Ứng dụng Di động (`student_app`)** | Flutter (Dart ≥ 3.11), Provider, `audioplayers`, `SmoothAudioService` |

---

## 4. Hướng dẫn cài đặt và khởi chạy nhanh

### Bước 1: Cơ sở dữ liệu & Máy chủ Backend (`backend/`)
1. Tạo cơ sở dữ liệu PostgreSQL tên `archy` và thực thi lần lượt 10 tệp migration trong `backend/src/database/migrations/` (`01_auth.sql` → `10_feedback.sql`).
2. Sao chép tệp mẫu `backend/.env.example` thành `backend/.env` và điền các biến môi trường (`DATABASE_URL`, `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `GEMINI_API_KEY`, `R2_*`).
3. Khởi chạy máy chủ tại cổng `3000`:
   ```bash
   cd backend
   npm install
   npm start
   ```

### Bước 2: Cổng Web Giảng viên & Quản trị (`admin_web/`)
```bash
cd admin_web
npm install
npm run dev
```
Truy cập giao diện Web tại `http://localhost:5173`.

### Bước 3: Ứng dụng Sinh viên (`student_app/`)
```bash
cd student_app
flutter pub get
flutter run
```
*(Hỗ trợ chạy trên thiết bị Android thực tế, Android Emulator hoặc trình duyệt Web).*
