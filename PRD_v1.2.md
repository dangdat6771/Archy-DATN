# PRD --- Hệ thống giao tiếp tiếng Anh cơ bản cho sinh viên Kiến trúc

-   **Tên dự án:** Xây dựng hệ thống giao tiếp tiếng Anh cơ bản cho sinh
    viên Kiến trúc
-   **Tên tiếng Anh tham khảo:** Building a Basic English Communication
    System for Architecture Students
-   **Loại tài liệu:** Product Requirements Document (PRD)
-   **Phiên bản:** 1.2 --- Bổ sung mô hình nhiều phương pháp luyện nghe--nói
-   **Trạng thái:** Bản dự thảo cần chủ dự án xác nhận trước khi triển
    khai
-   **Đối tượng đọc:** Chủ dự án, AI coding agents, người phát triển,
    người kiểm thử, giảng viên hướng dẫn

------------------------------------------------------------------------

## 1. Tổng quan sản phẩm

### 1.1. Tóm tắt

Sản phẩm là một hệ thống hỗ trợ sinh viên ngành Kiến trúc luyện giao
tiếp tiếng Anh cơ bản, tập trung vào **nghe và nói** trong các tình
huống gần với môi trường học tập Kiến trúc. Hệ thống gồm:

1.  **Ứng dụng di động cho sinh viên** để học, luyện nghe, luyện nói
    bằng micro, xem phản hồi và theo dõi tiến độ.
2.  **Website quản trị** để quản lý người dùng, chủ đề, bài học, bài tập
    và nội dung hệ thống.
3.  **Backend API** làm trung tâm xử lý nghiệp vụ, xác thực, phân quyền,
    lưu dữ liệu và kết nối các dịch vụ AI.
4.  **Cơ sở dữ liệu** lưu tài khoản, nội dung học, kết quả luyện tập và
    tiến độ.
5.  **Dịch vụ AI / nhận dạng giọng nói** hỗ trợ chuyển lời nói thành văn
    bản và tạo phản hồi học tập, trong giới hạn đã xác định.

Sản phẩm không hướng tới thay thế giảng viên hoặc xây dựng một nền tảng
học tiếng Anh toàn diện. Mục tiêu là cung cấp một công cụ luyện tập có
cấu trúc, nội dung phù hợp với sinh viên Kiến trúc và có khả năng đề
xuất bài luyện tiếp theo dựa trên kết quả thực hành.

### 1.2. Tuyên bố giá trị

Giúp sinh viên Kiến trúc có thể **luyện nghe--nói tiếng Anh cơ bản theo
tình huống quen thuộc**, nhận phản hồi dễ hiểu sau khi luyện tập và biết
nên luyện nội dung nào tiếp theo.

### 1.3.1. Chính sách tài khoản và đăng nhập

- MVP không cung cấp chức năng tự đăng ký công khai.
- Quản trị viên được ủy quyền tạo hoặc nhập tài khoản cho sinh viên và giảng viên, gán đúng vai trò và quản lý trạng thái hoạt động.
- Việc sử dụng email có tên miền của trường, nếu có, không tự động chứng minh người dùng là sinh viên/giảng viên hợp lệ; quyền truy cập dựa trên tài khoản được cấp và vai trò đã được xác nhận trong hệ thống.
- Tài khoản quản trị phải được tạo/cấu hình theo quy trình có kiểm soát; không cho phép tự đăng ký hoặc tự nâng quyền quản trị.
- Tích hợp đăng nhập một lần của trường (SSO/Google Workspace/Microsoft 365) chưa phải yêu cầu bắt buộc của MVP; chỉ bổ sung khi trường có hỗ trợ và có đủ thông tin kỹ thuật.

### 1.3. Nguyên tắc sản phẩm

-   Lấy nhu cầu luyện nghe--nói thực tế của sinh viên Kiến trúc làm
    trung tâm.
-   Ưu tiên trải nghiệm học đơn giản, dễ hiểu, ít thao tác.
-   Tập trung hoàn thành luồng học tập cốt lõi trước khi phát triển chức
    năng mở rộng.
-   Phản hồi của AI phải được trình bày như gợi ý hỗ trợ học tập, không
    được khẳng định là đánh giá học thuật tuyệt đối.
-   Điểm số có đáp án chuẩn phải được tính bằng quy tắc xác định; không
    giao việc chấm đáp án khách quan cho AI khi có thể chấm tự động.
-   Bảo vệ dữ liệu người dùng và thông tin xác thực.
-   Có thể kiểm thử, bảo trì và mở rộng theo từng giai đoạn.
-   Không đưa tính năng vào phạm vi chỉ vì có thể triển khai bằng AI;
    mỗi tính năng phải phục vụ mục tiêu học tập.

------------------------------------------------------------------------

## 2. Bối cảnh và vấn đề cần giải quyết

### 2.1. Bối cảnh

Sinh viên Kiến trúc có thể cần sử dụng tiếng Anh trong học tập, đọc tài
liệu, trao đổi với giảng viên và bạn học, trình bày ý tưởng thiết kế,
tham gia hoạt động học thuật, thực tập hoặc làm việc trong môi trường có
yếu tố quốc tế.

Trong phạm vi đồ án này, hệ thống tập trung vào năng lực giao tiếp cơ
bản, đặc biệt là nghe hiểu và diễn đạt bằng lời nói trong những tình
huống đơn giản, có liên quan đến môi trường học tập Kiến trúc.

### 2.2. Vấn đề người dùng

Những khó khăn mà sản phẩm hướng tới hỗ trợ:

-   Người học chưa biết nên bắt đầu luyện nghe--nói từ chủ đề hoặc mức
    độ nào.
-   Cơ hội luyện nói và nhận phản hồi cá nhân có thể chưa đủ thường
    xuyên.
-   Nội dung luyện tập phổ thông có thể chưa gần với các tình huống học
    tập của sinh viên Kiến trúc.
-   Người học khó nhận ra lỗi lặp lại hoặc điểm yếu của mình nếu không
    có lịch sử luyện tập.
-   Người học có thể không biết nên chọn bài tiếp theo dựa trên kết quả
    vừa thực hiện.

Đây là các giả thuyết sản phẩm cần được kiểm chứng bằng khảo sát, phỏng
vấn hoặc thử nghiệm người dùng. Không trình bày chúng như kết luận đại
diện cho toàn bộ sinh viên nếu chưa có dữ liệu thực tế.

### 2.3. Mục tiêu giải quyết

Hệ thống cần giúp người học:

1.  Bắt đầu từ một mức độ luyện tập phù hợp.
2.  Luyện nghe bằng bài học và câu hỏi có đáp án.
3.  Luyện nói bằng micro trong các tình huống có hướng dẫn.
4.  Nhận phản hồi có cấu trúc về nội dung câu trả lời, từ vựng và một số
    lỗi ngữ pháp cơ bản.
5.  Nhìn lại lịch sử và sự thay đổi trong quá trình luyện tập.
6.  Nhận đề xuất bài luyện tiếp theo dựa trên kết quả và điểm yếu đã ghi
    nhận.

------------------------------------------------------------------------

## 3. Mục tiêu và tiêu chí thành công

### 3.1. Mục tiêu sản phẩm

-   Xây dựng ứng dụng di động có luồng luyện nghe--nói cơ bản hoạt động
    từ đầu đến cuối.
-   Cung cấp nội dung tiếng Anh cơ bản gắn với tình huống của sinh viên
    Kiến trúc.
-   Lưu kết quả luyện tập theo người dùng để xem lại tiến độ.
-   Triển khai cơ chế đề xuất nội dung tiếp theo dựa trên kết quả luyện
    tập.
-   Cung cấp website quản trị để quản lý nội dung và người dùng ở mức
    cần thiết.
-   Xây dựng hệ thống có cấu trúc rõ ràng, có thể kiểm thử và trình bày
    trong đồ án tốt nghiệp.

### 3.2. Tiêu chí thành công của MVP

MVP được xem là đạt yêu cầu khi:

-   Người dùng được quản trị viên cấp tài khoản có thể đăng nhập và đăng xuất; hệ thống không mở chức năng tự đăng ký công khai.
-   Người dùng chỉ truy cập được dữ liệu cá nhân theo quyền được cấp.
-   Sinh viên có thể xem danh sách chủ đề và mở bài luyện.
-   Bài nghe phát được nội dung âm thanh và chấm được các câu hỏi có đáp
    án xác định.
-   Sinh viên có thể ghi âm/cung cấp lời nói qua micro, gửi bài để xử lý
    và nhận kết quả khi dịch vụ cần thiết hoạt động.
-   Hệ thống lưu được lần luyện tập, kết quả và phản hồi.
-   Hệ thống có thể đề xuất bài luyện tiếp theo theo quy tắc rõ ràng, có
    xét đến kết quả hoặc điểm yếu gần đây.
