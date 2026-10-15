# ARCHITECTURE.md — Kiến trúc hệ thống

> **Dự án:** Xây dựng hệ thống giao tiếp tiếng Anh cơ bản cho sinh viên Kiến trúc  
> **Mục đích:** Xác định ranh giới thành phần, luồng dữ liệu, nguyên tắc tích hợp và các quyết định kỹ thuật cần tuân thủ khi xây dựng MVP.  
> **Trạng thái:** Bản kiến trúc định hướng để triển khai MVP; các mục ghi **[CẦN XÁC NHẬN]** chưa được xem là quyết định cuối cùng.  
> **Nguồn yêu cầu sản phẩm:** `PRD_v1.2.md` (hiện vẫn là bản dự thảo, chưa được chủ dự án chuyển sang "Đã chốt"). Phạm vi MVP được áp dụng theo các quyết định chủ dự án ngày 2026-10-15 ghi trong `IMPLEMENTATION_PLAN.md` §1.1 và ghi chú ở PRD §5.1; các điểm khác chưa xác nhận không được coi là quyết định đã chốt.

---

## 1. Mục tiêu kiến trúc

Kiến trúc cần giúp dự án:

1. Hoàn thiện luồng học tập từ đầu đến cuối thay vì tạo nhiều màn hình chưa kết nối.
2. Tách riêng ứng dụng sinh viên, website quản trị, backend nghiệp vụ, cơ sở dữ liệu và dịch vụ AI/STT.
3. Bảo vệ xác thực, phân quyền và dữ liệu cá nhân ở backend.
4. Cho phép kiểm thử các quy tắc chấm điểm nghe và đề xuất bài tiếp theo mà không phụ thuộc AI.
5. Giữ chi phí phát triển thấp, triển khai theo từng milestone và tránh độ phức tạp không cần thiết.
6. Có thể thay nhà cung cấp AI/STT mà không phải viết lại toàn bộ nghiệp vụ.

### 1.1. Nguyên tắc thiết kế

- **Modular monolith cho backend:** một ứng dụng Node.js/Express, chia module theo nghiệp vụ; chưa tách microservices trong MVP.
- **API-first:** Flutter và React giao tiếp với backend qua hợp đồng API rõ ràng; không truy cập MongoDB trực tiếp từ client.
- **Server là nguồn quyết định:** xác thực, quyền, chấm điểm, trạng thái công bố, lưu lịch sử và đề xuất đều được kiểm tra/tính toán ở backend.
- **AI là dịch vụ hỗ trợ:** AI/STT không quyết định quyền truy cập, không thay thế chấm đáp án nghe xác định và không tự ghi dữ liệu ngoài nghiệp vụ được phép.
- **Không phụ thuộc nhà cung cấp:** tích hợp AI/STT qua lớp adapter ở backend.
- **Từng bước có thể kiểm chứng:** mỗi milestone phải chạy và kiểm tra được trước khi mở rộng.
- **Không tạo hạ tầng thừa:** chưa cần microservices, message broker, Kubernetes, event sourcing hoặc hệ thống phân tán cho phạm vi MVP.
- **Thứ tự ưu tiên tài liệu:** `AGENTS.md` quy định nguyên tắc làm việc và an toàn; PRD mới nhất được chủ dự án phê duyệt (hiện là `PRD_v1.2.md`, đang dự thảo) quyết định phạm vi sản phẩm; `ARCHITECTURE.md` quyết định cách tổ chức kỹ thuật trong phạm vi đã duyệt. Các tài liệu `DATABASE.md`, `API.md`, `UI_UX.md`, `DESIGN_SYSTEM.md` và `IMPLEMENTATION_PLAN.md` làm rõ quyết định thuộc từng lĩnh vực.

### 1.2. Xử lý mâu thuẫn giữa tài liệu

- Phải tuân thủ các quy tắc an toàn/bảo mật trong `AGENTS.md`.
- PRD mới nhất **đã được chủ dự án phê duyệt** (hiện `PRD_v1.2.md` chưa được chuyển "Đã chốt") là nguồn quyết định phạm vi sản phẩm. Khi PRD còn là dự thảo, không coi các quyết định chưa xác nhận là đã chốt.
- `ARCHITECTURE.md` quy định cách tổ chức kỹ thuật để đáp ứng phạm vi đã được duyệt; không được tự ý dùng tài liệu kiến trúc để thu hẹp hoặc mở rộng phạm vi sản phẩm.
- Nếu PRD và kiến trúc mâu thuẫn về tính năng/phạm vi, hoặc các tài liệu mâu thuẫn theo cách ảnh hưởng nghiệp vụ, bảo mật, dữ liệu, API hay quyết định thiết kế đã duyệt, agent phải nêu rõ mâu thuẫn, tác động và câu hỏi cần xác nhận; **không tự chọn một phương án**.
- Sau khi chủ dự án xác nhận, cập nhật các tài liệu liên quan trước hoặc cùng lúc với mã nguồn. Với khác biệt trình bày nhỏ không ảnh hưởng hành vi, giữ nguyên hành vi và kiến trúc hiện có.

---

## 2. Tổng quan hệ thống

```mermaid
flowchart TD
    Student[Ứng dụng sinh viên\nFlutter] -->|HTTPS / JSON API| API[Backend API\nNode.js + Express]
    Admin[Website quản trị\nReact + Vite] -->|HTTPS / JSON API| API
    API --> Auth[Xác thực & phân quyền]
    API --> Services[Module nghiệp vụ]
    Services --> DB[(MongoDB)]
    Services --> Content[Quản lý nội dung học]
    Services --> Practice[Chấm bài & lịch sử luyện tập]
    Services --> Recommendation[Đề xuất bài tiếp theo]
    Services --> AIAdapter[AI / STT Adapter]
    AIAdapter --> Provider[Dịch vụ STT / AI bên ngoài]
```

### 2.1. Thành phần và trách nhiệm

