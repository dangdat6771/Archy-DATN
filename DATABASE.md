# DATABASE.md — Thiết kế dữ liệu MongoDB

> **Trạng thái:** BẢN NHÁP v2, chờ chủ dự án duyệt. Chưa có code nào dựa vào tài liệu này.
> **Nguồn:** `PRD_v1.2.md` (dự thảo, chưa chuyển "Đã chốt"), `ARCHITECTURE.md`, `AGENTS.md`, `UI_UX.md`, các quyết định của chủ dự án ngày 2026-10-15.

## 0. Quy ước nhãn quyết định

| Nhãn | Ý nghĩa |
|---|---|
| **[ĐÃ XÁC NHẬN]** | Chủ dự án đã xác nhận bằng văn bản (chat/tài liệu). |
| **[ĐỀ XUẤT]** | AI đề xuất (ngân sách 0 đồng), **chờ chủ dự án duyệt**. |
| **[CẦN QUYẾT ĐỊNH]** | Chưa có phương án được chọn. |

## 1. Quyết định nền tảng

| Hạng mục | Nội dung | Nhãn |
|---|---|---|
| Hệ quản trị | MongoDB Atlas | [ĐÃ XÁC NHẬN] |
| Atlas project / cluster | Project `Architecture-English-App`, cluster `architecture-cluster` (thông tin ghi nhận, không dùng trong code) | [ĐÃ XÁC NHẬN] |
| Database | `architecture_english` (đã tạo sẵn; **tái sử dụng**, không tạo trùng, không xóa dữ liệu) | [ĐÃ XÁC NHẬN] |
| MongoDB local | Không cài, không tạo DB local | [ĐÃ XÁC NHẬN] |
| ODM | Mongoose | [ĐÃ XÁC NHẬN] |
| Kết nối | `MONGODB_URI` trong `backend/.env` do chủ dự án tự điền; không gửi qua chat, không commit, không đưa vào Flutter/React | [ĐÃ XÁC NHẬN] |
| Database kiểm thử | Tách hoàn toàn khỏi DB thật (xem §2) | [ĐÃ XÁC NHẬN] (nguyên tắc); tên cụ thể [ĐỀ XUẤT] |
| Không lưu audio lớn trong MongoDB | Theo `ARCHITECTURE.md` §7.1 | [ĐÃ XÁC NHẬN] |

**Chưa xác minh:** tên database `architecture_english` mới được ghi theo lời chủ dự án. Hiện chưa có `backend/.env` và chưa có code, nên chưa kết nối Atlas để kiểm tra. Việc kiểm tra thực tế thuộc milestone M1 (xem §2.2).

## 2. Cấu hình kết nối

### 2.1. Biến môi trường (`backend/.env.example`, không chứa giá trị thật)

```text
MONGODB_URI=<chu-du-an-tu-dien, khong-commit>
MONGODB_DB_NAME=architecture_english
MONGODB_TEST_DB_NAME=architecture_english_test
```

- Chủ dự án sao chép `.env.example` thành `.env` và tự điền `MONGODB_URI`.
- Trên Atlas: database user có quyền `readWrite` trên **cả hai** database (`architecture_english`, `architecture_english_test`); IP máy phát triển nằm trong Network Access.
- `.env` nằm trong `.gitignore`.

### 2.2. Kiểm tra kết nối và khởi tạo [ĐỀ XUẤT]

| Script | Hành vi |
|---|---|
| `npm run db:check` | **Chỉ đọc.** Kết nối, in tên DB đang dùng, liệt kê tên collection hiện có và số lượng. Không ghi, không in URI. Nếu DB trống, cảnh báo "có thể là DB mới hoặc sai tên" (MongoDB tạo DB lười nên không phân biệt được). |
| `npm run db:init` | Idempotent: tạo collection còn thiếu và `createIndexes`. Không `drop`, không xóa, không sửa document. Chạy lại nhiều lần cho kết quả giống nhau. Từ chối chạy nếu `NODE_ENV=test`. |

### 2.3. Database kiểm thử [ĐỀ XUẤT cách thực hiện]

- Test dùng `MONGODB_TEST_DB_NAME` (mặc định `architecture_english_test`), khác hoàn toàn `MONGODB_DB_NAME`.
- Hàng rào trong setup của Jest: test **từ chối chạy** nếu tên DB test trống, bằng tên DB thật, hoặc không kết thúc bằng `_test`.
- Chỉ test được phép xóa dữ liệu, và chỉ trong DB test (dọn collection trước/sau test).
- Không có script nào xóa dữ liệu trong DB thật.
- DB test được MongoDB tạo khi ghi lần đầu; đây là DB mới khác DB thật, không phải DB trùng lặp. Cần xác nhận chủ dự án đồng ý tạo.

## 3. Nguyên tắc chung