-   Sinh viên có thể xem lịch sử và một số chỉ số tiến độ cơ bản.
-   Quản trị viên có thể tạo, xem, sửa, ẩn hoặc quản lý trạng thái nội
    dung học.
-   Các luồng chính có kiểm thử hoặc kịch bản kiểm thử được ghi nhận.
-   Các lỗi mạng, lỗi dịch vụ AI và dữ liệu không hợp lệ được xử lý có
    thông báo phù hợp.
-   Không có khóa bí mật của dịch vụ AI được nhúng trong ứng dụng di
    động hoặc website.

### 3.3. Những chỉ số nên thu thập trong thử nghiệm

Không đặt mục tiêu số liệu trước khi có đường cơ sở. Trong thử nghiệm,
có thể thu thập:

-   Tỷ lệ người dùng hoàn thành bài luyện đầu tiên.
-   Số bài luyện trung bình mỗi người dùng trong một phiên hoặc một tuần
    thử nghiệm.
-   Tỷ lệ bài luyện hoàn tất thành công.
-   Tỷ lệ lỗi kỹ thuật khi phát âm thanh, ghi âm, gửi bài hoặc nhận phản
    hồi.
-   Mức độ hữu ích của phản hồi do người học tự đánh giá.
-   Mức độ phù hợp của chủ đề với sinh viên Kiến trúc.
-   Khả năng hiểu cách sử dụng ứng dụng mà không cần hướng dẫn trực
    tiếp.

------------------------------------------------------------------------

## 4. Đối tượng người dùng và vai trò

### 4.1. Sinh viên --- vai trò chính

**Nhu cầu:** - Luyện nghe và nói tiếng Anh cơ bản. - Học theo chủ đề gần
với môi trường Kiến trúc. - Biết mình đã luyện gì, kết quả ra sao và nên
luyện gì tiếp theo.

**Quyền và chức năng:** - Đăng nhập, đăng xuất bằng tài khoản do quản trị viên cấp. - Không tự đăng ký tài khoản trên ứng dụng. - Xem và cập nhật thông tin hồ sơ cơ bản trong phạm vi được phép. - Làm bài đánh giá đầu vào nếu chức năng
này được bật. - Xem chủ đề, bài học và bài tập được công bố. - Làm bài
nghe và bài nói. - Xem kết quả, phản hồi, lịch sử và tiến độ của bản
thân. - Xem đề xuất luyện tập tiếp theo. - Gửi phản hồi về nội dung hoặc
trải nghiệm nếu chức năng được triển khai.

### 4.2. Quản trị viên --- vai trò quản lý

**Nhu cầu:** - Quản lý tài khoản và nội dung học. - Đảm bảo nội dung
được công bố có chất lượng và phù hợp.

**Quyền và chức năng trong MVP:** - Đăng nhập vào website quản trị bằng tài khoản quản trị được tạo/cấu hình có kiểm soát. - Tạo hoặc nhập tài khoản sinh viên và giảng viên. - Gán vai trò phù hợp cho từng tài khoản; không cho phép người dùng tự chọn hoặc tự nâng quyền. - Kích hoạt, vô hiệu hóa và quản lý trạng thái tài khoản. - Xem danh sách người dùng và thông tin quản lý cần thiết. - Quản lý chủ đề, bài học, bài tập, đáp án và trạng thái công bố. - Tạo, chỉnh sửa, ẩn hoặc ngừng công bố nội dung. - Xem các thống kê sử dụng cơ bản nếu đủ thời gian. - Không được xem dữ liệu nhạy cảm không cần thiết.

### 4.3. Giảng viên --- vai trò mở rộng

> **Cập nhật 2026-10-15 (quyết định chủ dự án):** MVP chỉ có vai trò
> `student` và `admin`. Vai trò `lecturer` và phần mô tả bên dưới **hoãn**;
> admin không tạo tài khoản giảng viên trong MVP.

Giảng viên là một vai trò tài khoản được hệ thống hỗ trợ về mặt phân quyền, nhưng các chức năng nghiệp vụ riêng cho giảng viên là phần mở rộng sau MVP. Trong MVP, quản trị viên có thể cấp tài khoản và gán vai trò giảng viên để chuẩn bị cho giai đoạn mở rộng.

Các khả năng có thể xem xét: - Hồ sơ giảng viên. - Đóng góp nội dung
học. - Gửi nội dung để quản trị viên duyệt. - Nhận yêu cầu góp ý và phản
hồi cho sinh viên. - Xem thông tin học tập được chia sẻ hợp lệ.

Không triển khai quyền giảng viên một cách nửa vời trong MVP. Nếu chưa
có quy trình phân quyền, duyệt nội dung và quản lý dữ liệu phù hợp, chỉ
quản trị viên được phép tạo và công bố nội dung.

### 4.4. Khách chưa đăng nhập

Người chưa đăng nhập chỉ được truy cập màn hình đăng nhập và các thông tin công khai tối thiểu, nếu có. Không có chức năng tự đăng ký công khai. Các chức năng học tập, hồ sơ, quản trị và dữ liệu cá nhân đều yêu cầu đăng nhập bằng tài khoản hợp lệ, đang hoạt động và có vai trò phù hợp.

------------------------------------------------------------------------

## 5. Phạm vi sản phẩm

### 5.1. Trong phạm vi MVP --- bắt buộc

1.  Ứng dụng di động cho sinh viên.
2.  Website quản trị cơ bản.
3.  Backend API dùng chung.
4.  Đăng nhập, đăng xuất, quản lý tài khoản do quản trị viên cấp và phân quyền.
5.  Hồ sơ người dùng cơ bản.
6.  Danh sách chủ đề và nội dung học.
7.  ~~Bài đánh giá đầu vào ở mức cơ bản~~ — **HOÃN** theo quyết định chủ
    dự án 2026-10-15 (B2). MVP dùng chọn mức tự khai báo hoặc bắt đầu ở
    mức cơ bản.
8.  Luyện nghe: `listening_mcq` (nghe chọn đáp án) và
    `listening_fill_blank` (nghe điền từ), chấm bằng đáp án chuẩn.
9.  Luyện nói: `speaking_shadowing` (nghe mẫu, nhại lại, ghi âm; so khớp
    từ giữa transcript và câu mẫu, không chấm phát âm). Hội thoại theo
    vai, nói theo ảnh và thử thách nói có thời lượng **HOÃN** (B2).
10. ~~Sổ câu nói cá nhân~~ — **HOÃN** (B2).
11. Kho nội dung cho phép tái sử dụng cùng chủ đề, câu mẫu, từ vựng hoặc
    âm thanh; MVP chỉ cần hỗ trợ 3 loại bài ở mục 8–9 (chi tiết trong
    `DATABASE.md`).
12. Chuyển lời nói thành văn bản bằng dịch vụ phù hợp, nếu dịch vụ khả
    dụng.
13. Phản hồi hỗ trợ học tập về nội dung, từ vựng và một số lỗi ngữ pháp
    cơ bản, theo tiêu chí phù hợp từng dạng bài.
14. Lưu lịch sử luyện tập.
15. Đề xuất bài luyện tiếp theo dựa trên quy tắc và dữ liệu kết quả.
16. Theo dõi tiến độ cơ bản.
17. Quản lý nội dung học qua website quản trị.
18. Xử lý trạng thái tải, lỗi, mất mạng và lỗi dịch vụ.
19. Tài liệu kỹ thuật và kiểm thử cho các luồng chính.

> **Quyết định phạm vi MVP (chủ dự án, 2026-10-15):** chỉ 3 loại bài
> `listening_mcq`, `listening_fill_blank`, `speaking_shadowing`; chỉ hai
> vai trò `student` và `admin` (vai trò `lecturer` hoãn, chưa có trong
> schema MVP); hoãn đánh giá đầu vào, sổ câu nói, nhập tài khoản hàng
> loạt, gửi phản hồi, hội thoại theo vai, nói theo ảnh và thử thách nói.
> Các mô tả rộng hơn ở những phần khác của PRD (§4.3, §5.4, FR-01,
> FR-05, FR-06, FR-07, FR-08, FR-10, FR-15, §11.1) là định hướng dài
> hạn và **không** thuộc MVP khi mâu thuẫn với ghi chú này. Tài liệu vẫn
> là dự thảo, chưa chuyển sang "Đã chốt".

### 5.2. Nên triển khai sau khi MVP ổn định

-   Nghe rồi kể lại (Listen and Retell).
-   Information Gap với hội thoại linh hoạt.
-   Mô phỏng bảo vệ đồ án và phản biện thiết kế theo lượt hội thoại.
-   Ôn tập cách quãng tự động.
-   Chế độ luyện nói rảnh tay (hands-free), nếu khả năng kỹ thuật và
    trải nghiệm được kiểm chứng.