| Thành phần | Công nghệ định hướng | Trách nhiệm | Không chịu trách nhiệm |
|---|---|---|---|
| Ứng dụng sinh viên | Flutter | Đăng nhập, xem nội dung đã công bố, luyện nghe/nói, hiển thị kết quả, lịch sử và tiến độ | Không tự quyết định quyền, không chứa secret, không chấm điểm nghiệp vụ quan trọng thay backend |
| Website quản trị | React + Vite | Đăng nhập admin, quản lý tài khoản, chủ đề, bài học, bài tập, đáp án và trạng thái công bố | Không truy cập DB trực tiếp, không tự cấp quyền bằng dữ liệu client |
| Backend API | Node.js + Express | API, validation, xác thực, phân quyền, nghiệp vụ, lưu trữ, tích hợp dịch vụ ngoài | Không phụ thuộc vào logic chỉ có trong UI |
| Cơ sở dữ liệu | MongoDB | Lưu tài khoản, nội dung học, lần luyện tập, kết quả và dữ liệu tiến độ cần thiết | Không được truy cập trực tiếp từ app/web |
| AI/STT Adapter | Module bên trong backend | Chuẩn hóa lời gọi nhà cung cấp, timeout, lỗi, giới hạn và định dạng kết quả | Không quyết định quyền, không tạo bài học tự động để công bố, không thay thế chấm đáp án xác định |

### 2.2. Ranh giới MVP

Các luồng cốt lõi cần hỗ trợ:

1. Admin đăng nhập, tạo/cấp tài khoản và quản lý trạng thái/role.
2. Admin tạo hoặc chỉnh sửa chủ đề, bài học, bài tập; lưu nháp hoặc công bố nội dung hợp lệ.
3. Sinh viên đăng nhập bằng tài khoản đã được cấp; không có đăng ký công khai.
4. Sinh viên chỉ xem nội dung đã công bố và được phép truy cập.
5. Sinh viên thực hiện ít nhất một luồng luyện nghe có chấm điểm xác định.
6. Sinh viên thực hiện ít nhất một luồng luyện nói có xử lý micro, STT và phản hồi trong giới hạn dịch vụ đã tích hợp.
7. Lưu mỗi lần luyện tập thành bản ghi riêng; xem lịch sử/tiến độ cơ bản.
8. Đề xuất bài tiếp theo bằng quy tắc minh bạch dựa trên kết quả và nội dung đã được duyệt.

Danh sách phương pháp luyện tập trong PRD là định hướng, không có nghĩa tất cả phải triển khai cùng lúc. Milestone hiện tại và `IMPLEMENTATION_PLAN.md` quyết định loại bài cụ thể cần làm. Ưu tiên một luồng nghe và một luồng nói end-to-end trước khi mở rộng.

Các chức năng riêng cho giảng viên, cộng đồng, hands-free, mô phỏng bảo vệ đồ án và các tính năng mở rộng khác không được tự động đưa vào MVP. Nếu PRD mới nhất đã phê duyệt chúng vào phạm vi hiện tại, hãy nêu rõ khác biệt và xác nhận với chủ dự án trước khi thay đổi kiến trúc.

---

## 3. Giao tiếp giữa các thành phần

### 3.1. Giao thức

- Client gọi backend qua **HTTPS** ở môi trường triển khai.
- API dùng **REST/JSON** cho các nghiệp vụ thông thường.
- Dữ liệu âm thanh được gửi theo cơ chế upload phù hợp với giới hạn kích thước và định dạng được cấu hình; không nhúng âm thanh vào JSON dạng base64 nếu không có lý do được xác nhận.
- Cấu hình base URL của API phải theo môi trường, không viết cứng URL production trong mã nguồn.
- CORS chỉ cho phép các origin website được cấu hình ở backend; không dùng cấu hình mở rộng không cần thiết trong production.
- API phải có phiên bản hoặc quy tắc tương thích rõ ràng. Có thể dùng prefix `/api/v1` cho API mới nếu repository chưa có quy ước khác.

### 3.2. Quy tắc hợp đồng API

- `API.md` là nguồn chuẩn cho endpoint, request, response, mã lỗi, cơ chế xác thực và phân quyền.
- Trước khi triển khai endpoint, kiểm tra `API.md` và code hiện có. Không tự tạo endpoint trùng hoặc thay đổi response âm thầm.
- Response cần có cấu trúc nhất quán; không trả stack trace, thông tin secret hoặc chi tiết nội bộ cho client.
- Lỗi nghiệp vụ, validation, xác thực, phân quyền, tài nguyên không tồn tại, giới hạn request và lỗi dịch vụ ngoài cần được phân biệt theo hợp đồng API.
- Nếu API chưa được định nghĩa, đề xuất hợp đồng nhỏ nhất cần thiết và cập nhật `API.md` trước hoặc cùng lúc với code.

---

## 4. Kiến trúc backend

### 4.1. Mô hình module

Backend là một ứng dụng Express duy nhất, tổ chức theo module nghiệp vụ. Có thể dùng cấu trúc sau nếu repository chưa có cấu trúc phù hợp; đây là gợi ý, không phải yêu cầu đổi tên hoặc tái cấu trúc toàn bộ dự án hiện hữu.

```text
backend/
├── src/
│   ├── app.js                 # Khởi tạo Express, middleware và routes
│   ├── server.js              # Khởi động server và kết nối tài nguyên
│   ├── config/                # Đọc/kiểm tra biến môi trường
│   ├── middleware/            # Xác thực, phân quyền, lỗi, giới hạn request
│   ├── modules/
│   │   ├── auth/              # Đăng nhập, đăng xuất/phiên
│   │   ├── users/             # Tài khoản, role, trạng thái
│   │   ├── topics/             # Chủ đề học
│   │   ├── lessons/            # Bài học, bài tập và nội dung
│   │   ├── practice/           # Bắt đầu/nộp bài, chấm điểm, kết quả
│   │   ├── speech/             # Nhận âm thanh, điều phối STT/AI
│   │   ├── history/            # Lịch sử luyện tập
│   │   ├── progress/            # Tổng hợp tiến độ
│   │   └── recommendations/    # Quy tắc đề xuất bài tiếp theo
│   ├── integrations/
│   │   └── ai/                 # Adapter STT/AI theo nhà cung cấp
│   ├── shared/
│   │   ├── errors/             # Lỗi ứng dụng dùng chung
│   │   ├── validators/         # Validation dùng chung
│   │   └── utils/              # Tiện ích dùng chung thực sự cần thiết
│   └── routes/                 # Chỉ dùng nếu cấu trúc route chung phù hợp
├── tests/
├── .env.example
├── package.json
└── README.md
```

Không bắt buộc tạo toàn bộ thư mục ngay từ đầu. Chỉ tạo module khi milestone cần đến; ưu tiên cấu trúc đang có nếu repository đã khởi tạo.