1. Mỗi lần luyện tập là một bản ghi `attempts` riêng; không ghi đè. (PRD FR-11)
2. `_id` là `ObjectId`; tham chiếu dùng `ObjectId`.
3. Mọi collection có `createdAt`, `updatedAt` (Mongoose `timestamps`).
4. Không lưu mật khẩu rõ; không lưu audio người học; không lưu file audio trong MongoDB. [ĐÃ XÁC NHẬN: quyết định A10, `ARCHITECTURE.md` §7]
5. Sinh viên chỉ đọc nội dung `status = published`.
6. Đáp án chuẩn không bao giờ trả cho client sinh viên trước khi nộp bài.
7. Thay đổi schema phải cập nhật tài liệu này trước hoặc cùng lúc với code.

## 4. Danh sách collection (MVP)

| Collection | Mục đích | Milestone |
|---|---|---|
| `users` | Tài khoản, vai trò, trạng thái | M2 |
| `sessions` | Refresh token đã băm, họ phiên, thu hồi | M2 |
| `topics` | Chủ đề học | M3 |
| `exercises` | Bài luyện, gồm câu hỏi nhúng | M3 |
| `audioAssets` | Metadata audio bài học | M3 |
| `attempts` | Lần luyện tập, kết quả, transcript, feedback | M6 |

Không tạo collection riêng cho tiến độ và đề xuất: tính từ `attempts` bằng aggregation. [ĐỀ XUẤT]

**Hoãn, chưa tạo:** `phrasebookItems`, `placementResults`, `feedbacks`, mọi collection cho giảng viên/cộng đồng.

**"Bài học" và "bài tập":** hợp nhất thành một collection `exercises` gắn với `topics`; menu admin "Bài học & bài tập" quản lý collection này. [ĐỀ XUẤT; ảnh hưởng schema, cần duyệt]

## 5. Chi tiết collection

### 5.1. `users`

| Trường | Kiểu | Ràng buộc |
|---|---|---|
| `email` | string | bắt buộc, lowercase, trim, **unique**, validate định dạng |
| `passwordHash` | string | bắt buộc, `select: false`; băm bcrypt [ĐỀ XUẤT] |
| `displayName` | string | bắt buộc, 1–80 ký tự |
| `role` | enum | `student` \| `admin` [ĐÃ XÁC NHẬN: MVP chỉ hai vai trò; `lecturer` hoãn, không có trong enum] |
| `status` | enum | `active` \| `disabled`, mặc định `active` |
| `mustChangePassword` | boolean | true khi mật khẩu do hệ thống sinh/reset |
| `tokenVersion` | number | mặc định 0; tăng khi khóa/đổi mật khẩu/reset |
| `lastLoginAt` | date | tùy chọn |
| `createdBy` | ObjectId | admin tạo; null với admin tạo bằng script |

Index: `{ email: 1 }` unique; `{ role: 1, status: 1 }`.
Thêm vai trò `lecturer` sau này là thay đổi schema có chủ đích, cần cập nhật tài liệu.

### 5.2. `sessions` (mỗi document là một refresh token)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| `userId` | ObjectId | ref `users` |
| `familyId` | string | UUID, chung cho mọi token xoay vòng từ một lần đăng nhập |
| `tokenHash` | string | SHA-256 của refresh token (token ngẫu nhiên ≥ 256 bit); không lưu token rõ |
| `clientType` | enum | `web` \| `mobile` |
| `issuedAt` | date | |
| `expiresAt` | date | hạn tuyệt đối của họ phiên, kế thừa qua các lần xoay vòng |
| `revokedAt` | date | null nếu chưa thu hồi/xoay |
| `revokedReason` | enum | `rotated` \| `logout` \| `reuse_detected` \| `account_disabled` \| `password_changed` \| `admin_reset` |
| `replacedByHash` | string | hash token thay thế khi xoay vòng |

Index: `{ tokenHash: 1 }` unique; `{ userId: 1, familyId: 1 }`; `{ expiresAt: 1 }` TTL (`expireAfterSeconds: 0`). Quy tắc chi tiết ở `API.md` §2.

### 5.3. `topics`

| Trường | Kiểu | Ghi chú |
|---|---|---|
| `title` | string | bắt buộc, ≤ 120 |
| `description` | string | bắt buộc, ≤ 500 |
| `level` | number | 1–3; không gắn nhãn CEFR |
| `order` | number | thứ tự hiển thị |
| `status` | enum | `draft` \| `published` \| `hidden` |
| `publishedAt` | date | |
| `isDemo` | boolean | mặc định false; true với nội dung seed demo |
| `createdBy`, `updatedBy` | ObjectId | admin |

Index: `{ status: 1, order: 1 }`; `{ status: 1, level: 1 }`.
Điều kiện công bố (backend kiểm tra): có `title`, `description`, `level` và ít nhất một exercise `published`.

