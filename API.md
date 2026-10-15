# API.md — Hợp đồng API

> **Trạng thái:** BẢN NHÁP v2, chờ chủ dự án duyệt. Chưa có endpoint nào được triển khai.
> **Nhãn:** [ĐÃ XÁC NHẬN] / [ĐỀ XUẤT] / [CẦN QUYẾT ĐỊNH] (xem `DATABASE.md` §0). Chi tiết endpoint/field chưa ghi nhãn đều là **[ĐỀ XUẤT]** cho tới khi chủ dự án duyệt tài liệu này.
> Giữ nguyên nguyên tắc `ARCHITECTURE.md`: REST/JSON, prefix `/api/v1`, backend là nguồn quyết định, không đăng ký công khai.

## 1. Quy ước chung

- Base path `/api/v1`. Dev: backend `http://localhost:3000` (cổng [ĐỀ XUẤT]).
- Emulator Android `Pixel_5` [ĐÃ XÁC NHẬN] truy cập backend trên máy host qua `http://10.0.2.2:3000`; HTTP cleartext chỉ bật trong cấu hình debug của Android, không bật ở release.
- JSON: `application/json`; upload: `multipart/form-data`. Thời gian: ISO 8601 UTC.
- Xác thực: `Authorization: Bearer <accessToken>`.

### 1.1. Response

Thành công `{ "success": true, "data": … }`; danh sách thêm `"meta": { page, limit, total }`.
Lỗi:
```json
{ "success": false, "error": { "code": "VALIDATION_ERROR", "message": "…", "details": [ { "field": "email", "message": "…" } ] } }
```
Không trả stack trace, secret hay chi tiết nội bộ.

### 1.2. Mã lỗi

| HTTP | `code` | Dùng khi |
|---|---|---|
| 400 | `VALIDATION_ERROR` | Thiếu/sai kiểu/ID không hợp lệ/vượt độ dài |
| 400 | `INVALID_AUDIO` | Audio sai định dạng, quá lớn hoặc quá dài |
| 401 | `UNAUTHENTICATED` | Thiếu hoặc sai access token |
| 401 | `TOKEN_EXPIRED` | Access token hết hạn |
| 401 | `INVALID_CREDENTIALS` | Đăng nhập sai (thông báo chung) |
| 401 | `REFRESH_INVALID` | Refresh token không hợp lệ, hết hạn hoặc đã thu hồi |
| 401 | `REFRESH_REUSED` | Refresh token đã dùng bị gửi lại; cả họ phiên bị thu hồi |
| 403 | `FORBIDDEN` | Sai vai trò hoặc không phải chủ sở hữu |
| 403 | `ACCOUNT_DISABLED` | Tài khoản bị khóa |
| 403 | `PASSWORD_CHANGE_REQUIRED` | `mustChangePassword = true`; chỉ cho đổi mật khẩu/đăng xuất |
| 404 | `NOT_FOUND` | Không có tài nguyên hoặc chưa công bố/không thuộc quyền |
| 409 | `CONFLICT` | Email trùng, trạng thái không hợp lệ |
| 409 | `SUBMISSION_CONFLICT` | Cùng `submissionId`, nội dung khác |
| 413 | `PAYLOAD_TOO_LARGE` | Vượt dung lượng |
| 422 | `NOT_PUBLISHABLE` | Nội dung chưa đủ điều kiện công bố |
| 429 | `RATE_LIMITED` | Quá tần suất |
| 502 | `UPSTREAM_ERROR` | STT/AI lỗi hoặc trả dữ liệu không hợp lệ |
| 503 | `SERVICE_UNAVAILABLE` | Dịch vụ STT/AI chưa bật hoặc hết hạn mức |
| 500 | `INTERNAL_ERROR` | Lỗi không lường trước |

## 2. Phiên đăng nhập

Quyết định đã xác nhận: **JWT access token + refresh token xoay vòng, có thu hồi phiên** [ĐÃ XÁC NHẬN: A6]. Flutter dùng secure storage [ĐÃ XÁC NHẬN: A7]. Các thông số và chi tiết bên dưới là **[ĐỀ XUẤT]**.

### 2.1. Thời hạn