### 4.2. Luồng xử lý request

```mermaid
flowchart LR
    Client[Flutter / React] --> Route[Route]
    Route --> Auth[Auth & role middleware]
    Auth --> Validate[Validate input]
    Validate --> Controller[Controller]
    Controller --> Service[Service nghiệp vụ]
    Service --> Repository[Repository / data access]
    Repository --> Mongo[(MongoDB)]
    Service --> External[Adapter dịch vụ ngoài nếu cần]
    Controller --> Response[Chuẩn hóa response]
```

Nguyên tắc:

- **Route:** khai báo đường dẫn và middleware; không chứa nghiệp vụ dài.
- **Middleware:** xác thực token/phiên, kiểm tra vai trò, giới hạn request và xử lý phần dùng chung.
- **Validation:** kiểm tra dữ liệu đầu vào trước khi chạy nghiệp vụ.
- **Controller:** chuyển đổi request thành lời gọi service và trả response.
- **Service:** chứa nghiệp vụ có thể kiểm thử độc lập như chấm điểm, công bố nội dung và đề xuất bài.
- **Repository/data access:** cô lập truy vấn MongoDB ở mức phù hợp; không để controller tự viết truy vấn lặp khắp nơi.
- **Integration adapter:** cô lập giao tiếp với dịch vụ AI/STT bên ngoài.

Không cần tạo abstraction quá mức cho mọi hàm. Tách lớp khi giúp kiểm thử, bảo mật, tái sử dụng hoặc thay thế tích hợp dễ hơn.

### 4.3. Xác thực và phân quyền

MVP chỉ có hai role: `student` và `admin` (quyết định chủ dự án 2026-10-15). Role `lecturer` hoãn, không có trong schema MVP.

- Backend xác thực thông tin đăng nhập và xác minh tài khoản còn hoạt động.
- Role phải được lấy từ tài khoản đã xác thực ở server; không tin role do client gửi.
- Route quản trị yêu cầu role `admin`.
- Route học tập yêu cầu role `student` trừ khi PRD/API đã phê duyệt quyền khác.
- Không có role `lecturer` trong MVP; khi bổ sung sau này phải cập nhật schema/API và chỉ cấp quyền đã được cho phép rõ ràng.
- Mọi thao tác đọc/sửa lịch sử và dữ liệu cá nhân phải kiểm tra chủ sở hữu ở backend.
- Vô hiệu hóa tài khoản phải chặn đăng nhập và API được bảo vệ theo cơ chế phiên đã chọn.
- Không có public signup; không có luồng tự nâng quyền.
- Không tạo tài khoản admin bằng mật khẩu mặc định dùng chung, không ghi thông tin đăng nhập admin vào mã nguồn hoặc repository.

**[ĐÃ QUYẾT ĐỊNH MỘT PHẦN, 2026-10-15; chi tiết chờ duyệt] Cơ chế phiên:** chủ dự án đã chọn JWT access token + refresh token xoay vòng có thu hồi phiên; Flutter dùng secure storage; React ưu tiên cookie `HttpOnly/Secure/SameSite` thay vì `sessionStorage`; admin đầu tiên tạo bằng script CLI, mật khẩu ngẫu nhiên hiện một lần và đổi ở lần đăng nhập đầu. Thông số cụ thể (thời hạn, reuse detection, logout, khóa tài khoản) là **đề xuất chờ duyệt** tại `API.md` §2. Các mục dưới đây là danh sách câu hỏi gốc, giữ lại để đối chiếu:

1. **Cơ chế phiên:** access token + refresh token hay session; định dạng/chiến lược token, thời hạn hết hạn và điều kiện cấp mới.
2. **Lưu phiên trên từng client:** chọn cách lưu phù hợp riêng cho Flutter và React; không lưu secret dài hạn trong nơi lưu trữ không an toàn. Với web, đánh giá rủi ro XSS/CSRF theo phương án được chọn; với Flutter, chọn kho lưu trữ bảo mật tương thích.
3. **Đăng xuất và hết hạn:** cách xóa phiên ở client, vô hiệu hóa refresh/session ở server nếu áp dụng, phản ứng khi API trả lỗi hết hạn và hành vi khi tài khoản bị vô hiệu hóa.
4. **Tạo admin đầu tiên:** chọn quy trình bootstrap có kiểm soát (ví dụ script/CLI chạy thủ công trong môi trường đã cấu hình, chỉ tạo khi chưa có admin và lấy thông tin bí mật từ biến môi trường hoặc prompt an toàn). Không public signup, không hard-code mật khẩu, không tự tạo admin trong mỗi lần server khởi động.
5. **Cấp/đổi mật khẩu:** xác định cách admin cấp tài khoản và xử lý quên/đổi mật khẩu phù hợp phạm vi MVP; không gửi mật khẩu mặc định chung.

Các mục trên chưa cần chốt cùng lúc với giai đoạn thiết kế tài liệu, nhưng **phải chốt trước khi giao agent triển khai Auth**. Agent được phép khảo sát repository và đề xuất phương án, không được tự chọn thay chủ dự án.

### 4.4. Validation, lỗi và quan sát hệ thống

- Kiểm tra kiểu, độ dài, trường bắt buộc, ID, kích thước file và giá trị enum ở backend.
- Dùng middleware xử lý lỗi tập trung để chuẩn hóa response.
- Ghi log phục vụ gỡ lỗi nhưng không log mật khẩu, token, secret, âm thanh hoặc dữ liệu cá nhân không cần thiết.
- Gắn mã lỗi có thể nhận diện cho các lỗi nghiệp vụ quan trọng; không để client phụ thuộc vào câu chữ stack trace.
- Giới hạn kích thước upload và tần suất gọi các endpoint tốn tài nguyên, đặc biệt là STT/AI.
- Không thêm hệ thống giám sát trả phí nếu chưa được duyệt; ở MVP có thể dùng log máy chủ và kiểm thử có kiểm soát.

---

## 5. Kiến trúc ứng dụng Flutter

### 5.1. Trách nhiệm

- Hiển thị giao diện và điều hướng theo vai trò/phiên đã được backend xác thực.
- Gọi API, hiển thị trạng thái loading/empty/error/success và cho phép thử lại khi phù hợp.
- Phát audio, nhận quyền microphone, ghi âm và gửi bài nói qua API.
- Hiển thị transcript và phản hồi AI như gợi ý học tập, không trình bày như kết luận tuyệt đối.
- Hiển thị lịch sử, tiến độ và đề xuất được backend trả về.