-   Mini-test theo từng chủ đề.
-   Hồ sơ giảng viên.
-   Giảng viên đóng góp nội dung và quy trình duyệt.
-   Sinh viên gửi yêu cầu góp ý cho giảng viên và nhận phản hồi.
-   Cộng đồng bài viết và bình luận.
-   Thống kê quản trị nâng cao.
-   Cá nhân hóa sâu hơn dựa trên lịch sử dài hạn.

### 5.3. Ngoài phạm vi hiện tại

-   Dạy đầy đủ bốn kỹ năng nghe, nói, đọc, viết.
-   Luyện thi IELTS/VSTEP hoặc cam kết đạt một chứng chỉ.
-   Khẳng định xếp loại CEFR chính xác từ bài đánh giá ngắn do dự án tự
    xây dựng.
-   Chấm phát âm cấp độ âm vị hoặc đánh giá giọng nói chuyên sâu nếu
    chưa tích hợp và kiểm chứng được công nghệ phù hợp.
-   Video call hoặc lớp học trực tuyến thời gian thực.
-   Chat trực tiếp thời gian thực giữa sinh viên và giảng viên.
-   Thanh toán, gói thuê bao hoặc thương mại hóa.
-   Tạo bài học tự động từ đường dẫn YouTube do người dùng nhập.
-   Xây dựng mô hình AI riêng từ đầu.
-   Đảm bảo hệ thống hoạt động ngoại tuyến hoàn toàn.
-   Đưa nội dung do AI tạo thẳng lên ứng dụng mà không có bước kiểm tra
    chất lượng.


### 5.4. Tổ chức phương pháp luyện tập

Không trình bày tất cả phương pháp như những chức năng ngang hàng trên
trang chủ. Sinh viên chọn một trong bốn nhóm luyện tập; các phương pháp
được hiển thị theo nhóm và mức độ phù hợp.

**Nhóm 1 — Luyện nghe**
- Nghe chọn đáp án.
- Nghe điền từ còn thiếu.
- Nghe lấy ý chính và nghe chi tiết.
- Nghe chậm hoặc nghe lại theo câu, nếu tài nguyên âm thanh hỗ trợ.

**Nhóm 2 — Luyện phát âm và nói theo mẫu**
- Shadowing ba bước: nghe mẫu; nghe rồi nhại lại sau câu mẫu; nói đồng
  thời với âm thanh nếu chế độ đó được hỗ trợ.
- Đọc câu mẫu và ghi âm.
- Ghép câu, thay thế từ theo cấu trúc.
- Đọc to câu trả lời sau bài nghe.

**Nhóm 3 — Luyện giao tiếp**
- Hội thoại theo vai.
- Hỏi đáp tăng dần.
- Nói theo ảnh.
- Information Gap (tìm thông tin còn thiếu), ưu tiên bản linh hoạt ở
  giai đoạn mở rộng.

**Nhóm 4 — Luyện nói độc lập và ứng dụng**
- Thử thách nói có thời lượng lựa chọn.
- Nghe rồi kể lại.
- Mô tả công trình, không gian hoặc vật liệu.
- Thuyết trình và bảo vệ đồ án ở mức cơ bản.

Sổ câu nói cá nhân và ôn tập cách quãng là các chức năng hỗ trợ xuyên
suốt bốn nhóm, không phải các nhóm học tách biệt.

### 5.5. Nguyên tắc tái sử dụng nội dung

Một chủ đề có thể được luyện qua nhiều phương pháp mà không cần tạo một
bộ nội dung hoàn toàn mới cho từng phương pháp. Ví dụ, chủ đề
“Describing a Building” có thể đi từ nghe hiểu đoạn giới thiệu công
trình, bắt chước câu mẫu, thay thế thành phần câu, trả lời câu hỏi giao
tiếp, rồi ôn lại câu và từ vựng đã học.

Mô hình bài luyện cần có khả năng cấu hình loại bài, chủ đề, mức độ,
nội dung văn bản, âm thanh, transcript/câu mẫu, câu hỏi, đáp án hoặc
tiêu chí đánh giá, gợi ý và kết quả. Không bắt buộc mọi bài đều dùng
mọi trường; các dạng hội thoại phức tạp có thể bổ sung cấu hình riêng.
Ưu tiên một mô hình bài luyện có thể tái sử dụng thay vì xây dựng một
hệ thống riêng cho từng phương pháp.

------------------------------------------------------------------------

## 6. Nền tảng và công nghệ định hướng

Các công nghệ dưới đây là định hướng ban đầu để thống nhất với tài liệu
kiến trúc. Chi tiết triển khai phải được xác nhận trong
`ARCHITECTURE.md`.

-   **Ứng dụng sinh viên:** Flutter.
-   **Website quản trị:** React + Vite.
-   **Backend:** Node.js + Express.
-   **Cơ sở dữ liệu:** MongoDB, ưu tiên dịch vụ có gói miễn phí phù hợp
    cho giai đoạn phát triển.
-   **Quản lý mã nguồn:** Git.
-   **Môi trường phát triển:** Antigravity hoặc trình soạn thảo tương
    thích.
-   **AI và nhận dạng giọng nói:** tích hợp qua backend; lựa chọn nhà
    cung cấp dựa trên chất lượng, chi phí, giới hạn miễn phí, điều khoản
    sử dụng và khả năng triển khai thực tế.

Không khóa cứng nhà cung cấp AI trong PRD. Cần có phương án dự phòng
hoặc chế độ thông báo khi dịch vụ miễn phí thay đổi giới hạn, ngừng hoạt
động hoặc phát sinh chi phí.

------------------------------------------------------------------------

## 7. Yêu cầu chức năng chi tiết

### FR-01. Quản lý và cấp tài khoản

**Mô tả:** Không cho phép người dùng tự đăng ký công khai. Quản trị viên là người tạo hoặc nhập tài khoản sinh viên, giảng viên và quản lý trạng thái tài khoản.

**Yêu cầu:**
- Quản trị viên có thể tạo tài khoản thủ công hoặc nhập danh sách tài khoản theo định dạng được hệ thống hỗ trợ.
- Mỗi tài khoản có thông tin định danh cần thiết, email duy nhất, vai trò và trạng thái tài khoản.
- Các vai trò MVP: `student` và `admin` (quyết định 2026-10-15). Vai trò `lecturer` hoãn, chưa có trong schema MVP; admin chỉ tạo tài khoản `student`, tài khoản `admin` đầu tiên tạo bằng script có kiểm soát.
- Quản trị viên có thể kích hoạt hoặc vô hiệu hóa tài khoản.
- Người dùng không thể tự tạo tài khoản qua ứng dụng/website, tự thay đổi vai trò hoặc tự nâng quyền.
- Mật khẩu, nếu hệ thống dùng đăng nhập bằng mật khẩu, phải được băm an toàn và không lưu dạng văn bản thuần. Có thể yêu cầu đổi mật khẩu ở lần đăng nhập đầu tiên nếu cơ chế cấp tài khoản sử dụng mật khẩu tạm.
- Dữ liệu đầu vào phải được kiểm tra ở backend; email phải có định dạng hợp lệ và duy nhất.
- Không hiển thị thông tin nội bộ hoặc chi tiết nhạy cảm trong thông báo lỗi.

**Tiêu chí nghiệm thu:**
- Không có luồng đăng ký công khai dành cho sinh viên hoặc giảng viên.
- Quản trị viên được phân quyền có thể tạo tài khoản và gán vai trò hợp lệ.
- Email trùng bị từ chối; dữ liệu sai định dạng được xử lý an toàn.
- Tài khoản bị vô hiệu hóa không thể đăng nhập hoặc tiếp tục sử dụng API được bảo vệ.
- Mật khẩu không xuất hiện dưới dạng rõ trong cơ sở dữ liệu hoặc log.
- Người dùng không thể tự gán vai trò hoặc nâng quyền bằng cách sửa request.

### FR-02. Đăng nhập và đăng xuất

**Mô tả:** Người dùng truy cập hệ thống theo vai trò.

**Yêu cầu:** - Xác thực thông tin đăng nhập ở backend. - Chỉ tài khoản đã được quản trị viên cấp, đang hoạt động và có thông tin đăng nhập hợp lệ mới được truy cập. - Có cơ chế duy trì phiên/token phù hợp với kiến trúc. - Có xử lý token hết hạn hoặc không hợp lệ. - Đăng xuất phải xóa thông tin phiên ở phía ứng dụng theo cơ chế được chọn. - Các API riêng tư phải yêu cầu xác thực. - Sau khi xác thực, hệ thống phải kiểm tra vai trò để điều hướng và cấp quyền đúng.

**Tiêu chí nghiệm thu:** - Tài khoản hợp lệ đăng nhập được. - Sai thông
tin đăng nhập không được cấp quyền. - API riêng tư từ chối yêu cầu không
có thông tin xác thực hợp lệ.

### FR-03. Phân quyền và kiểm soát truy cập

**Mô tả:** Phân tách quyền `student` và `admin` (MVP; `lecturer` hoãn) dựa trên vai trò do hệ thống lưu và quản trị viên được ủy quyền gán.