### 5.4. `exercises`

| Trường | Kiểu | Ghi chú |
|---|---|---|
| `topicId` | ObjectId | bắt buộc |
| `title` | string | bắt buộc |
| `skill` | enum | `listening` \| `speaking` |
| `type` | enum | **Chỉ 3 giá trị MVP:** `listening_mcq`, `listening_fill_blank`, `speaking_shadowing` [ĐÃ XÁC NHẬN] |
| `level` | number | 1–3 |
| `instructions` | string | hướng dẫn |
| `transcript` | string | văn bản audio (bài nghe) |
| `audioAssetId` | ObjectId | bắt buộc với bài nghe |
| `questions` | array nhúng | bài nghe |
| `speaking` | object | bài `speaking_shadowing` |
| `order` | number | thứ tự trong chủ đề |
| `status` | enum | `draft` \| `published` \| `hidden` |
| `isDemo`, `publishedAt`, `createdBy`, `updatedBy` | | |

Quan hệ `type` → `skill`: `listening_*` → `listening`; `speaking_shadowing` → `speaking` (backend suy ra và kiểm tra nhất quán). Không có trường `group` riêng trong MVP: nhóm hiển thị trên UI suy ra từ `type` (Nghe / Nói theo mẫu), nên mâu thuẫn C6 về nhóm không còn ảnh hưởng schema. [ĐỀ XUẤT]

`questions[]`:

| Trường | Kiểu | Ghi chú |
|---|---|---|
| `qid` | string | ổn định, không đổi khi sửa nội dung |
| `prompt` | string | câu hỏi; điền từ dùng `___` |
| `options` | string[] | 2–6 lựa chọn (chỉ `listening_mcq`) |
| `correctAnswers` | string[] | MCQ: giá trị nằm trong `options`; điền từ: đáp án chuẩn |
| `acceptedVariants` | string[] | biến thể chấp nhận (điền từ) |
| `explanation` | string | hiển thị sau khi nộp |

`speaking` (chỉ `speaking_shadowing`): `{ targetText: string (bắt buộc), maxSeconds: number (mặc định 30, trần theo cấu hình hệ thống) }`.

Điều kiện công bố:
- Bài nghe: có `audioAssetId` hợp lệ (`status=active`), ≥ 1 câu, mỗi câu có `correctAnswers` không rỗng; MCQ có `options` chứa đáp án đúng; điền từ có `___` trong `prompt`.
- Bài nói: có `speaking.targetText` và `instructions`.
- `topicId` tồn tại.

Index: `{ topicId: 1, status: 1, order: 1 }`; `{ status: 1, skill: 1, level: 1 }`.

### 5.5. `audioAssets`

| Trường | Kiểu | Ghi chú |
|---|---|---|
| `storageType` | enum | `local` (MVP) |
| `storageKey` | string | tên file server sinh (UUID), không dùng tên người dùng đặt |
| `mimeType` | string | `audio/mpeg` (mp3), kiểm tra thực tế bằng magic bytes |
| `sizeBytes` | number | |
| `durationSec` | number | tùy chọn |
| `status` | enum | `active` \| `removed` |
| `uploadedBy` | ObjectId | admin |

Index: `{ storageKey: 1 }` unique.
**Hạn chế đã biết [ĐÃ XÁC NHẬN: quyết định A9]:** file nằm trên đĩa backend nên chỉ phù hợp demo local. Host có ổ đĩa tạm thời (một số gói miễn phí) sẽ mất file sau redeploy/khởi động lại, còn metadata trong MongoDB vẫn trỏ tới file không còn. Cần backup thủ công thư mục `AUDIO_STORAGE_DIR` (ngoài Git). Truy cập file qua lớp `audioStorage` để đổi phương án sau mà không đổi schema/API. Khi triển khai hosting phải được duyệt riêng.

### 5.6. `attempts`

| Trường | Kiểu | Ghi chú |
|---|---|---|
| `userId` | ObjectId | lấy từ token, không từ body |
| `exerciseId`, `topicId` | ObjectId | |
| `skill`, `type` | enum | sao chép tại thời điểm nộp |
| `submissionId` | string | UUID do client sinh mỗi lần nộp; dùng cho idempotency |
| `requestFingerprint` | string | băm nội dung đã chuẩn hóa của request, để phát hiện cùng `submissionId` nhưng nội dung khác |
| `status` | enum | `completed` \| `partial` \| `failed` |
| `answers` | array | nghe: `{ qid, value }` |
| `result` | object | nghe: `{ correct, total, percent }`; nói: `{ matchedWords, totalWords, percent }` (so khớp từ, không phải điểm phát âm) |
| `itemResults` | array | nghe: `{ qid, isCorrect }` |
| `speaking` | object | `{ sttProvider, sttStatus, transcript, similarity { matchedWords, totalWords, percent, missingWords[] }, feedbackStatus (skipped\|ok\|failed), feedbackText, durationSec }`; **không lưu audio** |
| `exerciseUpdatedAt` | date | `updatedAt` của exercise lúc chấm |
| `submittedAt` | date | |