| Thành phần | Giá trị đề xuất | Cấu hình |
|---|---|---|
| Access token (JWT, ký HS256) | 15 phút | `JWT_ACCESS_TTL` |
| Refresh token | 14 ngày tuyệt đối kể từ lúc đăng nhập; **không** gia hạn khi xoay vòng | `REFRESH_TTL_DAYS` |
| Idle timeout | Không có trong MVP | |

Access token chứa `sub` (userId), `role`, `tokenVersion`, `exp`. Backend **vẫn đọc user từ DB** mỗi request để kiểm tra `status`, `role` thực và so `tokenVersion`; không tin riêng nội dung token.
Refresh token: chuỗi ngẫu nhiên ≥ 256 bit, chỉ lưu SHA-256 trong `sessions`.

### 2.2. Đăng nhập, xoay vòng, thu hồi

1. **Login:** tạo `familyId` mới, sinh access + refresh, lưu bản ghi `sessions`.
2. **Refresh:** kiểm tra hash tồn tại, chưa hết hạn, chưa thu hồi, user còn `active` và `tokenVersion` khớp. Thành công: đánh dấu token cũ `revokedAt`, `revokedReason = rotated`, `replacedByHash`; phát hành cặp mới cùng `familyId`, giữ nguyên `expiresAt`.
3. **Tái sử dụng (reuse):** nếu refresh token đã bị `rotated` (hoặc thu hồi) mà bị gửi lại → coi là có thể bị đánh cắp: thu hồi **toàn bộ họ phiên** (`revokedReason = reuse_detected`), trả `401 REFRESH_REUSED`; client phải đăng nhập lại. Không có thời gian ân hạn trong MVP; client Flutter/React phải tuần tự hóa việc refresh (một yêu cầu refresh tại một thời điểm, các yêu cầu khác chờ kết quả) để tránh tự kích hoạt reuse.
4. **Logout:** thu hồi họ phiên hiện tại (`logout`). Client xóa token cục bộ dù server trả lỗi mạng.
5. **Hết hạn:**
   - Access hết hạn → `401 TOKEN_EXPIRED`; client gọi refresh đúng một lần rồi thử lại yêu cầu ban đầu một lần.
   - Refresh hết hạn/không hợp lệ → `401 REFRESH_INVALID`; client xóa phiên và về màn hình đăng nhập.
6. **Khóa tài khoản (admin):** `status = disabled`, `tokenVersion` tăng, thu hồi mọi họ phiên (`account_disabled`). Request kế tiếp với access token cũ bị `403 ACCOUNT_DISABLED` (vì kiểm DB). Refresh bị từ chối. Đăng nhập bị từ chối bằng thông báo chung `INVALID_CREDENTIALS` để không lộ trạng thái.
7. **Đổi/reset mật khẩu:** tăng `tokenVersion`, thu hồi mọi họ phiên (`password_changed`/`admin_reset`); đổi mật khẩu thành công trả cặp token mới cho phiên hiện tại.
8. Dọn dẹp: TTL index xóa bản ghi sau `expiresAt`.

### 2.3. Cách mang refresh token theo client

| Client | Access token | Refresh token | Nhãn |
|---|---|---|---|
| Flutter | Bộ nhớ ứng dụng (có thể lưu secure storage) | Trong body response; lưu bằng secure storage (Keystore/Keychain) | [ĐÃ XÁC NHẬN] |
| React admin | Chỉ trong bộ nhớ (biến JS), không `localStorage` | **Cookie `HttpOnly` + `Secure` + `SameSite=Strict`, `Path=/api/v1/auth`**; không có trong body response | [ĐỀ XUẤT] |

Login/refresh nhận `clientType: "web" | "mobile"` (hoặc phân biệt bằng endpoint), chỉ quyết định cách **chuyển** token; không ảnh hưởng quyền.