**Yêu cầu:**
- Quyền được kiểm tra tại backend, không chỉ ẩn nút trên giao diện.
- Sinh viên không được truy cập API quản trị hoặc dữ liệu của người dùng khác.
- Tài khoản giảng viên chỉ được truy cập các chức năng giảng viên đã triển khai và được cấp phép.
- Chỉ tài khoản quản trị được ủy quyền mới được tạo tài khoản, thay đổi vai trò hoặc vô hiệu hóa tài khoản.
- Không tin tưởng vai trò do client tự gửi lên; backend phải lấy vai trò từ dữ liệu tài khoản đã xác thực.
- Từ chối truy cập nếu tài khoản không tồn tại, bị vô hiệu hóa, phiên không hợp lệ hoặc vai trò không phù hợp.

**Tiêu chí nghiệm thu:**
- Gọi trực tiếp API bằng vai trò không phù hợp bị từ chối.
- Tài khoản bị vô hiệu hóa không thể tiếp tục truy cập API được bảo vệ.
- Không thể thay đổi vai trò hoặc nâng quyền bằng cách sửa request từ client.

### FR-04. Hồ sơ cá nhân

**Mô tả:** Cho phép người dùng xem và cập nhật thông tin hồ sơ cơ bản.

**Yêu cầu:** - Chỉ lưu dữ liệu cần thiết cho sản phẩm. - Người dùng chỉ
cập nhật trường được phép. - Không cho phép sửa các trường nhạy cảm như
role, trạng thái quản trị hoặc dữ liệu hệ thống qua API hồ sơ thông
thường.

### FR-05. Chủ đề và nội dung học

**Mô tả:** Sinh viên khám phá nội dung luyện tập theo chủ đề.

**Chủ đề gợi ý ban đầu:** - Giới thiệu bản thân và làm quen. - Giao tiếp
trong lớp học. - Trao đổi tại xưởng thiết kế (design studio). - Mô tả ý
tưởng thiết kế. - Mô tả không gian, công trình hoặc vật liệu. - Trình
bày/bảo vệ đồ án ở mức cơ bản.

Danh sách trên là đề xuất khởi đầu.
- **Nội dung demo MVP đã phê duyệt (B3, quyết định 2026-10-15):** 3 chủ đề gồm (1) Introducing Yourself (Level 1), (2) In the Design Studio (Level 1–2), (3) Describing a Building (Level 2). Mỗi chủ đề gồm 3 bài tập (`listening_mcq`, `listening_fill_blank`, `speaking_shadowing`), tổng cộng 9 bài tập (6 bài nghe cần 6 file MP3). Tất cả gắn nhãn `isDemo = true`, không tự động seed hàng loạt, ưu tiên thử nghiệm 1 bài nghe trước; ưu tiên TTS miễn phí có giấy phép phù hợp (tự thu âm dự phòng), không dùng tài liệu bản quyền chưa cấp phép.

**Yêu cầu:**
- Mỗi chủ đề có tên, mô tả, mức độ và trạng thái công bố.
- Nội dung chưa công bố không xuất hiện với sinh viên.
- Một chủ đề có thể liên kết với nhiều phương pháp luyện tập và tái sử
  dụng từ vựng, câu mẫu, hội thoại hoặc tài nguyên âm thanh.
- Bài luyện được phân loại theo nhóm luyện tập, phương pháp, kỹ năng và
  độ khó.
- Nội dung phải được rà soát ngôn ngữ, đáp án và tính phù hợp trước khi
  công bố.
- Ưu tiên bối cảnh gần với sinh viên Kiến trúc như lớp học, xưởng thiết
  kế, mặt bằng, mặt đứng, không gian, vật liệu, công trình và trình bày
  ý tưởng; chủ đề đời sống cơ bản vẫn có thể dùng làm nền tảng.

### FR-06. Đánh giá đầu vào

**Mô tả:** Ước lượng điểm xuất phát để gợi ý bài luyện ban đầu.

**Yêu cầu:** - Bài đánh giá phải ngắn, dễ hiểu và phù hợp với phạm vi
giao tiếp cơ bản. - Kết quả dùng để gợi ý mức luyện tập hoặc chủ đề ban
đầu. - Không tuyên bố đây là chứng chỉ hoặc phép đo CEFR chuẩn hóa. -
Nếu chưa kịp hoàn thành, hệ thống có thể dùng lựa chọn mức độ tự khai
báo hoặc bắt đầu ở mức cơ bản.

**Tiêu chí nghiệm thu:** - Người dùng hoàn thành được bài đánh giá. -
Kết quả được lưu hoặc dùng để khởi tạo đề xuất. - Giao diện giải thích
rõ ý nghĩa và giới hạn của kết quả.

### FR-07. Luyện nghe

**Mô tả:** Sinh viên nghe đoạn hội thoại hoặc câu nói và trả lời câu
hỏi.

**Các dạng nghe ưu tiên trong MVP:**
- Nghe chọn đáp án.
- Nghe điền từ còn thiếu, với đáp án chuẩn và biến thể được khai báo
  trước nếu cần.
- Nghe lấy ý chính và nghe chi tiết thông qua câu hỏi có đáp án.
- Phát lại âm thanh; tốc độ chậm hoặc phát lại theo câu là ưu tiên bổ
  sung tùy khả năng tài nguyên và thời gian.

**Yêu cầu:**
- Có nội dung âm thanh đi kèm bài nghe.
- Câu hỏi có đáp án chuẩn hoặc quy tắc đánh giá xác định.
- Tính điểm bằng đáp án và quy tắc có thể kiểm thử; không giao việc chấm
  câu hỏi khách quan cho AI.
- Hiển thị kết quả và giải thích/đáp án sau khi nộp bài theo thiết kế.
- Lưu kết quả theo từng lần luyện tập.

**Tiêu chí nghiệm thu:** - Âm thanh phát được trong môi trường được hỗ
trợ. - Câu trả lời được chấm đúng theo đáp án đã cấu hình. - Điểm được
tính nhất quán với cùng một bộ câu trả lời. - Lỗi tải âm thanh được
thông báo và cho phép thử lại.

### FR-08. Luyện nói bằng micro

**Mô tả:** Sinh viên trả lời câu hỏi hoặc thực hành nói theo tình huống,
bao gồm nói theo mẫu, hội thoại theo vai, mô tả hình ảnh và nói độc lập.

**Dạng nói ưu tiên trong MVP:**
- Shadowing ba bước hoặc luyện câu mẫu: nghe mẫu, nhại lại sau mẫu và
  ghi âm/nghe lại; nói đồng thời với audio chỉ triển khai nếu khả thi.
- Hội thoại theo vai với kịch bản giới hạn.
- Nói theo ảnh có câu hỏi/từ gợi ý, ưu tiên ảnh mặt bằng, mặt đứng,
  không gian, vật liệu và công trình.
- Thử thách nói 15, 30 hoặc 60 giây; mặc định có thể dùng 30 giây và
  cho phép điều chỉnh nếu phù hợp.
- Đọc câu mẫu và ghi âm để tái sử dụng nội dung có sẵn.

**Yêu cầu:** - Giải thích khi ứng dụng cần quyền sử dụng micro. - Có
trạng thái sẵn sàng, đang ghi âm, đã ghi âm, đang gửi/xử lý, thành công
và thất bại. - Cho phép nghe lại hoặc ghi âm lại nếu phù hợp với thiết
kế. - Có giới hạn thời lượng/kích thước đầu vào để tránh gửi dữ liệu quá
lớn. - Không tải âm thanh lên khi chưa có thao tác rõ ràng của người
dùng. - Có xử lý khi người dùng từ chối quyền micro, thiết bị không hỗ
trợ hoặc mạng lỗi.

**Tiêu chí nghiệm thu:** - Người dùng có thể ghi âm và gửi bài trên nền
tảng được hỗ trợ. - Ứng dụng không bị treo khi quyền micro bị từ chối. -
Lỗi ghi âm hoặc gửi bài có thông báo và hướng xử lý.

### FR-09. Chuyển giọng nói thành văn bản (STT)

**Mô tả:** Chuyển nội dung lời nói thành văn bản để hỗ trợ đánh giá.

**Yêu cầu:** - Việc gọi dịch vụ STT thực hiện qua backend hoặc một cơ
chế bảo mật tương đương đã được duyệt. - Không nhúng khóa bí mật của nhà
cung cấp trong ứng dụng. - Lưu trạng thái xử lý và thông báo khi không
thể nhận dạng. - Có thể lưu bản chép lời cùng lần luyện tập nếu cần
thiết và phù hợp với chính sách dữ liệu. - Không coi bản chép lời là
hoàn toàn chính xác; phản hồi cần xét khả năng nhận dạng sai.

### FR-10. Phản hồi luyện nói bằng AI

**Mô tả:** Cung cấp phản hồi giúp người học cải thiện câu trả lời.