### 5.2. Tổ chức code gợi ý

Giữ cấu trúc hiện có nếu đã phù hợp. Với dự án mới, có thể chia theo feature để hạn chế phụ thuộc chéo:

```text
student_app/
└── lib/
    ├── app/                    # App root, router, cấu hình ứng dụng
    ├── core/
    │   ├── config/             # Base URL và cấu hình môi trường
    │   ├── network/            # API client, auth interceptor, xử lý lỗi
    │   ├── theme/              # Theme và token thiết kế đã được duyệt
    │   └── shared/             # Widget/helper dùng chung
    └── features/
        ├── auth/
        ├── home/
        ├── topics/
        ├── lessons/
        ├── listening_practice/
        ├── speaking_practice/
        ├── practice_history/
        ├── progress/
        └── profile/
```

Đây là cấu trúc tham khảo, không phải yêu cầu tạo sẵn mọi feature. Chỉ tạo feature trong milestone hiện tại. Lựa chọn router, state management và thư viện audio/recording phải dựa trên repository, khả năng tương thích và chi phí; không thêm thư viện lớn nếu chưa có lý do.

### 5.3. Nguyên tắc client

- Không chứa API key hoặc secret của nhà cung cấp AI/STT.
- Không coi dữ liệu local hoặc role trong client là nguồn quyền chính thức.
- Không hard-code tiến độ, điểm, streak, kết quả AI hoặc nội dung học như dữ liệu thật.
- Tránh mất dữ liệu người dùng đã nhập khi gặp lỗi có thể phục hồi.
- Yêu cầu quyền microphone đúng thời điểm, giải thích mục đích và xử lý trường hợp bị từ chối.
- Phân biệt lỗi mạng, lỗi quyền microphone, lỗi audio, lỗi STT/AI và lỗi phiên đăng nhập khi có đủ thông tin.
- Cần kiểm thử trên thiết bị mục tiêu. Windows không thể thay thế macOS/Xcode cho build native iOS; có thể phát triển và kiểm tra một phần logic/UI trên môi trường hiện có.

---

## 6. Kiến trúc website quản trị React

### 6.1. Trách nhiệm

- Đăng nhập admin bằng tài khoản được cấp/cấu hình có kiểm soát.
- Quản lý tài khoản và role được phép; kích hoạt/vô hiệu hóa tài khoản.
- Tạo/chỉnh sửa chủ đề, bài học, bài tập và đáp án; lưu nháp hoặc công bố sau khi validation thành công.
- Hiển thị số liệu tổng quan chỉ khi có API/dữ liệu thật.
- Chỉ hiển thị trạng thái thành công sau khi backend xác nhận thành công.

### 6.2. Tổ chức code gợi ý

```text
admin_web/
└── src/
    ├── app/                    # Khởi tạo app, route và layout
    ├── core/
    │   ├── api/                # API client và xử lý lỗi
    │   ├── auth/               # Phiên đăng nhập và route guard UX
    │   └── styles/             # CSS variables/theme theo design tokens
    ├── components/             # Component dùng chung
    └── features/
        ├── auth/
        ├── dashboard/
        ├── users/
        ├── topics/
        ├── lessons/
        └── settings/
```

Đây là cấu trúc tham khảo. Không thay router hoặc thư viện quản lý trạng thái hiện có chỉ để khớp ví dụ. Route guard phía React chỉ phục vụ trải nghiệm; backend vẫn phải xác minh role trên mỗi API quản trị.

---

## 7. Kiến trúc dữ liệu và truy cập MongoDB

`DATABASE.md` là nguồn chuẩn cho collection, field, kiểu dữ liệu, chỉ mục và quy tắc lưu trữ. Tài liệu này chỉ quy định nguyên tắc kiến trúc; không thay thế thiết kế schema chi tiết.

Các nhóm dữ liệu dự kiến theo nghiệp vụ:

- Tài khoản và role.
- Chủ đề học.
- Bài học và bài tập.
- Đáp án/tiêu chí chấm xác định cho bài nghe.
- Lần luyện tập và kết quả.
- Transcript/phản hồi nói khi được xác định là cần lưu.
- Metadata/tài liệu tham chiếu đến audio bài học (không mặc định lưu file audio lớn trực tiếp trong MongoDB).
- Dữ liệu tổng hợp tiến độ hoặc đề xuất nếu cần thiết.

Nguyên tắc:

1. Mỗi lần luyện tập là một bản ghi riêng; không ghi đè lịch sử cũ.
2. Nội dung có trạng thái nháp/công bố; sinh viên chỉ truy cập nội dung đã công bố.
3. Các truy vấn lịch sử phải giới hạn theo người dùng đã xác thực và hỗ trợ lọc theo thời gian khi cần.
4. Đáp án chuẩn và quy tắc chấm phải được quản trị nội dung kiểm tra trước khi công bố.
5. Chỉ lưu dữ liệu cần thiết cho chức năng; tránh lưu audio người học lâu dài nếu không cần.
6. Backend phải xử lý việc client gửi lại cùng request nộp bài (do bấm nhiều lần, timeout hoặc mạng gián đoạn) theo cơ chế idempotency phù hợp. Có thể dùng `Idempotency-Key` hoặc định danh submission do client tạo, kết hợp kiểm tra ở backend/database; cùng một lần nộp được gửi lại không tạo thêm bản ghi kết quả. Mỗi lần luyện tập thực sự mới phải có định danh mới và được lưu thành bản ghi riêng. Chi tiết hợp đồng đặt trong `API.md`, schema/index trong `DATABASE.md`.
7. Xác định chỉ mục dựa trên truy vấn thực tế và schema trong `DATABASE.md`; không thêm index tràn lan.
8. Thay đổi schema phải cập nhật `DATABASE.md`, code và kế hoạch chuyển đổi dữ liệu nếu có.

**[ĐÃ XÁC NHẬN] ODM/driver:** Mongoose (quyết định chủ dự án 2026-10-15). Không tự thay ODM sau khi dự án đã bắt đầu dùng ổn định.