**Đánh giá phương án cookie cho React [ĐỀ XUẤT, cần duyệt]:**
- *Ưu:* JavaScript (và XSS) không đọc được refresh token; không dùng `sessionStorage`.
- *Điều kiện:* Admin web và API phải **cùng "site"** (cùng domain đăng ký; cổng khác nhau vẫn cùng site). Local: `localhost:5173` ↔ `localhost:3000` là cùng site nên `SameSite=Strict` hoạt động; trình duyệt chấp nhận cookie `Secure` trên `localhost`. Nếu sau này deploy admin và API ở hai domain khác nhau, phương án này cần thiết kế lại (`SameSite=None` + biện pháp CSRF mạnh hơn) và phải được duyệt.
- *CSRF:* `SameSite=Strict`, cookie chỉ gửi tới `Path=/api/v1/auth`; endpoint refresh/logout bằng cookie yêu cầu header tùy chỉnh `X-Requested-With: admin-web` và kiểm tra `Origin` nằm trong `CORS_ORIGINS`. CORS bật `credentials` chỉ cho các origin được cấu hình.
- *Khi tải lại trang:* admin web gọi refresh bằng cookie để lấy access token mới; nếu thất bại thì về trang đăng nhập.
- *Nhược:* phức tạp hơn một chút (CORS credentials, cấu hình cookie theo môi trường).
- *Phương án dự phòng nếu bạn không muốn cookie:* refresh trong `sessionStorage` (đơn giản, nhưng XSS đọc được) — **không khuyến nghị**.

### 2.4. Cấp tài khoản và mật khẩu [ĐÃ XÁC NHẬN: A8; chi tiết đề xuất]

- Admin đầu tiên: script CLI (`DATABASE.md` §7); mật khẩu ngẫu nhiên hiển thị một lần; phải đổi ở lần đăng nhập đầu.
- Admin tạo sinh viên: hệ thống sinh mật khẩu tạm ngẫu nhiên, trả **một lần** trong response; `mustChangePassword = true`.
- Khi `mustChangePassword = true`, mọi endpoint (trừ `/me/change-password`, `/auth/logout`, `/me`) trả `403 PASSWORD_CHANGE_REQUIRED`.
- Mật khẩu mới: ≥ 8 ký tự, khác mật khẩu hiện tại (quy tắc độ mạnh khác: [CẦN QUYẾT ĐỊNH]).
- Không có "quên mật khẩu" tự phục vụ; admin reset thủ công. Không dựng liên kết giả trên UI.

## 3. Endpoint dùng chung

| Method | Path | Auth | Mô tả |
|---|---|---|---|
| GET | `/health` | không | `{ status: "ok" }`, không lộ cấu hình |
| POST | `/auth/login` | không | `{ email, password, clientType }` → access (+ refresh theo §2.3) + `user` |
| POST | `/auth/refresh` | refresh token | Xoay vòng (§2.2) |
| POST | `/auth/logout` | refresh token | Thu hồi họ phiên |
| GET | `/me` | access | Hồ sơ |
| PATCH | `/me` | access | Chỉ `displayName`; mọi trường khác bị từ chối |
| POST | `/me/change-password` | access | `{ currentPassword, newPassword }` |

`user`: `{ id, email, displayName, role, mustChangePassword }`; không bao giờ trả `passwordHash`.
Rate limit đề xuất: login 10 lần/15 phút theo IP+email.

## 4. Endpoint admin (role `admin`)

### 4.1. Tài khoản

| Method | Path | Mô tả |
|---|---|---|
| GET | `/admin/users?page&limit&role&status&q` | Danh sách; không trả dữ liệu luyện tập |
| POST | `/admin/users` | `{ email, displayName }`; **vai trò luôn là `student`**; trả `temporaryPassword` một lần |
| PATCH | `/admin/users/:id` | `displayName`, `status`; không đổi `role`, không tự sửa chính mình |
| POST | `/admin/users/:id/reset-password` | Sinh mật khẩu tạm mới (trả một lần) |

MVP chỉ có `student` và `admin` [ĐÃ XÁC NHẬN: A5]; không có endpoint tạo/nâng quyền admin; admin mới chỉ tạo qua script CLI. Không xóa cứng tài khoản. Nhập hàng loạt: **hoãn** [ĐÃ XÁC NHẬN: B2].

### 4.2. Chủ đề

| Method | Path | Mô tả |
|---|---|---|
| GET | `/admin/topics?page&limit&status` | |
| POST | `/admin/topics` | Tạo `draft` |
| GET/PATCH | `/admin/topics/:id` | PATCH bỏ qua `status` |
| POST | `/admin/topics/:id/publish` | Kiểm tra điều kiện; lỗi → `422 NOT_PUBLISHABLE` |
| POST | `/admin/topics/:id/hide` | |

### 4.3. Bài luyện