**Phạm vi phản hồi ưu tiên:** - Mức độ hoàn thành nhiệm vụ và mức độ
liên quan đến câu hỏi/tình huống. - Các ý quan trọng đã truyền đạt khi
bài có tiêu chí ý chính. - Từ vựng cơ bản và gợi ý cách diễn đạt tự
nhiên hơn. - Một số lỗi ngữ pháp cơ bản có thể nhận diện từ bản chép lời.
- Câu mẫu hoặc cách trả lời tham khảo. - Một gợi ý cụ thể cho lần luyện
tiếp theo.

**Quy tắc theo dạng bài:**
- Với hội thoại theo vai, có thể dùng từ khóa/ý chính để kiểm tra nhiệm
  vụ, nhưng phải chấp nhận các cách diễn đạt tương đương đã được định
  nghĩa; không chỉ so khớp nguyên văn.
- Nếu câu trả lời chưa đạt, ưu tiên gợi ý theo từng mức thay vì bắt
  người học làm lại từ đầu ngay lập tức.
- Với nói theo ảnh, nghe rồi kể lại hoặc nói tự do, đánh giá theo ý
  chính/nhiệm vụ và các tiêu chí đơn giản của bài; không chỉ đếm từ khóa.
- Với bài nói ngắn, thời lượng và transcript chỉ là tín hiệu hỗ trợ,
  không đủ để kết luận trình độ tổng thể.

**Yêu cầu:** - Phản hồi cần dễ hiểu, mang tính xây dựng và phù hợp trình
độ cơ bản. - Tách biệt nội dung người học nói, bản chép lời và nhận xét
do AI tạo ra. - Không khẳng định chấm chính xác phát âm, ngữ điệu hoặc
âm vị nếu hệ thống chỉ có bản chép lời. - Không đưa ra điểm số giả tạo
với độ chính xác không được chứng minh. - Có xử lý khi AI trả về nội
dung rỗng, sai định dạng, quá chậm hoặc không khả dụng. - Hiển thị thông
báo khi phản hồi AI không thể tạo được; nếu phù hợp, vẫn lưu trạng thái
bài luyện.

**Tiêu chí nghiệm thu:** - Với đầu vào hợp lệ và dịch vụ hoạt động,
người dùng nhận được phản hồi theo cấu trúc thống nhất. - Phản hồi không
được trình bày như kết luận tuyệt đối. - Khi dịch vụ lỗi, ứng dụng không
mất dữ liệu đã nhập và cho phép thử lại nếu khả thi.

### FR-11. Lịch sử luyện tập

**Mô tả:** Lưu mỗi lần luyện tập thành một bản ghi riêng.

**Thông tin có thể lưu:** - Người dùng. - Bài tập/chủ đề. - Kỹ năng. -
Thời điểm thực hiện. - Trạng thái hoàn thành. - Điểm hoặc kết quả định
lượng nếu có. - Bản chép lời và phản hồi nếu cần thiết. - Thời lượng
hoặc metadata cần cho tiến độ.

**Yêu cầu:** - Mỗi lần làm bài là một lần thử riêng, không ghi đè kết
quả trước đó. - Người dùng chỉ xem được lịch sử của mình. - Dữ liệu lịch
sử phải được truy vấn theo người dùng và thời gian hiệu quả.
- **Chính sách dữ liệu học tập (quyết định 2026-10-15):**
  - Không tự động xóa lịch sử theo thời hạn trong MVP.
  - Sinh viên có thể chủ động xóa lịch sử luyện tập của mình (từng bài hoặc toàn bộ) sau khi xác nhận.
  - Khi xóa lịch sử, hệ thống tự động cập nhật hoặc tính lại các thống kê tiến độ phụ thuộc vào dữ liệu đã xóa.
  - Khi xóa tài khoản, phải có quy trình dọn dẹp triệt để dữ liệu học tập gắn với tài khoản, không để sót dữ liệu cá nhân.

### FR-12. Đề xuất bài luyện tiếp theo

**Mô tả:** Đưa ra bài luyện tiếp theo dựa trên kết quả và điểm yếu.

**Luồng cốt lõi:**

1.  Người học hoàn thành bài luyện.
2.  Hệ thống ghi nhận kết quả.
3.  Hệ thống xác định kỹ năng/chủ đề/loại lỗi cần ưu tiên từ dữ liệu có
    sẵn.
4.  Hệ thống đề xuất bài phù hợp.
5.  Người học thực hiện bài tiếp theo.
6.  Kết quả mới được dùng để cập nhật đề xuất.

**Yêu cầu:** - Bản MVP nên dùng quy tắc minh bạch, có thể kiểm thử; AI
có thể hỗ trợ phân tích phản hồi nhưng không phải thành phần duy nhất
quyết định. - Đề xuất phải dựa trên dữ liệu thực tế đã có, không giả
định người học mắc lỗi chưa được ghi nhận. - Nếu chưa có đủ dữ liệu, đề
xuất bài bắt đầu hoặc bài cơ bản theo chủ đề. - Có phương án dự phòng
nếu dịch vụ AI không khả dụng. - Không yêu cầu hệ thống tự động tạo bài
học mới trong MVP; ưu tiên chọn từ kho nội dung đã được duyệt.

**Ví dụ quy tắc ở mức khái niệm:** - Nếu kết quả nghe của một chủ đề
thấp hơn ngưỡng cấu hình, ưu tiên bài nghe cùng chủ đề ở mức tương đương
hoặc dễ hơn. - Nếu bản chép lời cho thấy người học thiếu từ vựng liên
quan đến chủ đề, gợi ý bài có từ vựng/câu mẫu của chủ đề đó. - Nếu người
học hoàn thành tốt một bài, đề xuất bài tiếp theo có độ khó cao hơn một
bước, nếu có nội dung phù hợp.

Ngưỡng điểm và thuật toán cụ thể được xác định trong thiết kế kỹ thuật,
không cố định trong PRD.

### FR-13. Tiến độ học tập

**Mô tả:** Cho người học nhìn thấy hoạt động và tiến bộ của bản thân.

**Yêu cầu MVP:** - Hiển thị số lần/bài luyện đã hoàn thành. - Hiển thị
kết quả gần đây hoặc theo chủ đề. - Cho phép xem lại lịch sử. - Tránh
biểu đồ hoặc chỉ số gây hiểu lầm khi dữ liệu còn ít. - Không tuyên bố
người học đã đạt trình độ chuẩn hóa nếu không có cơ sở đánh giá.

### FR-14. Website quản trị nội dung

**Mô tả:** Quản trị viên quản lý nội dung được hiển thị trong ứng dụng.

**Yêu cầu:** - Tạo, xem, chỉnh sửa và thay đổi trạng thái chủ đề/bài
học/bài tập. - Quản lý câu hỏi, đáp án và tài nguyên âm thanh liên
quan. - Kiểm tra trường bắt buộc và định dạng dữ liệu. - Có trạng thái
nháp/công bố/ẩn hoặc cơ chế tương đương. - Nội dung chưa hợp lệ không
được công bố. - Chỉ vai trò được cấp quyền mới truy cập được chức năng
quản trị.

### FR-15. Phản hồi từ người dùng

**Mô tả:** Cho phép người dùng gửi góp ý về nội dung hoặc trải nghiệm.

**Ưu tiên:** Có thể để sau MVP nếu thời gian hạn chế.

**Yêu cầu khi triển khai:** - Ghi nhận nội dung góp ý, người gửi (nếu đã
đăng nhập), thời điểm và trạng thái xử lý. - Giới hạn độ dài và kiểm tra
đầu vào. - Không cho phép gửi nội dung không giới hạn hoặc tạo spam dễ
dàng.

### FR-16. Cộng đồng và tương tác

**Trạng thái:** Ngoài phạm vi MVP.

Có thể xem xét bài viết và bình luận trong giai đoạn mở rộng. Trước khi
triển khai cần có: - Quy tắc nội dung. - Cơ chế báo cáo/ẩn/xóa nội
dung. - Phân quyền kiểm duyệt. - Giới hạn chống spam. - Chính sách xử lý
nội dung không phù hợp.

### FR-17. Hồ sơ và chức năng giảng viên

**Trạng thái:** Ngoài phạm vi MVP.

Nếu triển khai, cần xác định rõ: - Cách xác minh vai trò giảng viên. -
Quyền xem dữ liệu sinh viên. - Quy trình gửi, duyệt và công bố nội
dung. - Cơ chế yêu cầu góp ý và trả lời. - Nhật ký thay đổi nội dung và
phân quyền.

------------------------------------------------------------------------

## 8. Yêu cầu phi chức năng

### NFR-01. Bảo mật

-   Mật khẩu phải được băm bằng thuật toán phù hợp; không lưu mật khẩu
    dạng rõ.
-   Mọi quyền truy cập dữ liệu riêng tư phải được kiểm tra ở backend.
-   Khóa API, chuỗi kết nối và bí mật phải nằm trong biến môi trường
    hoặc cơ chế quản lý bí mật phù hợp.