**[ĐÃ XÁC NHẬN] Chính sách dữ liệu học tập:** Audio người học không lưu lâu dài trên server sau khi xử lý (client giữ bản ghi). Transcript và feedback lưu văn bản trong `attempts` để sinh viên xem lại; tuyệt đối không dùng để huấn luyện mô hình khi chưa được phép. Không tự động xóa lịch sử theo thời hạn trong MVP; sinh viên có quyền tự xóa lịch sử của mình sau khi xác nhận (tiến độ được tính lại tự động). Khi xóa tài khoản, phải dọn dẹp triệt để dữ liệu học tập gắn liền.

### 7.1. Vị trí lưu audio bài học

Audio bài nghe là **tài nguyên nội dung**, khác với audio do sinh viên ghi âm khi luyện nói. Không mặc định lưu file audio lớn trực tiếp trong MongoDB. Trước khi triển khai cần chọn một phương án được chủ dự án duyệt, dựa trên giới hạn miễn phí hiện hành, dung lượng, băng thông, độ ổn định và khả năng bảo vệ tài nguyên. Các lựa chọn cần cân nhắc gồm:

- **Lưu trữ file/object storage** có giới hạn miễn phí phù hợp, nếu điều khoản và hạn mức hiện tại đáp ứng nhu cầu demo.
- **Lưu trữ tĩnh cùng nơi triển khai web/backend** chỉ khi phù hợp với cách deploy, không làm file nội dung bị mất khi build/redeploy và không gây tăng kích thước repository không hợp lý.
- **Một phương án khác** chỉ khi được chủ dự án duyệt và ghi rõ chi phí/giới hạn.

MongoDB nên lưu metadata như mã tài nguyên, URL hoặc storage key, loại MIME, dung lượng, thời lượng, trạng thái và quyền truy cập cần thiết; schema chính xác được quy định trong `DATABASE.md`. Nếu audio công khai và không nhạy cảm, client có thể phát bằng URL được phép truy cập. Nếu cần bảo vệ, backend phải xác thực quyền và cung cấp stream/proxy hoặc URL có thời hạn theo phương án đã chọn. Không công khai URL bí mật lâu dài hoặc thông tin xác thực storage trong app.

**[ĐÃ XÁC NHẬN cho demo local] Audio bài học:** lưu file trên đĩa backend, metadata trong MongoDB (quyết định 2026-10-15). Hạn chế khi lên hosting có ổ đĩa tạm thời được ghi tại `DATABASE.md` §5.5. Phương án khác khi triển khai phải được duyệt riêng; không khẳng định phương án miễn phí cho đến khi kiểm tra điều khoản và quota hiện tại.

---

## 8. Luồng nghiệp vụ chính

### 8.1. Đăng nhập

```mermaid
sequenceDiagram
    actor U as Người dùng
    participant C as Flutter / React
    participant API as Express API
    participant DB as MongoDB
    U->>C: Nhập thông tin đăng nhập
    C->>API: Gửi thông tin xác thực qua HTTPS
    API->>DB: Tìm tài khoản và kiểm tra trạng thái
    DB-->>API: Tài khoản / thông tin xác thực
    API->>API: Kiểm tra thông tin và quyền
    alt Hợp lệ và đang hoạt động
        API-->>C: Trả phiên/token theo cơ chế đã chốt
        C-->>U: Điều hướng theo vai trò
    else Không hợp lệ / bị vô hiệu hóa
        API-->>C: Trả lỗi xác thực chung
        C-->>U: Hiển thị thông báo an toàn
    end
```

Không tiết lộ trong thông báo đăng nhập rằng email có tồn tại hay tài khoản đang ở trạng thái nào nếu điều đó làm tăng rủi ro dò tài khoản.

### 8.2. Luyện nghe

```mermaid
sequenceDiagram
    actor S as Sinh viên
    participant App as Flutter
    participant API as Express API
    participant DB as MongoDB
    S->>App: Chọn bài nghe và trả lời
    App->>API: Gửi câu trả lời
    API->>DB: Đọc bài đã công bố và đáp án chuẩn
    DB-->>API: Nội dung / đáp án
    API->>API: Chấm theo quy tắc xác định
    API->>DB: Lưu lần luyện và kết quả
    DB-->>API: Xác nhận lưu
    API-->>App: Kết quả và giải thích
    App-->>S: Hiển thị kết quả
```

Chấm điểm và lưu kết quả phải thực hiện ở backend. Không nhận điểm tổng do client tự tính làm kết quả chính thức.

**Chống ghi nhận trùng:** Nếu client gửi lại cùng lần nộp bài vì bấm nhiều lần, timeout hoặc mất phản hồi mạng, backend phải nhận diện đây là cùng một submission và trả lại kết quả đã ghi nhận/thông tin trạng thái phù hợp, không tạo bản ghi kết quả thứ hai. Một lần luyện tập mới phải có định danh submission mới. Quy tắc này phải được kiểm thử ở cấp API/database; không chỉ vô hiệu hóa nút gửi ở UI.

### 8.3. Luyện nói

```mermaid
sequenceDiagram
    actor S as Sinh viên
    participant App as Flutter
    participant API as Express API
    participant STT as STT Adapter
    participant AI as AI Adapter
    participant DB as MongoDB
    S->>App: Ghi âm và gửi bài
    App->>API: Upload audio / thông tin bài tập
    API->>API: Xác thực, phân quyền, kiểm tra file
    API->>STT: Yêu cầu nhận dạng lời nói
    STT-->>API: Transcript hoặc lỗi
    opt Có transcript hợp lệ và AI khả dụng
        API->>AI: Yêu cầu phản hồi học tập có cấu trúc
        AI-->>API: Gợi ý/feedback hoặc lỗi
    end
    API->>DB: Lưu trạng thái và dữ liệu kết quả theo chính sách
    DB-->>API: Xác nhận lưu
    API-->>App: Transcript, feedback và trạng thái thực tế
    App-->>S: Hiển thị kết quả hoặc hướng dẫn thử lại
```

Quy tắc bắt buộc:

- STT và AI là hai bước riêng; transcript không đồng nghĩa với đánh giá chất lượng.
- Trước khi triển khai upload audio, phải chốt và ghi trong `API.md`/`ARCHITECTURE.md`: định dạng MIME/container/codec được chấp nhận; thời lượng tối đa; dung lượng tối đa; cách kiểm tra loại file thực tế (không chỉ tin phần mở rộng); giới hạn tần suất và timeout.
- Quyết định rõ audio được xử lý trực tiếp trong request, lưu tạm trong thư mục tạm/object storage hay lưu lâu dài. Ưu tiên xử lý trực tiếp hoặc lưu tạm có thời hạn nếu khả thi; không lưu lâu dài theo mặc định.
- Nếu lưu tạm, dùng tên file/định danh an toàn, tránh path do người dùng kiểm soát; xác định cơ chế xóa sau khi xử lý, khi lỗi, khi hết hạn và cách dọn file mồ côi sau sự cố. Không để file tạm bị phục vụ công khai.
- Nếu STT thất bại, không tạo transcript/feedback giả; trả trạng thái và mã lỗi có thể thử lại. Nếu client gửi lại cùng submission, không vô tình gọi STT/AI và ghi kết quả nhiều lần nếu lần xử lý trước đã được ghi nhận; dùng trạng thái submission và cơ chế idempotency đã định nghĩa trong `API.md`.
- Việc gửi audio đến nhà cung cấp bên ngoài có thể phát sinh giới hạn hoặc chi phí; phải kiểm tra quota/điều khoản và được chủ dự án duyệt trước khi bật tích hợp thật.
- Nếu STT thành công nhưng AI thất bại, giữ lại trạng thái/transcript đã có nếu chính sách lưu trữ cho phép; báo rõ feedback chưa tạo được và cho phép thử lại khi khả thi.
- Có timeout, giới hạn kích thước/tần suất và xử lý lỗi nhà cung cấp.
- Không tuyên bố chấm phát âm cấp âm vị hoặc đánh giá trình độ chuẩn hóa nếu chưa có năng lực đã tích hợp và kiểm chứng.
- Không gửi thông tin cá nhân không cần thiết đến dịch vụ ngoài.

**[CẦN XÁC NHẬN] Xử lý audio người học:** Trước milestone luyện nói, ghi rõ định dạng và thời lượng/dung lượng tối đa, cách xác minh file, chế độ xử lý/lưu tạm, thời hạn và cơ chế xóa, hành vi thử lại khi STT thất bại, cũng như chính sách tránh xử lý trùng khi gửi lại cùng submission. Không bật dịch vụ STT/AI có thể tính phí nếu chưa được chủ dự án duyệt.

### 8.4. Đề xuất bài luyện tiếp theo

1. Backend lưu kết quả luyện tập.
2. Module recommendation đọc dữ liệu kết quả cần thiết và kho nội dung đã công bố.
3. Áp dụng quy tắc rõ ràng, có thể kiểm thử: ưu tiên kỹ năng/chủ đề cần luyện thêm; nếu dữ liệu chưa đủ, đề xuất bài cơ bản.
4. Trả về bài có thật trong kho nội dung, không tự sinh một bài mới để đưa thẳng cho sinh viên.
5. Nếu dịch vụ AI không khả dụng, đề xuất dựa trên quy tắc vẫn phải hoạt động.

Ngưỡng điểm và thuật toán cụ thể phải được xác định ở `IMPLEMENTATION_PLAN.md` hoặc tài liệu nghiệp vụ liên quan và có kiểm thử; không coi ví dụ trong PRD là giá trị đã chốt.

### 8.5. Quản trị nội dung

1. Admin đăng nhập.
2. Backend xác minh role `admin`.
3. Admin tạo hoặc sửa chủ đề/bài học/bài tập.
4. Backend kiểm tra dữ liệu bắt buộc, audio/tài nguyên, đáp án và tính hợp lệ.
5. Nội dung được lưu nháp hoặc công bố.
6. Chỉ nội dung đã công bố mới xuất hiện qua API dành cho sinh viên.

Không cho phép client công bố nội dung bằng cách tự gửi một trạng thái không hợp lệ; backend kiểm tra quyền và điều kiện công bố.

---

## 9. Tích hợp AI/STT

### 9.1. Adapter pattern

Đặt tích hợp trong backend, tách khỏi nghiệp vụ luyện nói:

```text
practice/speech service
        |
        v
STT interface / adapter ------> Nhà cung cấp STT
        |
        v
AI feedback interface / adapter -> Nhà cung cấp AI
```

Tên interface và cấu trúc code thực tế tùy ngôn ngữ/module hiện có; mục tiêu là để service nghiệp vụ không phụ thuộc trực tiếp vào SDK của một nhà cung cấp.

### 9.2. Quy tắc tích hợp

- Chọn nhà cung cấp sau khi kiểm tra chất lượng, điều khoản, dữ liệu được gửi đi, giới hạn miễn phí và nguy cơ phát sinh phí.
- Không đăng ký, bật hoặc dùng API có thể phát sinh phí nếu chưa được chủ dự án duyệt.
- API key chỉ tồn tại trong biến môi trường backend.
- Đặt timeout, xử lý rate limit, lỗi mạng, phản hồi sai cấu trúc và lỗi xác thực nhà cung cấp.
- Chuẩn hóa kết quả nội bộ để giảm phụ thuộc định dạng response của nhà cung cấp.
- Kiểm tra output AI trước khi lưu/hiển thị: cấu trúc, kiểu dữ liệu, độ dài, trường bắt buộc và nội dung không phù hợp.
- Chỉ yêu cầu feedback trong phạm vi PRD: gợi ý về nội dung, từ vựng, cách diễn đạt và một số lỗi ngữ pháp từ transcript. Không khẳng định đánh giá phát âm chính xác nếu công nghệ không hỗ trợ.
- Không để AI tự gọi endpoint, thay đổi role, sửa dữ liệu người dùng tùy ý hoặc tạo bài học được công bố mà không qua nghiệp vụ kiểm soát.

### 9.3. Hợp đồng kết quả nội bộ

Trước khi tích hợp nhà cung cấp, xác định schema nội bộ tối thiểu cho:

- Kết quả STT: trạng thái, transcript nếu có, mã lỗi nội bộ nếu thất bại.
- Phản hồi học tập: trạng thái, nội dung phản hồi đã được kiểm tra, mã lỗi nội bộ nếu thất bại.
- Trạng thái xử lý: đang xử lý, thành công một phần, thành công hoặc thất bại theo hợp đồng API.

Chi tiết field và JSON response phải nằm trong `API.md` và các kiểu dữ liệu liên quan. Không tạo một response schema khác nhau tùy nhà cung cấp ở client.

---

## 10. Cấu hình, môi trường và triển khai

### 10.1. Cấu hình