| Method | Path | Mô tả |
|---|---|---|
| GET | `/admin/exercises?topicId&status&skill&page&limit` | |
| POST | `/admin/exercises` | Tạo `draft`; `type` ∈ {`listening_mcq`, `listening_fill_blank`, `speaking_shadowing`} |
| GET/PATCH | `/admin/exercises/:id` | Giữ nguyên `qid` khi sửa |
| POST | `/admin/exercises/:id/publish` | `422 NOT_PUBLISHABLE` nếu thiếu (`details` nêu rõ) |
| POST | `/admin/exercises/:id/hide` | |

Body mẫu `listening_mcq`:
```json
{ "topicId": "…", "type": "listening_mcq", "title": "…", "level": 1, "instructions": "…",
  "transcript": "…", "audioAssetId": "…",
  "questions": [ { "qid": "q1", "prompt": "…", "options": ["A","B","C"], "correctAnswers": ["B"], "explanation": "…" } ] }
```
`listening_fill_blank`: `prompt` chứa `___`, có `correctAnswers`/`acceptedVariants`.
`speaking_shadowing`: `{ "speaking": { "targetText": "…", "maxSeconds": 30 } }`.

### 4.4. Audio bài học (lưu đĩa backend) [ĐÃ XÁC NHẬN: A9]

| Method | Path | Mô tả |
|---|---|---|
| POST | `/admin/audio` | field `file`; chỉ `audio/mpeg`; ≤ 5 MB (đề xuất); kiểm tra magic bytes; tên file do server sinh |
| DELETE | `/admin/audio/:id` | Từ chối nếu đang dùng bởi exercise `published`; đặt `removed` |

Hạn chế: xem `DATABASE.md` §5.5 (đĩa tạm thời khi lên hosting).

### 4.5. Tổng quan

`GET /admin/overview` → `{ activeUsers, publishedTopics, publishedExercises }` từ dữ liệu thật.

## 5. Endpoint sinh viên (role `student`)

| Method | Path | Mô tả |
|---|---|---|
| GET | `/topics?level&page&limit` | Chỉ `published` và có exercise `published` |
| GET | `/topics/:id` | Chi tiết + exercise đã công bố (không đáp án) |
| GET | `/exercises/:id` | Nội dung làm bài; **không** có `correctAnswers`, `acceptedVariants`, `explanation` |
| GET | `/audio/:id` | Stream có xác thực, hỗ trợ `Range`; chỉ audio của exercise `published` |
| POST | `/attempts/listening` | §5.1 |
| POST | `/attempts/speaking` | §5.2 |
| GET | `/attempts?page&limit&skill&topicId` | Lịch sử của chính mình |
| GET | `/attempts/:id` | Chi tiết; không phải của mình → `404` |
| DELETE | `/attempts/:id` | Xóa một lần luyện tập của mình (kiểm tra sở hữu) |
| DELETE | `/attempts` | Xóa toàn bộ lịch sử của mình (body `{ confirm: true }`) |
| GET | `/progress/summary` | §5.3 |
| GET | `/recommendations/next` | §6 |

### 5.1. `POST /attempts/listening`

```json
{ "submissionId": "uuid-v4-do-client-sinh", "exerciseId": "…",
  "answers": [ { "qid": "q1", "value": "B" } ] }
```
Response `201` (lần đầu) hoặc `200` (gửi lại cùng `submissionId` và cùng nội dung):
```json
{ "success": true, "data": { "attemptId": "…", "idempotentReplay": false,
  "result": { "correct": 3, "total": 4, "percent": 75 },
  "items": [ { "qid": "q1", "isCorrect": true, "correctAnswers": ["B"], "explanation": "…" } ] } }
```
Quy tắc:
- Server chấm bằng logic xác định; bỏ qua mọi điểm do client gửi. Không dùng AI.
- Điền từ: chuẩn hóa (trim, chữ thường, gộp khoảng trắng, bỏ dấu câu cuối) rồi so với `correctAnswers` ∪ `acceptedVariants`.
- `qid` lạ hoặc trùng → `400`; thiếu câu trả lời → tính sai.
- Cùng `submissionId`, nội dung khác → `409 SUBMISSION_CONFLICT`.
- Exercise chưa công bố hoặc không phải loại nghe → `404`/`400`.
- Chỉ trả đáp án/giải thích sau khi đã chấm và lưu thành công.

### 5.2. `POST /attempts/speaking` (shadowing)