-   Không đưa bí mật vào Git, mã nguồn client, log hoặc tài liệu công
    khai.
-   Kiểm tra và làm sạch dữ liệu đầu vào.
-   Giới hạn quyền truy cập cơ sở dữ liệu ở mức cần thiết.
-   Không ghi log dữ liệu nhạy cảm hoặc nội dung âm thanh không cần
    thiết.
-   Có giới hạn kích thước/tần suất cho các endpoint dễ bị lạm dụng, đặc
    biệt là endpoint AI và tải âm thanh.

### NFR-02. Quyền riêng tư và dữ liệu

-   Chỉ thu thập dữ liệu cần thiết cho chức năng.
-   Thông báo rõ khi âm thanh được gửi đến dịch vụ xử lý bên ngoài, nếu
    có.
-   Không dùng dữ liệu người học cho mục đích khác ngoài phạm vi đã
    thông báo.
-   **Tuyệt đối không sử dụng transcript hoặc feedback cho mục đích huấn luyện mô hình** nếu chưa có căn cứ và sự cho phép phù hợp.
-   **Không lưu lâu dài audio ghi âm của sinh viên trên máy chủ sau khi xử lý.** Client giữ bản ghi để gửi lại nếu cần.
-   Không tự đặt thời hạn lưu trữ pháp lý khi chưa được xác minh; các khía cạnh pháp lý cần được rà soát trước khi phát hành chính thức.
-   Không mặc định công khai bản ghi âm, bản chép lời hoặc lịch sử học tập.
-   Tránh lưu âm thanh lâu dài nếu không cần cho chức năng.

### NFR-03. Hiệu năng và khả năng phản hồi

-   Các màn hình thông thường cần phản hồi nhanh trong điều kiện mạng và
    máy chủ bình thường.
-   Tác vụ AI/STT có thể mất thời gian; giao diện phải có trạng thái
    đang xử lý và tránh gửi lặp do người dùng bấm nhiều lần.
-   Có timeout và xử lý lỗi cho các dịch vụ bên ngoài.
-   Không đặt SLA hoặc thời gian phản hồi tuyệt đối trước khi đo trên
    môi trường triển khai thực tế.

### NFR-04. Độ tin cậy

-   Lỗi một dịch vụ bên ngoài không được làm ứng dụng sập.
-   Lỗi mạng cần có thông báo và khả năng thử lại hợp lý.
-   Kết quả đã lưu thành công không bị mất khi người dùng chuyển màn
    hình.
-   Các thao tác quan trọng cần có phản hồi thành công/thất bại rõ ràng.

### NFR-05. Khả năng bảo trì

-   Tách biệt giao diện, nghiệp vụ, truy cập dữ liệu và tích hợp dịch vụ
    ngoài ở mức phù hợp.
-   Tránh đặt toàn bộ logic trong một màn hình hoặc một tệp lớn.
-   Tên biến, hàm, API và mô hình dữ liệu nhất quán.
-   Dùng cấu hình môi trường thay vì viết cứng URL/secret.
-   Các quy tắc chấm điểm và đề xuất phải có thể kiểm thử độc lập.
-   Thay đổi kiến trúc hoặc thêm thư viện quan trọng phải có lý do và
    được chủ dự án chấp thuận.

### NFR-06. Khả năng tương thích

-   Ứng dụng Flutter ưu tiên kiểm thử trên thiết bị iPhone thực tế mà
    chủ dự án có thể sử dụng.
-   Phải xác định rõ quy trình build iOS: build native iOS cần môi
    trường macOS/Xcode; môi trường Windows không thể tự thực hiện toàn
    bộ quy trình native iOS.
-   Website quản trị cần hoạt động trên trình duyệt desktop hiện đại.
-   Kiểm tra quyền micro, phát âm thanh và định dạng tệp trên thiết bị
    mục tiêu.
-   Flutter Web có thể hỗ trợ kiểm tra một phần giao diện, nhưng không
    thay thế kiểm thử native iOS đối với micro và quyền hệ thống.

### NFR-07. Chi phí

-   Ưu tiên công cụ, dịch vụ và gói miễn phí trong giai đoạn phát triển.
-   Không sử dụng dịch vụ trả phí hoặc vượt hạn mức mà chưa được chủ dự
    án chấp thuận.
-   Backend cần kiểm soát số lần gọi AI/STT và kích thước dữ liệu.
-   Có thông báo/lỗi dự phòng khi hết hạn mức hoặc dịch vụ không khả
    dụng.
-   Không cam kết chi phí vận hành bằng 0 tuyệt đối; chi phí phụ thuộc
    nhà cung cấp, lưu lượng và thay đổi chính sách.

### NFR-08. Khả năng tiếp cận và trải nghiệm

-   Giao diện dùng ngôn ngữ rõ ràng, ưu tiên tiếng Việt cho hướng dẫn
    thao tác.
-   Câu hỏi, hướng dẫn và phản hồi tiếng Anh phù hợp người học ở trình
    độ cơ bản.
-   Nút ghi âm, phát lại, gửi bài và thử lại cần dễ nhận biết.
-   Không chỉ dùng màu sắc để biểu thị đúng/sai hoặc trạng thái.
-   Hiển thị trạng thái rỗng, tải, lỗi và thành công nhất quán.

------------------------------------------------------------------------

## 9. Luồng người dùng chính

### 9.1. Luồng bắt đầu học

1.  Sinh viên mở ứng dụng.
2.  Đăng nhập bằng tài khoản do quản trị viên cấp.
3.  Backend xác thực tài khoản, kiểm tra trạng thái hoạt động và vai trò sinh viên.
4.  Hoàn thiện hồ sơ tối thiểu nếu cần.
4.  Làm bài đánh giá đầu vào hoặc chọn bắt đầu ở mức cơ bản.
5.  Xem đề xuất chủ đề/bài luyện.
6.  Mở bài và bắt đầu luyện tập.

### 9.2. Luồng luyện nghe

1.  Chọn chủ đề.
2.  Chọn bài nghe.
3.  Xem hướng dẫn và phát âm thanh.
4.  Trả lời câu hỏi.
5.  Nộp bài.
6.  Hệ thống chấm theo đáp án chuẩn.
7.  Hiển thị kết quả và giải thích.
8.  Lưu lịch sử.
9.  Đề xuất bài tiếp theo.

### 9.3. Luồng luyện nói

1.  Chọn chủ đề và tình huống.
2.  Đọc câu hỏi/hướng dẫn.
3.  Cấp quyền micro nếu được yêu cầu.
4.  Ghi âm câu trả lời.
5.  Nghe lại hoặc ghi âm lại nếu hỗ trợ.
6.  Gửi bài.
7.  Backend xử lý STT và yêu cầu AI tạo phản hồi.
8.  Hiển thị bản chép lời, phản hồi và gợi ý cải thiện.
9.  Lưu kết quả.
10. Đề xuất bài luyện tiếp theo.

### 9.4. Luồng quản trị nội dung

1.  Quản trị viên đăng nhập website.
2.  Mở khu vực quản lý chủ đề/bài tập.
3.  Tạo hoặc chỉnh sửa nội dung.
4.  Kiểm tra dữ liệu bắt buộc và đáp án/tài nguyên.
5.  Lưu nháp hoặc công bố.
6.  Nội dung đã công bố mới xuất hiện trong ứng dụng sinh viên.

### 9.5. Luồng lỗi dịch vụ AI

1.  Người dùng gửi bài nói.
2.  Hệ thống hiển thị trạng thái xử lý.
3.  Nếu STT/AI lỗi hoặc hết hạn mức, hệ thống thông báo rõ.
4.  Nếu dữ liệu đã được lưu, không yêu cầu người dùng ghi âm lại một
    cách không cần thiết.
5.  Cho phép thử lại khi phù hợp; không hiển thị phản hồi bịa hoặc điểm
    số giả.

------------------------------------------------------------------------

## 10. Nội dung học và tiêu chuẩn chất lượng

### 10.1. Định hướng nội dung

Nội dung nên kết hợp giao tiếp đời sống đại học với các tình huống có
liên quan đến Kiến trúc. Không nên làm toàn bộ nội dung quá chuyên ngành
đến mức người học trình độ cơ bản không thể sử dụng.

### 10.2. Cấu trúc bài học đề xuất

Một đơn vị nội dung/bài luyện có thể gồm: - Tên và mục tiêu. - Chủ đề,
nhóm luyện tập, phương pháp, kỹ năng và mức độ. - Từ vựng/cụm từ trọng
tâm. - Câu mẫu hoặc hội thoại. - Âm thanh và transcript nếu có. - Ảnh
hoặc tài nguyên trực quan nếu phù hợp. - Câu hỏi/nhiệm vụ. - Đáp án
chuẩn, các cách diễn đạt tương đương được chấp nhận hoặc tiêu chí đánh
giá. - Gợi ý theo từng mức. - Kết quả và phản hồi sau khi hoàn thành.