- Tách cấu hình theo môi trường phát triển/kiểm thử/triển khai.
- Backend đọc và kiểm tra biến môi trường lúc khởi động; báo lỗi cấu hình thiếu mà không in giá trị secret.
- Cung cấp `.env.example` với tên biến và giá trị mẫu không nhạy cảm.
- Đảm bảo `.env` thật, file khóa và thông tin xác thực không được commit.
- Flutter và React chỉ nhận các cấu hình client cần thiết như API base URL; không nhận secret dịch vụ AI/DB.
- Không hard-code URL, secret, ngưỡng đề xuất hoặc giới hạn upload trong nhiều nơi; dùng cấu hình có kiểm soát.

Các tên biến chính xác sẽ được ghi trong `README.md` và `API.md`/tài liệu môi trường khi triển khai, sau khi xác định cấu trúc repository.

### 10.2. Môi trường dự kiến

- Local development cho Flutter, React, Express và MongoDB/DB service.
- Môi trường triển khai cho website, backend và MongoDB có cấu hình bảo mật phù hợp.
- Dịch vụ AI/STT bên ngoài chỉ được kết nối sau khi lựa chọn và phê duyệt nhà cung cấp.

**[CẦN XÁC NHẬN] Hosting/deployment:** Chưa chốt nhà cung cấp hosting, MongoDB deployment, domain, CI/CD hoặc quy trình phát hành. Không tự tạo tài khoản hoặc bật dịch vụ trả phí. Khi cần triển khai demo, so sánh lựa chọn miễn phí theo giới hạn hiện tại và trình chủ dự án duyệt trước.

### 10.3. Ràng buộc iOS

Phát triển Flutter có thể thực hiện trên Windows, nhưng build native iOS và kiểm thử đầy đủ trên iPhone cần môi trường macOS/Xcode. Kiến trúc không được giả định rằng Windows có thể thay thế bước build native iOS. Có thể kiểm thử phần backend/admin và một phần logic/UI Flutter trên môi trường sẵn có trong khi chờ phương án build iOS.

---

## 11. Bảo mật và quyền riêng tư

- HTTPS ở môi trường triển khai.
- Băm mật khẩu bằng cơ chế phù hợp; không lưu mật khẩu rõ.
- Xác thực và phân quyền ở backend cho mọi API riêng tư.
- Kiểm tra chủ sở hữu dữ liệu khi đọc/sửa lịch sử, tiến độ và hồ sơ.
- Giới hạn kích thước upload, thời lượng audio và tần suất gọi STT/AI.
- Cấu hình CORS, security headers và giới hạn request phù hợp với cấu trúc Express hiện có; chỉ thêm dependency khi có lý do rõ ràng.
- Không log token, mật khẩu, secret, audio hoặc transcript nhạy cảm không cần thiết.
- Không trả lỗi nội bộ cho client.
- Không lưu audio lâu dài nếu không cần; xác định chính sách lưu/xóa transcript và feedback trước khi hoàn tất tính năng.
- Thông báo rõ nếu âm thanh được gửi đến dịch vụ xử lý bên ngoài, theo yêu cầu PRD.
- Chỉ thu thập dữ liệu cần thiết và không công khai dữ liệu luyện tập của sinh viên.

---

## 12. Kiểm thử kiến trúc

### 12.1. Backend

- Unit test cho quy tắc chấm bài nghe và đề xuất bài tiếp theo.
- Test API cho đăng nhập hợp lệ/không hợp lệ, tài khoản vô hiệu hóa, thiếu token và role không đúng.
- Test quyền truy cập: sinh viên không xem dữ liệu người khác; sinh viên không gọi API admin.
- Test validation và nội dung chưa công bố.
- Test STT/AI thành công, timeout, rate limit, phản hồi sai định dạng và dịch vụ không khả dụng bằng mock khi phù hợp.
- Test kết quả không bị giả thành công nếu database hoặc dịch vụ ngoài thất bại.

### 12.2. React admin

- Kiểm tra build và các test/lint đã được cấu hình.
- Kiểm tra các luồng tạo tài khoản, quản lý chủ đề, bài học/bài tập và công bố nội dung.
- Kiểm tra trạng thái loading, empty, error và thao tác nguy hiểm.
- Xác nhận số liệu dashboard lấy từ API thật hoặc không hiển thị.

### 12.3. Flutter

- Chạy `flutter analyze` và test liên quan.
- Kiểm tra đăng nhập, xem nội dung đã công bố, luyện nghe, kết quả, lịch sử và đề xuất.
- Kiểm tra quyền microphone, ghi âm, gửi bài, thử lại và lỗi dịch vụ nếu môi trường cho phép.
- Kiểm tra kích thước màn hình, nội dung dài và mất mạng.

### 12.4. End-to-end

Luồng trình diễn tối thiểu:

**Admin tạo/công bố nội dung → sinh viên đăng nhập → chọn bài đã công bố → luyện nghe → xem kết quả → lưu lịch sử → xem tiến độ/đề xuất → luyện nói → xem transcript/phản hồi hoặc trạng thái lỗi trung thực.**

Luồng nói chỉ được xem là hoàn chỉnh khi đã tích hợp và kiểm thử dịch vụ STT/AI được phê duyệt. Nếu nhà cung cấp chưa được chọn, có thể phát triển hợp đồng và xử lý lỗi bằng mock trong kiểm thử nhưng phải ghi rõ chưa phải tích hợp thật.

Không tuyên bố đã chạy test hoặc build nếu chưa thực hiện. Ghi rõ giới hạn thiết bị/môi trường.

---

## 13. Thứ tự triển khai đề xuất

Thứ tự này phù hợp định hướng PRD; `IMPLEMENTATION_PLAN.md` mới là nguồn chuẩn cho milestone cụ thể.

1. **Khảo sát repository và khởi tạo:** xác minh thư mục app/backend, runtime, package scripts, Git và các tài liệu hiện có.
2. **Backend nền tảng:** cấu hình môi trường, khởi tạo Express, kết nối MongoDB và xử lý lỗi tập trung.
3. **Tài khoản/auth:** schema theo `DATABASE.md`, cấp tài khoản admin có kiểm soát, đăng nhập và middleware phân quyền.
4. **Quản trị nội dung:** API và website admin cho tài khoản, chủ đề, bài học/bài tập và trạng thái công bố.
5. **Ứng dụng sinh viên cơ bản:** đăng nhập, lấy chủ đề/bài đã công bố và chi tiết bài.
6. **Một luồng luyện nghe end-to-end:** phát audio, gửi câu trả lời, chấm xác định, lưu kết quả và hiển thị.
7. **Một luồng luyện nói end-to-end:** quyền micro, ghi âm, upload, STT, feedback, xử lý lỗi và lưu kết quả theo chính sách đã duyệt.
8. **Lịch sử, tiến độ và đề xuất:** dùng dữ liệu thực, quy tắc rõ ràng và có test.
9. **Tích hợp và hoàn thiện:** kiểm thử quyền, lỗi, giao diện, tài liệu, dữ liệu demo và chuẩn bị trình bày.