Index:
- `{ userId: 1, submissionId: 1 }` **unique** (idempotency).
- `{ userId: 1, submittedAt: -1 }`.
- `{ userId: 1, topicId: 1, submittedAt: -1 }`.

Idempotency: ghi bằng unique index; nếu trùng khóa, đọc bản cũ rồi so `requestFingerprint`: giống → trả bản cũ; khác → `409 SUBMISSION_CONFLICT`. Không dựa vào việc khóa nút ở UI.

## 6. Chính sách dữ liệu học tập [ĐÃ XÁC NHẬN]

| Hạng mục | Quy định áp dụng cho MVP | Nhãn |
|---|---|---|
| Audio người học | Không lưu lâu dài trên server sau khi xử lý (xử lý trong bộ nhớ/file tạm xóa ngay). Client giữ bản ghi cục bộ để gửi lại khi cần. | [ĐÃ XÁC NHẬN] |
| Transcript và feedback | Lưu dạng văn bản trong `attempts.speaking` để sinh viên xem lại; **tuyệt đối không sử dụng transcript hoặc feedback cho mục đích huấn luyện mô hình** nếu chưa có căn cứ và sự cho phép phù hợp. | [ĐÃ XÁC NHẬN] |
| Thời hạn lưu trữ | **Không tự động xóa lịch sử theo thời hạn trong MVP.** Không tự đặt thời hạn lưu trữ pháp lý khi chưa được xác minh; cần rà soát pháp lý trước khi phát hành. | [ĐÃ XÁC NHẬN] |
| Quyền tự xóa lịch sử | **Sinh viên có thể chủ động xóa lịch sử luyện tập của mình** (từng bài hoặc toàn bộ) sau khi xác nhận. Khi xóa, các chỉ số tiến độ được tự động tính toán lại dựa trên các bản ghi `attempts` còn lại (vì tiến độ được tổng hợp động từ collection này). | [ĐÃ XÁC NHẬN] |
| Xử lý khi xóa tài khoản | Khi xóa tài khoản người dùng, phải thực hiện quy trình dọn dẹp triệt để dữ liệu học tập gắn với tài khoản (xóa các `attempts`, thu hồi và dọn `sessions`), không để dữ liệu cá nhân bị bỏ sót trong hệ thống. | [ĐÃ XÁC NHẬN] |
| Dữ liệu gửi dịch vụ ngoài | Tối thiểu; không kèm email/tên người dùng. Ứng dụng phải thông báo rõ khi âm thanh được gửi đến dịch vụ xử lý bên ngoài (NFR-02). | [ĐÃ XÁC NHẬN] |
| Quyền truy cập nội bộ | Dữ liệu luyện tập chỉ thuộc quyền xem của chính sinh viên đó. Admin không xem dữ liệu luyện tập/transcript của sinh viên trong MVP. | [ĐỀ XUẤT] |

## 7. Khởi tạo dữ liệu

- **Admin đầu tiên:** `npm run admin:create` chạy thủ công, [ĐÃ XÁC NHẬN: quyết định A8]. Email lấy từ tham số/biến môi trường; mật khẩu **sinh ngẫu nhiên**, in ra terminal **một lần duy nhất**, không ghi file/log; đặt `mustChangePassword = true`; chỉ tạo khi chưa có admin; không chạy khi server khởi động; không mật khẩu mặc định.
- **Dữ liệu demo:** `npm run seed:demo` chỉ khi chủ dự án chủ động gọi; gắn `isDemo: true`; từ chối chạy khi `NODE_ENV=production`; chỉ nạp nội dung đã được duyệt (xem `IMPLEMENTATION_PLAN.md` §6). **Không tự động seed hoặc nạp nội dung hàng loạt; ưu tiên thử nghiệm 1 bài nghe mẫu trước.**

## 8. Quan hệ

```mermaid
erDiagram
    users ||--o{ sessions : has
    users ||--o{ attempts : makes
    topics ||--o{ exercises : contains
    exercises }o--o| audioAssets : uses
    exercises ||--o{ attempts : "is attempted in"
```

## 9. Câu hỏi còn mở

1. Đồng ý hợp nhất "bài học/bài tập" thành `exercises` và bỏ trường `group` (§4, §5.4).
2. Đồng ý tạo DB kiểm thử `architecture_english_test` trên cùng cluster (§2.3).
3. Chọn bcrypt hay argon2 (§5.1, mặc định đề xuất bcrypt).