Không phải mọi bài đều cần đầy đủ các trường trên. Thiết kế dữ liệu cần
cho phép tái sử dụng cùng từ vựng, câu mẫu, audio hoặc tình huống ở
nhiều phương pháp luyện khác nhau.

Cấu trúc dữ liệu chính xác được xác định trong `DATABASE.md`.

### 10.3. Tiêu chuẩn biên tập

-   Ngôn ngữ đúng và tự nhiên ở mức cơ bản.
-   Tình huống rõ ràng, gần với trải nghiệm sinh viên.
-   Hướng dẫn không mơ hồ.
-   Đáp án chuẩn được kiểm tra.
-   Âm thanh khớp với nội dung văn bản.
-   Không dùng nội dung có bản quyền khi chưa có quyền sử dụng.
-   Nội dung do AI hỗ trợ tạo phải được rà soát trước khi công bố.

------------------------------------------------------------------------

## 11. Nguyên tắc thiết kế giao diện

### 11.1. Ứng dụng sinh viên

Ưu tiên các khu vực: - Đăng nhập. - Trang chủ học tập. - Danh
sách chủ đề. - Trang nhóm luyện tập (luyện nghe; luyện nói theo mẫu;
luyện giao tiếp; luyện nói độc lập/ứng dụng). - Chi tiết chủ đề/bài học.
- Màn hình luyện nghe. - Màn hình luyện nói phù hợp từng phương pháp.
- Kết quả và phản hồi. - Sổ câu nói cá nhân. - Lịch sử/tiến độ. - Hồ
sơ/cài đặt.

Không hiển thị tất cả phương pháp như các chức năng ngang hàng trên
trang chủ. Sổ câu nói cá nhân và ôn tập là các tiện ích xuyên suốt.

Đây là danh sách màn hình định hướng; luồng và cấu trúc chi tiết sẽ được
chốt trong `UI_UX.md`.

### 11.2. Website quản trị

Ưu tiên: - Đăng nhập. - Tổng quan tối thiểu. - Quản lý tài khoản (tạo/nhập tài khoản, gán vai trò, kích hoạt/vô hiệu hóa). - Quản lý chủ đề. - Quản lý
bài học/bài tập.

### 11.3. Quy tắc chung

-   Không tạo màn hình chỉ để làm giao diện trông đầy đủ nếu chưa có
    chức năng thực.
-   Mỗi thao tác cần có phản hồi.
-   Các biểu mẫu cần báo lỗi gần trường dữ liệu liên quan.
-   Không để dữ liệu giả/demo xuất hiện như dữ liệu thật trong bản trình
    diễn cuối.
-   Có dữ liệu mẫu được đánh dấu rõ trong môi trường phát triển.

------------------------------------------------------------------------

## 12. Quy tắc AI và giới hạn đánh giá

### 12.1. Vai trò của AI

AI hỗ trợ: - Phân tích bản chép lời. - Đưa ra gợi ý về từ vựng, cách
diễn đạt và một số lỗi ngữ pháp. - Tóm tắt điểm cần cải thiện. - Hỗ trợ
phân loại điểm yếu để đề xuất bài tiếp theo.

AI không thay thế: - Đáp án chuẩn cho câu hỏi nghe có đáp án xác định. -
Quy tắc phân quyền. - Kiểm tra dữ liệu và logic nghiệp vụ. - Kiểm duyệt
chất lượng nội dung trước khi công bố. - Đánh giá phát âm chuyên sâu khi
không có công nghệ phù hợp.

### 12.2. Đầu ra phản hồi có cấu trúc

Phản hồi nên có các phần rõ ràng, ví dụ: - **Bản chép lời:** nội dung hệ
thống nhận dạng được. - **Điểm tốt:** một nhận xét cụ thể nếu có căn
cứ. - **Cần cải thiện:** tối đa một số vấn đề quan trọng, tránh quá
tải. - **Gợi ý diễn đạt:** câu mẫu hoặc cách nói tự nhiên hơn. -
**Từ/cụm từ nên học:** một danh sách ngắn liên quan đến tình huống. -
**Bài luyện tiếp theo:** đề xuất từ nội dung hiện có.

Đây là cấu trúc sản phẩm mong muốn; schema API sẽ được quy định trong
`API.md`.

### 12.3. Xử lý đầu ra không đáng tin cậy

-   Kiểm tra định dạng đầu ra trước khi hiển thị/lưu.
-   Không hiển thị nội dung lỗi hoặc dữ liệu nội bộ.
-   Nếu AI không trả lời, trả lời sai định dạng hoặc vượt thời gian chờ,
    thông báo lỗi phù hợp.
-   Không để AI tự sinh endpoint, tự thay đổi dữ liệu người dùng hoặc tự
    cấp quyền.
-   Không gửi thông tin cá nhân không cần thiết đến dịch vụ AI.

------------------------------------------------------------------------

## 13. Dữ liệu, bảo mật và lưu trữ

Các thực thể dữ liệu dự kiến gồm: - Người dùng. - Chủ đề. - Bài học/bài
tập. - Câu hỏi và đáp án. - Kết quả đánh giá đầu vào. - Lần luyện tập. -
Phản hồi AI. - Đề xuất luyện tập. - Góp ý người dùng (nếu triển khai).

Tên collection, trường, kiểu dữ liệu, chỉ mục và quan hệ chính thức được
xác định trong `DATABASE.md`.

Nguyên tắc: - Mỗi lần luyện tập là một bản ghi riêng. - Dữ liệu riêng tư
phải gắn với người dùng và được kiểm tra quyền truy cập. - Không lưu âm
thanh lâu dài nếu không cần. - Có phân biệt dữ liệu phát triển, dữ liệu
thử nghiệm và dữ liệu người dùng thật. - Không đưa dữ liệu thật hoặc
secret vào repository. - Có phương án sao lưu/khôi phục phù hợp với quy
mô đồ án và dịch vụ được chọn.

------------------------------------------------------------------------

## 14. Giả định, phụ thuộc và rủi ro

### 14.1. Giả định

-   Chủ dự án có thể phát triển và kiểm thử phần lớn hệ thống bằng các
    công cụ đã cài đặt.
-   Nội dung ban đầu có thể được biên soạn thủ công và quản lý qua
    website.
-   Có thể sử dụng một dịch vụ STT/AI phù hợp trong giới hạn miễn phí
    hoặc chi phí được duyệt.
-   Có thiết bị iPhone để kiểm thử trải nghiệm ứng dụng, nhưng việc
    build native iOS cần môi trường macOS/Xcode.
-   MVP có thể được giới hạn để phù hợp thời gian đồ án.

### 14.2. Rủi ro và phương án giảm thiểu

  -----------------------------------------------------------------------
  Rủi ro                  Ảnh hưởng               Giảm thiểu
  ----------------------- ----------------------- -----------------------
  Dịch vụ AI/STT thay đổi Không thể tạo phản hồi  Giới hạn lượt gọi, kiểm
  gói miễn phí hoặc hết                           tra hạn mức, thông báo
  hạn mức                                         lỗi và có phương án dự
                                                  phòng

  Nhận dạng giọng nói sai Phản hồi không chính    Hiển thị bản chép lời,
                          xác                     cho phép thử lại; không
                                                  đánh giá phát âm chỉ từ
                                                  transcript

  Phạm vi quá rộng        Không hoàn thành MVP    Ưu tiên chức năng cốt
                                                  lõi; chức năng cộng
                                                  đồng/giảng viên để sau

  Nội dung học kém chất   Giảm giá trị học tập    Rà soát nội dung và đáp
  lượng                                           án trước khi công bố

  Tích hợp micro trên iOS Luồng luyện nói bị ảnh  Kiểm thử sớm trên thiết
  gặp vấn đề              hưởng                   bị thật; xác nhận quy
                                                  trình build iOS

  AI Agent sửa nhiều tệp  Khó kiểm soát chất      Giao nhiệm vụ nhỏ, giới
  ngoài phạm vi           lượng                   hạn phạm vi, review
                                                  diff và dùng Git

  Dữ liệu người dùng bị   Rủi ro bảo mật          Phân quyền backend,
  truy cập sai quyền                              kiểm thử truy cập chéo
                                                  tài khoản

  Máy phát triển hạn chế  Chậm phát triển         Tránh chạy emulator
  tài nguyên                                      nặng, phát triển theo
                                                  từng thành phần, dùng
                                                  dịch vụ cloud phù hợp
  -----------------------------------------------------------------------

### 14.3. Điều kiện cần xác nhận trước khi triển khai