`multipart/form-data`: `submissionId`, `exerciseId`, `durationSec`, `audio`.

Giới hạn audio [ĐỀ XUẤT, chờ duyệt]: `audio/mp4` (m4a/aac), `audio/wav`, `audio/webm`; ≤ 60 giây; ≤ 5 MB; kiểm tra magic bytes; timeout STT 30 giây; 10 lượt/giờ/người dùng.

```json
{ "success": true, "data": {
  "attemptId": "…", "status": "completed | partial | failed",
  "stt": { "provider": "mock | <nhà cung cấp>", "status": "ok | failed", "transcript": "…", "errorCode": null },
  "similarity": { "percent": 82, "matchedWords": 9, "totalWords": 11, "missingWords": ["…"] },
  "feedback": { "status": "skipped | ok | failed", "text": null, "errorCode": null } } }
```
- **Không chấm phát âm.** `similarity` là so khớp từ giữa transcript và `targetText` (chuẩn hóa chữ thường, bỏ dấu câu); UI phải ghi rõ đây là mức khớp nội dung nhận dạng được, có thể sai do nhận dạng giọng nói [ĐÃ XÁC NHẬN: A12].
- `feedback.status` mặc định `skipped`: AI feedback thật **tắt mặc định** [ĐÃ XÁC NHẬN: A12].
- Nhà cung cấp STT/AI **chưa chốt** [ĐÃ XÁC NHẬN: B4]; giai đoạn đầu dùng `MockSttProvider` để kiểm thử luồng và hợp đồng.
- Quy tắc mock (an toàn, không giả thành công): chỉ khả dụng khi `STT_PROVIDER=mock` và `NODE_ENV` ≠ `production`; response luôn mang `stt.provider = "mock"` để UI hiện nhãn "chế độ thử nghiệm"; kết quả mock không được trộn với dữ liệu thật trong bản trình diễn cuối. Khi `STT_PROVIDER` chưa cấu hình ở môi trường thật → `503 SERVICE_UNAVAILABLE`.
- STT lỗi → `502`/`503`, không tạo transcript giả; client gửi lại cùng `submissionId` (không nhân đôi bản ghi).
- STT ok nhưng feedback lỗi → `status = partial`, transcript vẫn lưu.
- Audio không lưu sau xử lý [ĐÃ XÁC NHẬN: A10]; client giữ bản ghi để gửi lại.

### 5.3. `GET /progress/summary`

```json
{ "success": true, "data": {
  "totalCompleted": 12,
  "recent": [ { "attemptId": "…", "exerciseTitle": "…", "type": "listening_mcq", "percent": 75, "submittedAt": "…" } ],
  "byTopic": [ { "topicId": "…", "title": "…", "completedExercises": 2, "totalPublishedExercises": 3, "averagePercent": 70 } ] }}
```
Tính từ `attempts` của chính người dùng; `recent` tối đa 10. Không có streak, XP, huy hiệu [ĐÃ XÁC NHẬN: A14]. `averagePercent` tính trên các lần luyện hoàn thành; với bài nói là mức so khớp từ (UI nên tách hiển thị, không gộp thành điểm tổng trình độ). Khi dữ liệu ít, UI nói rõ thay vì vẽ biểu đồ.

### 5.4. Xóa lịch sử luyện tập (`DELETE /attempts/:id`, `DELETE /attempts`) [ĐÃ XÁC NHẬN]

- **Quyền:** Sinh viên chỉ được xóa `attempts` thuộc quyền của chính mình. Gọi ID của người khác hoặc không tồn tại trả về `404 NOT_FOUND`.
- `DELETE /attempts/:id`: Xóa một lần làm bài. Response `200 OK`: `{ "success": true, "data": { "deletedId": "…" } }`.
- `DELETE /attempts`: Xóa toàn bộ lịch sử luyện tập của sinh viên hiện tại. Body yêu cầu `{ "confirm": true }` để tránh vô tình kích hoạt. Response `200 OK`: `{ "success": true, "data": { "deletedCount": 15 } }`.
- **Cập nhật tiến độ:** Các chỉ số tại `GET /progress/summary` và bài gợi ý tại `GET /recommendations/next` được tính toán trực tiếp từ các bản ghi `attempts` còn lại trong database, do đó các chỉ số tiến độ sẽ tự động phản ánh trạng thái mới mà không cần thao tác đồng bộ riêng.
- **Nguyên tắc bảo vệ dữ liệu:** Transcript và feedback trong `attempts` tuyệt đối không được sử dụng để huấn luyện mô hình khi chưa được phép; khi sinh viên xóa, bản ghi văn bản tương ứng bị xóa khỏi database.