Không bắt đầu bằng yêu cầu một agent xây toàn bộ hệ thống trong một prompt. Hoàn thành và kiểm tra từng milestone trước khi mở rộng.

---

## 14. Quyết định còn cần xác nhận

Các điểm sau chưa được tài liệu sản phẩm chốt hoàn toàn. Trước khi triển khai phần liên quan, cần ghi quyết định vào tài liệu tương ứng thay vì để agent tự đoán.

| Quyết định | Tài liệu liên quan | Vì sao cần chốt |
|---|---|---|
| Cơ chế phiên: access/refresh token | `ARCHITECTURE.md`, `API.md` | **Đã quyết định** (JWT access token 15m + refresh token 7d có xoay vòng, `refreshTokenHash` lưu MongoDB, thu hồi khi logout/đổi pass; chi tiết ở `API.md` §2.1) |
| Quy trình tạo admin đầu tiên, cấp/đổi mật khẩu | `ARCHITECTURE.md`, `PRD_v1.2.md`, `API.md` | **Đã quyết định** (script CLI `backend/scripts/seed-admin.js`, mật khẩu ngẫu nhiên hiển thị một lần, đổi ở lần đăng nhập đầu); chi tiết ở `API.md` §2.4 |
| Driver/ODM MongoDB | `ARCHITECTURE.md`, `DATABASE.md` | **Đã quyết định: Mongoose** kết nối MongoDB Atlas database `architecture_english` |
| Nhà cung cấp STT và AI | `ARCHITECTURE.md`, `API.md` | Chưa chốt nhà cung cấp chính thức; MVP dùng STT Mock Adapter (`STT_PROVIDER=mock`) ở backend trước khi chọn nhà cung cấp miễn phí/chi phí 0 đồng được duyệt |
| Chính sách audio người học/transcript: lưu gì, lưu bao lâu, cách xóa và xử lý khi lỗi | `ARCHITECTURE.md`, `DATABASE.md`, `PRD_v1.2.md`, `API.md` | **Đã quyết định** (Không lưu audio người học lâu dài trên server; lưu transcript/feedback văn bản trong `attempts`; không tự động xóa theo thời hạn; sinh viên có quyền tự xóa lịch sử kèm xác nhận; cập nhật tiến độ tự động; dọn triệt để khi xóa tài khoản; cấm dùng train AI) |
| Định dạng/dung lượng/thời lượng tối đa của audio người học; kiểm tra file, retry và dọn file tạm | `API.md`, `ARCHITECTURE.md` | Cần cho upload, timeout, an toàn và kiểm soát tài nguyên (dự kiến max 30s, WAV/M4A/MP3, max 5MB) |
| Vị trí lưu audio bài học, quyền truy cập và cách cấp URL | `ARCHITECTURE.md`, `DATABASE.md`, `API.md` | **Đã quyết định cho demo:** lưu tĩnh cục bộ `backend/storage/audio/`, metadata lưu MongoDB; khi triển khai cloud sẽ rà soát object storage miễn phí |
| Cơ chế idempotency cho submission và chống ghi kết quả trùng | `API.md`, `DATABASE.md`, `ARCHITECTURE.md` | **Đã quyết định:** dùng `clientSubmissionId` do client sinh (UUID) và unique partial index trong MongoDB |
| Hosting, MongoDB deployment, domain và CI/CD | `ARCHITECTURE.md`, `IMPLEMENTATION_PLAN.md` | Database đã dùng MongoDB Atlas (`architecture_english`). Hosting backend/web và domain chưa chốt, giữ nguyên local development |
| Phạm vi bài đánh giá đầu vào trong milestone nào | `PRD_v1.2.md`, `IMPLEMENTATION_PLAN.md` | **Đã quyết định: hoãn** |
| Các loại bài nghe/nói triển khai trong milestone đầu | `PRD_v1.2.md`, `IMPLEMENTATION_PLAN.md` | **Đã quyết định:** `listening_mcq`, `listening_fill_blank`, `speaking_shadowing` (3 chủ đề, 9 bài tập demo B3) |
| Lựa chọn thiết kế/bảng màu cuối cùng | `DESIGN_SYSTEM.md` | Bảng màu hiện tại chưa được chủ dự án chốt; không tự ý đổi token |

Không cần dừng toàn bộ dự án để chốt mọi mục cùng lúc. Chỉ hỏi khi quyết định ảnh hưởng trực tiếp đến nhiệm vụ/milestone hiện tại; các phần độc lập có thể tiếp tục dựa trên quyết định đã có.

---

## 15. Quy tắc thay đổi kiến trúc

Trước khi thay đổi framework, giao thức API, cơ chế xác thực, schema dữ liệu, nhà cung cấp tích hợp, cách lưu audio hoặc cấu trúc thư mục lớn:

1. Nêu vấn đề thực tế và bằng chứng từ repository/log/test.
2. Đề xuất thay đổi nhỏ nhất có thể giải quyết vấn đề.
3. Nêu tác động tới Flutter, React, backend, database, chi phí, bảo mật và tài liệu.
4. Xác định test cần chạy và cách quay lui nếu có rủi ro.
5. Xin chủ dự án duyệt nếu thay đổi làm ảnh hưởng quyết định đã chốt hoặc có chi phí/rủi ro lớn.
6. Cập nhật `ARCHITECTURE.md`, `DATABASE.md`, `API.md` hoặc `IMPLEMENTATION_PLAN.md` tương ứng trước hoặc cùng lúc với code.

Không dùng tài liệu kiến trúc làm lý do để viết lại codebase đang hoạt động chỉ nhằm khớp ví dụ thư mục. **Repository thực tế + tài liệu đã được duyệt + thay đổi nhỏ có thể kiểm chứng** là cơ sở triển khai.