-   Nhà cung cấp STT/AI và giới hạn sử dụng thực tế.
-   Phương án build và kiểm thử ứng dụng iOS.
-   Cơ chế xác thực và lưu phiên.
-   Cách quản trị viên tạo/nhập tài khoản, cấp vai trò và vô hiệu hóa tài khoản.
-   Cơ chế cấp thông tin đăng nhập ban đầu và đổi mật khẩu lần đầu, nếu dùng mật khẩu.
-   Chính sách lưu/xóa âm thanh và bản chép lời.
-   Số lượng chủ đề, bài học và bài tập tối thiểu cho bản demo.
-   Phạm vi chính xác của bài đánh giá đầu vào.
-   Các chức năng mở rộng có được đưa vào đồ án hay không sau khi MVP
    hoàn thành.

------------------------------------------------------------------------

## 15. Kế hoạch phát triển ở mức sản phẩm

Kế hoạch chi tiết và phân chia nhiệm vụ được trình bày trong
`IMPLEMENTATION_PLAN.md`. Ở cấp độ PRD, thứ tự ưu tiên là:

1.  **Nền móng dự án:** repository, cấu trúc thư mục, cấu hình môi
    trường, quy tắc Agent.
2.  **Backend và dữ liệu:** kết nối cơ sở dữ liệu, mô hình người dùng,
    xác thực, phân quyền.
3.  **Quản trị nội dung tối thiểu:** tạo và công bố chủ đề/bài tập.
4.  **Ứng dụng sinh viên:** đăng nhập bằng tài khoản do quản trị viên cấp, danh sách chủ đề, chi tiết bài
    học.
5.  **Luyện nghe:** phát âm thanh, câu hỏi, chấm điểm, lưu kết quả.
6.  **Luyện nói:** micro, gửi âm thanh, STT, phản hồi AI.
7.  **Cá nhân hóa:** quy tắc đề xuất bài tiếp theo.
8.  **Tiến độ:** lịch sử và tổng hợp kết quả.
9.  **Kiểm thử tích hợp:** kiểm thử luồng từ app đến backend và dịch vụ
    ngoài.
10. **Hoàn thiện đồ án:** sửa lỗi, rà soát bảo mật, chuẩn bị dữ liệu
    demo và tài liệu.

Không bắt đầu bằng việc yêu cầu Agent xây dựng toàn bộ sản phẩm trong
một prompt duy nhất.

------------------------------------------------------------------------

## 16. Quy tắc nghiệm thu tổng thể

MVP chỉ được xem là sẵn sàng trình diễn khi:

-   Các luồng chính hoạt động với dữ liệu thực trong môi trường thử
    nghiệm.
-   Không phụ thuộc vào dữ liệu giả được hard-code để mô phỏng chức năng
    cốt lõi.
-   Tài khoản và quyền truy cập được kiểm tra ở backend.
-   Kết quả bài nghe được tính nhất quán.
-   Luồng luyện nói xử lý được cả thành công và thất bại của STT/AI.
-   Lịch sử luyện tập được lưu và truy xuất đúng người dùng.
-   Đề xuất bài tiếp theo có thể giải thích bằng quy tắc/dữ liệu đã ghi
    nhận.
-   Website quản trị có thể quản lý nội dung được ứng dụng sử dụng.
-   Có hướng dẫn cấu hình môi trường và chạy dự án.
-   Có danh sách kiểm thử, lỗi còn tồn tại và giới hạn đã biết.
-   Không chứa secret trong repository.
-   Có thể trình bày rõ các phần đã hoàn thành, phần chưa hoàn thành và
    các giới hạn của AI.

------------------------------------------------------------------------

## 17. Quy tắc thay đổi yêu cầu

-   PRD là nguồn yêu cầu sản phẩm chính ở cấp cao.
-   Khi phát hiện yêu cầu mới, trước tiên xác định nó thuộc MVP, giai
    đoạn sau hay ngoài phạm vi.
-   Không tự động thêm tính năng vào MVP chỉ vì AI Agent đề xuất.
-   Thay đổi ảnh hưởng đến kiến trúc, dữ liệu, API, bảo mật hoặc thời
    gian phải được chủ dự án chấp thuận.
-   Khi yêu cầu được duyệt thay đổi, cập nhật PRD và các tài liệu liên
    quan trước hoặc cùng lúc với việc triển khai.
-   Mọi nhiệm vụ cho AI Agent phải nêu rõ mục tiêu, phạm vi, tiêu chí
    nghiệm thu và các phần không được tự ý sửa.

------------------------------------------------------------------------

## 18. Từ điển thuật ngữ

-   **MVP:** Phiên bản tối thiểu có thể sử dụng để kiểm chứng giá trị
    cốt lõi.
-   **STT (Speech-to-Text):** Công nghệ chuyển lời nói thành văn bản.
-   **Backend:** Thành phần xử lý nghiệp vụ, xác thực, dữ liệu và kết
    nối dịch vụ.
-   **API:** Giao diện để ứng dụng và backend trao đổi dữ liệu.
-   **Bài luyện:** Một hoạt động học có hướng dẫn và kết quả.
-   **Lần luyện tập (attempt):** Một lần người dùng thực hiện một bài;
    các lần được lưu riêng.
-   **Đề xuất thích ứng:** Gợi ý bài tiếp theo dựa trên kết quả và điểm
    yếu đã ghi nhận.
-   **Nội dung công bố:** Nội dung đã được kiểm tra và cho phép hiển thị
    với sinh viên.

------------------------------------------------------------------------

## 19. Quyết định cần chủ dự án xác nhận

Trước khi xem PRD là bản chốt, cần xác nhận:

-   [ ] MVP chỉ gồm sinh viên + quản trị viên, chưa triển khai vai trò
    giảng viên.
-   [ ] Cộng đồng bài viết/bình luận để sau MVP.
-   [ ] Mini-test theo chủ đề để sau MVP nếu thời gian không đủ.
-   [ ] Đánh giá đầu vào là tính năng ưu tiên, nhưng có thể lùi nếu ảnh
    hưởng luồng nghe--nói.
-   [ ] Nội dung ban đầu được quản trị viên nhập và rà soát thủ công.
-   [ ] MVP ưu tiên các phương pháp: nghe chọn đáp án, nghe điền từ,
    shadowing ba bước, hội thoại theo vai, nói theo ảnh, thử thách nói
    có thời lượng lựa chọn và sổ câu nói cá nhân.
-   [ ] Các phương pháp được tổ chức thành bốn nhóm; một chủ đề có thể
    tái sử dụng qua nhiều phương pháp luyện tập.
-   [ ] Chấm hội thoại theo vai chấp nhận cách diễn đạt tương đương đã
    khai báo; nói theo ảnh/nói tự do được đánh giá theo ý chính và mức
    hoàn thành nhiệm vụ, không chỉ dựa vào từ khóa.
-   [ ] Nghe rồi kể lại, Information Gap linh hoạt, mô phỏng bảo vệ đồ
    án, ôn tập cách quãng tự động và hands-free để giai đoạn mở rộng.
-   [ ] Bài nghe chấm bằng đáp án chuẩn; AI không thay thế cơ chế chấm
    xác định.
-   [ ] Đánh giá nói dựa trên transcript và phản hồi AI; không cam kết
    chấm phát âm chuyên sâu.
-   [ ] Dịch vụ AI/STT được chọn sau khi kiểm tra gói miễn phí, giới hạn
    và điều khoản.
-   [ ] Ứng dụng iOS sẽ được kiểm thử theo điều kiện build thực tế;
    Windows không thay thế macOS/Xcode cho native iOS.
-   [ ] Chỉ phát triển chức năng mở rộng sau khi các tiêu chí MVP đạt.

**Trạng thái đề xuất:** Dùng tài liệu này làm bản PRD 1.2 để rà soát.

**Ghi nhận quyết định ngày 2026-10-15 (chưa tích các ô trên, PRD vẫn là dự thảo):**
- Đã quyết định: MVP chỉ `student` + `admin`; 3 loại bài (`listening_mcq`, `listening_fill_blank`, `speaking_shadowing`); hoãn đánh giá đầu vào, sổ câu nói, hội thoại theo vai, nói theo ảnh, thử thách nói, nhập tài khoản hàng loạt, gửi phản hồi; chấm nghe bằng đáp án chuẩn; đánh giá nói dựa trên transcript, shadowing so khớp từ, không chấm phát âm; AI feedback thật tắt mặc định; chưa chọn nhà cung cấp STT/AI (dùng mock); iOS không phải mục tiêu build bắt buộc trên Windows.
- Chưa quyết định: cho phép ô "Đã chốt" của PRD; nhà cung cấp STT/AI; số lượng và nguồn nội dung demo (đề xuất 3 chủ đề × 3 bài trong `IMPLEMENTATION_PLAN.md` §6, chờ duyệt).
Sau khi chủ dự án xác nhận các mục ở phần 19, cập nhật trạng thái thành
"Đã chốt" và dùng làm cơ sở xây dựng `ARCHITECTURE.md`, `DATABASE.md`,
`API.md`, `UI_UX.md` và `IMPLEMENTATION_PLAN.md`.