## 6. Quy tắc đề xuất bài tiếp theo

Ngưỡng **60% và 85%** [ĐÃ XÁC NHẬN: A13]. Thứ tự áp dụng và các chi tiết khác là **[ĐỀ XUẤT]**.

`GET /recommendations/next` → `{ exercise: { id, title, topicId, type, level } | null, reasonCode, reasonText }`.

Hằng số cấu hình (một file): `LOW_SCORE = 60`, `HIGH_SCORE = 85`, `WINDOW = 10`.

Định nghĩa: "attempt tính điểm" = attempt `completed` có `result.percent`. Điểm nghe và điểm so khớp nói **không trộn**; quy tắc 2 chỉ xét bài nghe.

Thứ tự (áp dụng quy tắc đầu tiên thỏa):
1. Chưa có attempt → bài `published` đầu tiên theo (`topic.order`, `exercise.level`, `exercise.order`): `START`.
2. Trong `WINDOW` attempt nghe gần nhất, chủ đề có điểm trung bình **< 60** (lấy chủ đề thấp nhất) → bài nghe chưa làm trong chủ đề đó với `level` ≤ level cao nhất đã làm ở chủ đề; nếu đã làm hết → bài nghe làm lâu nhất: `REVIEW_TOPIC`.
3. Attempt tính điểm gần nhất **≥ 85** → bài chưa làm cùng chủ đề có `level` cao hơn một bậc (thấp nhất trong nhóm đó); nếu không có → bài chưa làm kế tiếp theo thứ tự chung: `LEVEL_UP`.
4. Còn lại → bài chưa làm kế tiếp theo thứ tự chung: `CONTINUE`.
5. Đã làm hết mọi bài → bài có lần làm gần nhất xa nhất: `PRACTICE_AGAIN`.
6. Kho không có bài published → `exercise: null`, `NO_CONTENT`.

Chỉ trả bài có thật và `published`. `reasonText` chỉ nói điều dữ liệu hỗ trợ (ví dụ nêu điểm trung bình thực tế). Hoạt động khi AI/STT tắt. Có unit test cho từng nhánh và các ngưỡng biên (59/60, 84/85) trong `IMPLEMENTATION_PLAN.md` M7.

## 7. Giới hạn bảo vệ chung [ĐỀ XUẤT]

- JSON body ≤ 100 KB; rate limit chung 100 yêu cầu/phút/IP, riêng login và upload chặt hơn.
- CORS chỉ cho origin trong `CORS_ORIGINS` (có `credentials` cho admin web).
- Security headers qua `helmet`; không log token, mật khẩu, transcript.

## 8. Biến môi trường backend (tên, không có giá trị thật)

```text
NODE_ENV, PORT,
MONGODB_URI, MONGODB_DB_NAME, MONGODB_TEST_DB_NAME,
JWT_ACCESS_SECRET, JWT_ACCESS_TTL, REFRESH_TTL_DAYS,
CORS_ORIGINS, COOKIE_SECURE,
AUDIO_STORAGE_DIR, MAX_AUDIO_UPLOAD_MB,
STT_PROVIDER (mock|…), AI_PROVIDER (none|…), STT_API_KEY, AI_API_KEY
```
`STT_PROVIDER` mặc định `mock` (chỉ ngoài production), `AI_PROVIDER` mặc định `none`.

## 9. Câu hỏi còn mở

1. Duyệt phương án cookie `HttpOnly/Secure/SameSite=Strict` cho React admin và điều kiện cùng-site (§2.3).
2. Duyệt các thông số phiên: 15 phút / 14 ngày / không có thời gian ân hạn (§2.1–2.2).
3. Quy tắc độ mạnh mật khẩu (§2.4).
4. Duyệt định dạng/giới hạn audio nói (§5.2).
5. Duyệt chi tiết quy tắc đề xuất ngoài hai ngưỡng đã chốt (§6).
6. Nhà cung cấp STT/AI (chưa chọn, chưa tích hợp).
