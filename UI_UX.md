# UI_UX.md — Đặc tả trải nghiệm và giao diện

> **Sản phẩm:** Hệ thống giao tiếp tiếng Anh cơ bản cho sinh viên Kiến trúc  
> **Nền tảng:** Ứng dụng mobile Flutter cho sinh viên; website quản trị React cho admin  
> **Tài liệu liên quan:** `PRD_v1.2.md`, `DESIGN_SYSTEM.md`  
> **Trạng thái:** Đặc tả UX/UI cho MVP; các tính năng ghi rõ “Giai đoạn sau” không được tự động triển khai trong MVP.

---

## 1. Mục tiêu tài liệu

Tài liệu này mô tả cấu trúc màn hình, điều hướng, luồng tương tác, trạng thái giao diện và nguyên tắc trải nghiệm để AI Agent có thể triển khai giao diện nhất quán mà không tự ý phát minh thêm chức năng.

### 1.1. Mục tiêu trải nghiệm

1. Giúp sinh viên bắt đầu học nhanh, không phải suy nghĩ quá nhiều nên bấm vào đâu.
2. Làm cho việc luyện nghe–nói có cảm giác nhẹ nhàng, tích cực, hiện đại và thú vị; tránh cảm giác như đang làm một hệ thống quản lý khô khan.
3. Giúp sinh viên nhìn thấy tiến độ thực tế, hiểu lỗi của mình và biết bước tiếp theo nên làm gì.
4. Tạo lý do tích cực để quay lại học thường xuyên thông qua mục tiêu nhỏ, chuỗi ngày học, phần thưởng có ý nghĩa và nội dung phù hợp.
5. Giữ khả năng đọc, tập trung và khả năng sử dụng tốt trên điện thoại; màu sắc/hoạt ảnh không được làm cản trở việc học.
6. Giữ website quản trị hiệu quả, rõ ràng và tiết chế hơn ứng dụng sinh viên.

### 1.2. Nguyên tắc sản phẩm không được phá vỡ

- PRD là nguồn yêu cầu sản phẩm chính; file này chi tiết hóa UX/UI, không mở rộng phạm vi sản phẩm.
- `DESIGN_SYSTEM.md` là nguồn chuẩn về màu sắc, typography, spacing, radius, component và motion. Không tự tạo bảng màu riêng cho từng màn hình.
- App sinh viên là ưu tiên UX chính; website admin là công cụ quản lý nội dung và tài khoản.
- MVP không có đăng ký công khai. Tài khoản do admin cấp.
- Không đưa tính năng chưa có backend hoặc dữ liệu thật vào giao diện như thể đã hoạt động.
- Không hiển thị số liệu học tập giả, AI feedback giả hoặc tiến độ được hard-code trong bản trình diễn.
- Tính năng chưa nằm trong MVP phải được ẩn khỏi điều hướng chính hoặc đánh dấu rõ là chưa khả dụng; ưu tiên không hiển thị.
- Không dùng thiết kế gây áp lực, xấu hổ hoặc cố tình tạo lo lắng để giữ người dùng ở lại.

---

## 2. Người dùng và nhu cầu chính

### 2.1. Sinh viên — người dùng chính của mobile app

**Nhu cầu:**
- Đăng nhập đơn giản bằng tài khoản đã được cấp.
- Biết bắt đầu từ đâu và chọn được bài phù hợp với trình độ.
- Luyện nghe/nói theo tình huống gần với đời sống đại học và ngành Kiến trúc.
- Nhận phản hồi rõ ràng, không phán xét; hiểu điểm tốt, lỗi cần sửa và cách luyện tiếp.
- Xem lịch sử, tiến độ và nội dung đã lưu để ôn lại.
- Cảm thấy mỗi phiên học ngắn đều có ích, dễ quay lại vào ngày tiếp theo.

**Bối cảnh sử dụng:** Có thể học trong khoảng thời gian ngắn giữa các buổi học hoặc khi rảnh. Giao diện phải hỗ trợ phiên luyện ngắn, lưu kết quả sau khi hoàn thành và không yêu cầu nhiều thao tác không cần thiết.

### 2.2. Admin — người dùng website quản trị

**Nhu cầu:**
- Quản lý tài khoản và vai trò an toàn.
- Tạo, chỉnh sửa, xem trước và công bố chủ đề/bài học/bài tập.
- Nhận biết rõ nội dung nào là nháp, đã công bố hoặc đã ẩn.
- Sửa lỗi dữ liệu nhanh và tránh công bố bài thiếu thông tin hoặc đáp án.

### 2.3. Giảng viên

Vai trò `lecturer` **hoãn** (quyết định chủ dự án 2026-10-15): MVP chỉ có `student` và `admin`, admin không tạo tài khoản giảng viên và không có màn hình/nút nào cho giảng viên.

---

## 3. Định hướng hình ảnh và cảm xúc

### 3.1. Tính cách giao diện app sinh viên

- **Tươi sáng, bắt mắt:** nền sáng, các điểm màu rõ ràng, không dùng màu bão hòa cho toàn bộ màn hình.
- **Dễ thương vừa phải:** icon/illustration thân thiện, có thể có mascot đồng hành; không tạo cảm giác app dành cho trẻ nhỏ.
- **Sáng tạo kiểu sinh viên Kiến trúc:** có thể dùng hình khối, giấy note, lưới bố cục, bản phác thảo hoặc vật dụng học tập làm chi tiết trang trí nhỏ.
- **Tích cực và khích lệ:** lời nhắn cụ thể, ngắn gọn; sai là cơ hội sửa, không phải thất bại.
- **Học thuật vừa đủ:** nội dung tiếng Anh, transcript, hướng dẫn và phản hồi vẫn rõ ràng, có thứ bậc.

### 3.2. Dùng màu và trang trí

- Tham chiếu token trong `DESIGN_SYSTEM.md`. **Bảng màu Candy Pop × Creative Studio chưa được chủ dự án duyệt** (quyết định 2026-10-15): chỉ dùng làm bản nháp để dựng prototype, không coi là chính thức cho đến khi được xác nhận; không áp dụng đại trà hoặc chốt giao diện cuối trước đó.
- Mỗi màn hình có một CTA chính rõ ràng; tránh nhiều nút cùng độ nổi bật.
- Màu nhấn được dùng để dẫn hướng và phản hồi, không rải đều vào mọi thành phần.
- Illustration/mascot phù hợp cho trang chủ, trạng thái trống, hoàn thành bài hoặc lời động viên. Hạn chế ở màn hình làm bài để không gây xao nhãng.
- Không sử dụng emoji thay thế tùy tiện cho icon hệ thống. Emoji có thể xuất hiện trong microcopy nếu phù hợp, nhưng phải tiết chế và nhất quán.
- Không tự thêm animation nặng, hiệu ứng parallax, nền chuyển động hoặc thư viện UI lớn nếu không cần thiết.

### 3.3. Tính hấp dẫn và giữ chân người học — nguyên tắc bắt buộc

Mục tiêu là khiến sinh viên **muốn quay lại vì thấy mình tiến bộ**, không phải vì bị gây áp lực.

- Mỗi lần mở trang chủ, thể hiện một hành động tiếp theo hợp lý: tiếp tục bài đang học, hoàn thành mục tiêu nhỏ hoặc thử bài được đề xuất.
- Ưu tiên mục tiêu ngắn và khả thi, ví dụ “Hoàn thành 1 bài luyện hôm nay” thay vì mục tiêu lớn, mơ hồ.
- Sau khi hoàn thành bài, luôn cho thấy kết quả, một điều đã làm tốt và một bước tiếp theo rõ ràng.
- Thể hiện streak, XP và huy hiệu nếu dữ liệu thực có sẵn; không tạo số liệu giả để làm giao diện có vẻ sinh động.
- Phần thưởng nên gắn với hành vi học hữu ích: hoàn thành bài, luyện lại lỗi, lưu câu cần ôn hoặc duy trì thói quen. Không thưởng chỉ vì bấm nhanh hay mở app.
- Nếu sinh viên bỏ lỡ một ngày, không dùng ngôn ngữ trách móc, màu đỏ cảnh báo hoặc thông báo gây tội lỗi. Có thể dùng lời mời nhẹ nhàng bắt đầu lại.
- Cá nhân hóa đề xuất theo kết quả thật. Nếu dữ liệu chưa đủ, nói rõ đây là bài gợi ý để bắt đầu, không giả vờ đã hiểu trình độ người học.
- Không dùng thông báo liên tục, countdown giả, khan hiếm giả hoặc cơ chế gây nghiện.
- Không chặn người dùng bằng màn hình phần thưởng dài; hoạt ảnh ngắn và luôn có nút tiếp tục.

---

## 4. Kiến trúc thông tin và điều hướng

### 4.1. Điều hướng mobile app

Dùng thanh điều hướng dưới cùng với tối đa 4 mục chính trong MVP:

1. **Trang chủ** — mục tiêu hôm nay, tiếp tục học, đề xuất tiếp theo.
2. **Học tập** — danh sách chủ đề và nhóm bài luyện.
3. **Tiến độ** — lịch sử và kết quả học tập.
4. **Cá nhân** — hồ sơ, sổ câu nói đã lưu, cài đặt và đăng xuất.

Quy tắc:
- Đăng nhập là màn hình ngoài vùng điều hướng đã xác thực.
- Không đặt mọi dạng bài thành tab ngang hàng. Bên trong “Học tập”, nhóm các dạng bài theo mục tiêu và tình huống.
- “Sổ câu nói” là tiện ích có thể truy cập từ màn hình kết quả và khu vực Cá nhân; không cần thêm tab chính riêng trong MVP.
- Không tạo mục “Cộng đồng”, “Giảng viên”, “Chat”, “Hands-free” hoặc “Bảo vệ đồ án” trong điều hướng MVP nếu chưa triển khai.
- Giữ vị trí điều hướng nhất quán; chỉ đánh dấu tab đang chọn bằng màu, icon và/hoặc nhãn, không chỉ dùng màu.

### 4.2. Điều hướng website admin

Thanh bên trái trên desktop/laptop:

1. **Tổng quan** — số liệu tóm tắt thực có và lối tắt quản trị.
2. **Tài khoản** — danh sách, tạo/nhập, vai trò và trạng thái tài khoản.
3. **Chủ đề học** — danh sách, tạo, sửa, ẩn/công bố chủ đề.
4. **Bài học & bài tập** — quản lý nội dung, câu hỏi, đáp án và tài nguyên.
5. **Cài đặt tài khoản** — thông tin admin và đăng xuất.

Không hiển thị mục không hoạt động chỉ để lấp đầy sidebar. Có thể bổ sung thống kê nâng cao hoặc quản lý phản hồi nếu được duyệt phạm vi và triển khai thật.

---

## 5. Danh sách màn hình mobile app

| ID | Màn hình | Ưu tiên | Mục đích |
|---|---|---|---|
| M01 | Đăng nhập | P0 | Truy cập bằng tài khoản do admin cấp |
| M02 | Thiết lập lần đầu / đánh giá đầu vào | **Hoãn (ngoài MVP)** | MVP bỏ qua màn này; sinh viên bắt đầu ở mức cơ bản |
| M03 | Trang chủ học tập | P0 | Dẫn người học đến hành động tiếp theo |
| M04 | Danh sách chủ đề | P0 | Tìm nội dung theo tình huống, kỹ năng, mức độ |
| M05 | Chi tiết chủ đề | P0 | Hiểu mục tiêu, từ vựng/câu mẫu và bài có sẵn |
| M06 | Chọn phương pháp luyện | P0 | Chọn dạng bài phù hợp trong phạm vi được hỗ trợ |
| M07 | Luyện nghe | P0 | Phát audio, trả lời và nộp bài |
| M08 | Luyện nói — hướng dẫn/chuẩn bị | P0 | Hiểu yêu cầu và chuẩn bị trước khi ghi âm |
| M09 | Luyện nói — ghi âm | P0 | Xin quyền micro, ghi, nghe lại/gửi bài |
| M10 | Đang xử lý bài nói | P0 | Thể hiện trạng thái STT/AI đang xử lý |
| M11 | Kết quả và phản hồi | P0 | Hiển thị kết quả, phản hồi và bước tiếp theo |
| M12 | Tiến độ | P0 | Xem tổng quan kết quả gần đây và hoạt động |
| M13 | Lịch sử luyện tập | P0 | Xem lại các lần luyện |
| M14 | Chi tiết lần luyện | P1 | Xem lại kết quả, transcript và phản hồi đã lưu nếu có |
| M15 | Sổ câu nói cá nhân | **Hoãn (ngoài MVP)** | Không dựng trong MVP |
| M16 | Hồ sơ và cài đặt | P0 | Xem hồ sơ, đổi mật khẩu (bắt buộc ở lần đăng nhập đầu), đăng xuất |
| M17 | Gửi phản hồi | **Hoãn (ngoài MVP)** | Không dựng trong MVP |
| M18 | Trạng thái lỗi/mất mạng | P0 | Giúp người dùng hiểu vấn đề và phục hồi |

P0/P1/P2 ở đây là thứ tự ưu tiên UI; phạm vi tính năng cuối cùng phải tuân theo PRD và thời gian dự án. Không vì có màn hình trong bảng mà mặc định phải xây toàn bộ nếu tính năng tương ứng bị hoãn.

---

## 6. Đặc tả các màn hình sinh viên

### M01. Đăng nhập

**Mục tiêu:** Cho sinh viên truy cập nhanh bằng tài khoản đã được cấp.

**Thành phần:**
- Logo/tên hệ thống và lời chào ngắn.
- Email/tên đăng nhập theo cơ chế backend thực tế.
- Mật khẩu và nút hiện/ẩn mật khẩu.
- Nút chính “Đăng nhập”.
- Liên kết “Quên mật khẩu?” chỉ hiển thị nếu có luồng khôi phục thật; nếu chưa có, không tạo liên kết giả.
- Thông tin hỗ trợ tối thiểu, ví dụ liên hệ quản trị viên/trường hợp chưa được cấp tài khoản.

**Không có:** nút đăng ký, đăng nhập Google hoặc SSO nếu chưa được triển khai.

**Trạng thái:** mặc định, đang gửi, sai thông tin, tài khoản bị vô hiệu hóa, mất mạng/lỗi máy chủ.

**Hành vi:**
- Disable nút khi đang gửi để tránh gửi lặp.
- Lỗi hiển thị rõ nhưng không tiết lộ tài khoản có tồn tại hay chi tiết nhạy cảm không cần thiết.
- Không xóa email đã nhập khi đăng nhập thất bại; giữ mật khẩu theo chính sách bảo mật an toàn.
- Khi đăng nhập thành công, điều hướng theo vai trò; app sinh viên không được hiển thị khu vực admin.

### M02. Thiết lập lần đầu / đánh giá đầu vào

**Mục tiêu:** Giảm bối rối khi bắt đầu và giúp chọn mức bài phù hợp.

**Thiết kế đề xuất:**
- Giải thích ngắn: bài đánh giá nhằm gợi ý điểm bắt đầu, không phải kỳ thi hoặc chứng chỉ trình độ.
- Hiển thị thời lượng ước tính chỉ khi đã biết/được cấu hình.
- CTA “Bắt đầu đánh giá” và lựa chọn “Bắt đầu từ cơ bản” nếu cho phép bỏ qua.
- Nếu bài đánh giá đầu vào chưa được triển khai hoặc bị tắt, không dựng luồng giả; chuyển thẳng đến chủ đề/bài cơ bản.

**Kết quả:** gợi ý mức bắt đầu và chủ đề đầu tiên; tránh gắn nhãn tiêu cực như “kém/yếu”. Dùng các mô tả trung tính như “Nên bắt đầu với bài cơ bản”.

### M03. Trang chủ học tập

**Mục tiêu:** Trong vài giây, sinh viên hiểu mình nên làm gì tiếp theo.

**Thứ tự nội dung đề xuất:**
1. Lời chào ngắn theo thời điểm hoặc tên hiển thị nếu có dữ liệu.
2. **Thẻ hành động chính**: “Tiếp tục học” nếu có phiên/bài đang dang dở; nếu không, “Bắt đầu bài hôm nay”.
3. **Hoạt động hôm nay**: số bài đã hoàn thành hôm nay tính từ dữ liệu thật; MVP không có mục tiêu hàng ngày cấu hình được, không streak/XP/huy hiệu (quyết định 2026-10-15).
4. **Bài gợi ý tiếp theo**: một bài nổi bật, kèm lý do ngắn và trung thực, ví dụ “Luyện thêm nghe chi tiết vì kết quả gần đây còn chưa ổn định” chỉ khi dữ liệu hỗ trợ nhận định này.
5. **Lối tắt học tập**: Luyện nghe, Luyện nói, Chủ đề.
6. **Tiến độ gần đây**: một chỉ số đơn giản hoặc lời mời xem tiến độ; tránh dashboard nhiều biểu đồ.
7. Streak/XP/huy hiệu: **không triển khai trong MVP**.

**Không nên:**
- Hiển thị 10–15 thẻ ngang hàng.
- Đưa toàn bộ lịch sử lên trang chủ.
- Dùng quá nhiều banner, popup, carousel tự chạy.
- Tạo streak/XP giả để làm đẹp prototype.

**Trạng thái mới:** nếu chưa có lịch sử, dùng lời mời thân thiện: “Bắt đầu với một bài ngắn để tìm nhịp học của bạn” và CTA rõ ràng.

### M04. Danh sách chủ đề

**Mục tiêu:** Tìm bài phù hợp mà không phải duyệt danh sách dài khó hiểu.

**Nội dung:**
- Tiêu đề “Chủ đề học”.
- Tìm kiếm nếu số lượng chủ đề đủ lớn để cần tìm kiếm.
- Bộ lọc/chip theo nhóm tình huống, kỹ năng và độ khó nếu backend có dữ liệu tương ứng.
- Card chủ đề gồm tên, mô tả ngắn, kỹ năng, độ khó và số bài nếu có dữ liệu thật.
- Nhóm nội dung có thể gồm giao tiếp đời sống đại học và tình huống liên quan Kiến trúc, không biến tất cả nội dung thành thuật ngữ chuyên ngành khó.

**Hành vi:**
- Chạm card mở chi tiết chủ đề.
- Bộ lọc có trạng thái đang chọn và nút xóa bộ lọc khi cần.
- Không hiển thị chip cho bộ lọc chưa được hỗ trợ.
- Chủ đề chưa có bài công bố không xuất hiện với sinh viên.

### M05. Chi tiết chủ đề

**Mục tiêu:** Giúp sinh viên biết mình sẽ học gì và chọn một bài luyện.

**Thành phần:**
- Tên chủ đề, mô tả ngắn và mục tiêu học tập.
- Từ vựng/câu mẫu quan trọng nếu nội dung đã có.
- Các bài luyện khả dụng, hiển thị dạng bài, kỹ năng và độ khó.
- Nút chính “Bắt đầu luyện” hoặc “Tiếp tục luyện”.
- Có thể hiển thị tiến độ chủ đề nếu đã có dữ liệu đủ tin cậy.

**Không nên:** đưa toàn bộ nội dung bài, nhiều chỉ số hoặc giải thích dài vào màn hình này. Ưu tiên chọn bài trước, chi tiết nằm trong màn hình luyện.

### M06. Chọn phương pháp luyện

**Mục tiêu:** Cho người học hiểu các cách luyện đang có, không khiến mọi tính năng có vẻ phức tạp.

**Nhóm phương pháp trong MVP (3 loại bài, quyết định 2026-10-15):**
- **Luyện nghe:** `listening_mcq` (nghe chọn đáp án); `listening_fill_blank` (nghe điền từ).
- **Luyện nói theo mẫu:** `speaking_shadowing` (nghe mẫu, nhại lại, ghi âm; kết quả là mức khớp từ với câu mẫu, không phải điểm phát âm).
- Hội thoại theo vai, nói theo ảnh, thử thách nói có thời lượng: **hoãn**, không hiển thị card.

Chỉ hiển thị phương pháp đã được triển khai và có nội dung công bố. Nếu thời gian đồ án buộc thu hẹp MVP, ẩn phương pháp chưa hoàn thành thay vì tạo card “Sắp ra mắt” hàng loạt.

Mỗi card nên có tên dễ hiểu, mô tả một câu và thời lượng ước tính nếu có cơ sở. Không bắt người mới chọn từ các thuật ngữ chuyên môn mà không giải thích.

### M07. Luyện nghe

**Mục tiêu:** Tập trung vào audio và câu hỏi.

**Bố cục:**
- Tiến trình câu hỏi, ví dụ “Câu 2/5”.
- Hướng dẫn ngắn.
- Điều khiển audio lớn, rõ ràng: phát/tạm dừng, phát lại nếu cho phép.
- Nội dung câu hỏi và các lựa chọn hoặc trường điền từ.
- Nút “Kiểm tra đáp án”/“Câu tiếp theo” theo đúng logic bài.
- Có thể hiển thị tiến độ hoàn thành ở đầu hoặc cuối màn hình.

**Quy tắc tương tác:**
- Không tự phát audio khi mở màn hình nếu có thể gây bất ngờ; người học chủ động phát.
- Trạng thái audio đang phát/tạm dừng phải dễ nhận biết.
- Khi chuyển câu, bảo toàn câu trả lời hiện tại theo logic bài.
- Không hiển thị đáp án đúng trước khi nộp nếu làm lộ đáp án.
- Kết quả câu nghe phải dựa vào đáp án chuẩn được lưu, không do AI tự đoán.
- Nếu audio không tải được, hiển thị lỗi tại khu vực audio cùng nút thử lại; không làm trắng toàn màn hình.
- Nếu rời bài giữa chừng, cảnh báo mất tiến trình chỉ khi dữ liệu chưa được lưu và có khả năng mất thật.

**Sau khi nộp:** hiển thị đúng/sai, đáp án/giải thích khi có, tổng kết cuối bài và CTA luyện tiếp. Không chỉ dùng màu xanh/đỏ; kèm icon/nhãn.

### M08–M10. Luyện nói: chuẩn bị, ghi âm và xử lý

**Mục tiêu:** Giúp sinh viên tự tin nói, hiểu rõ cách gửi bài và không lo lắng khi hệ thống đang xử lý.

**M08 — Chuẩn bị:**
- Hiển thị tình huống, câu hỏi/nhiệm vụ và thời lượng nếu có.
- Với shadowing: trình bày ba bước theo thứ tự, không dồn tất cả chỉ dẫn vào một đoạn dài.
- Với role-play có kịch bản: nêu vai của người học và mục tiêu lượt nói.
- Với mô tả ảnh: ảnh rõ, có quyền sử dụng, không bị phủ bởi UI.
- CTA “Bắt đầu ghi âm”.

**M09 — Ghi âm:**
- Xin quyền microphone khi người dùng bắt đầu tác vụ cần ghi âm; giải thích ngắn gọn lý do.
- Hiển thị trạng thái sẵn sàng/đang ghi/đã ghi xong, bộ đếm thời gian nếu phù hợp và nút dừng rõ ràng.
- Cung cấp nghe lại hoặc ghi lại nếu khả thi.
- Nút chính “Gửi để nhận phản hồi”; khi gửi, disable để tránh gửi lặp.
- Nếu quyền micro bị từ chối, hướng dẫn bật lại quyền hoặc quay về; không đổ lỗi cho người dùng.
- Không yêu cầu gửi âm thanh lên dịch vụ nếu người dùng chưa thực hiện hành động gửi.

**M10 — Đang xử lý:**
- Thông báo rõ “Đang chuyển lời nói thành văn bản…” hoặc “Đang tạo phản hồi…”, tùy trạng thái thật của backend.
- Nếu có nhiều bước, chỉ hiển thị tiến trình từng bước khi backend/ứng dụng thực sự biết trạng thái đó; không tạo phần trăm giả.
- Có phương án xử lý chờ lâu hoặc thất bại: thử lại khi phù hợp, quay về hoặc giữ kết quả ghi âm nếu còn khả năng.
- Không yêu cầu người dùng ghi âm lại khi dữ liệu đã được lưu và có thể gửi lại.

### M11. Kết quả và phản hồi

**Mục tiêu:** Biến kết quả thành một bước học tiếp theo cụ thể.

**Thứ tự nội dung:**
1. Trạng thái hoàn thành và tổng kết ngắn.
2. Kết quả định lượng nếu có cơ sở; giải thích cách hiểu điểm số.
3. Điểm làm tốt — cụ thể, dựa trên dữ liệu có thật.
4. Một hoặc hai điểm cần cải thiện ưu tiên, không dồn danh sách lỗi quá dài.
5. Bản chép lời cho bài nói nếu STT có kết quả; phân biệt rõ transcript với phản hồi AI.
6. Câu/cụm từ gợi ý hoặc ví dụ sửa nếu dịch vụ trả về dữ liệu hợp lệ.
7. CTA chính “Luyện bài tiếp theo” hoặc “Luyện lại phần này”.
8. CTA phụ “Lưu câu để ôn” nếu tính năng sổ câu nói khả dụng; “Xem tiến độ” nếu cần.

**Quy tắc phản hồi:**
- Giọng điệu khích lệ, tôn trọng, không chê bai.
- Chỉ nói về lỗi mà kết quả thực tế hỗ trợ; không bịa lỗi.
- Không khẳng định đánh giá chính xác phát âm/âm vị nếu hệ thống chỉ có transcript hoặc phân tích tổng quát.
- Nếu AI không khả dụng, vẫn hiển thị trạng thái thật và giữ dữ liệu đã có; không tạo phản hồi giả để lấp chỗ trống.
- Tránh hiển thị điểm số như đánh giá toàn diện trình độ tiếng Anh.

**Microcopy tham khảo:**
- Tốt: “Bạn đã truyền đạt được ý chính. Hãy thử thêm một câu mô tả chi tiết.”
- Tốt: “Bạn có thể luyện lại câu này để nói trôi chảy hơn.”
- Tránh: “Bạn nói sai quá nhiều”, “Bạn thất bại”, “Bạn đã mất chuỗi học vì lười”.

### M12. Tiến độ

**Mục tiêu:** Giúp sinh viên nhận ra quá trình luyện tập mà không gây hiểu nhầm.

**Nội dung:**
- Tổng số bài/lần luyện đã hoàn thành.
- Kết quả gần đây hoặc theo chủ đề/kỹ năng nếu có dữ liệu.
- Hoạt động theo thời gian ở mức đơn giản.
- Lối tắt đến lịch sử và bài gợi ý tiếp theo.
- Streak/huy hiệu nếu hệ thống thực sự lưu và tính được.

**Quy tắc:**
- Khi dữ liệu còn ít, ưu tiên lời giải thích và một số tổng quan đơn giản thay vì biểu đồ phức tạp.
- Không so sánh sinh viên với người khác trong MVP.
- Không tuyên bố đạt CEFR hoặc trình độ chuẩn hóa từ bài test ngắn không được kiểm chứng.
- Mọi chỉ số phải có ý nghĩa rõ ràng; không dùng biểu đồ chỉ để trang trí.

### M13–M14. Lịch sử và chi tiết lần luyện

- Danh sách theo thời gian, bài/chủ đề, kỹ năng và kết quả nếu có.
- Có trạng thái tải, danh sách rỗng và lỗi tải.
- Chạm một mục mở chi tiết lần luyện nếu backend lưu đủ dữ liệu.
- Không hiển thị transcript/ghi âm nếu dữ liệu đó không được lưu hoặc không có quyền truy cập.
- Phân trang hoặc tải thêm nếu lịch sử dài; tránh tải toàn bộ dữ liệu không cần thiết.
- Sinh viên chỉ được xem lịch sử của chính mình.
- **Xóa lịch sử luyện tập (quyết định 2026-10-15):** Sinh viên có thể chủ động xóa một lần làm bài hoặc xóa toàn bộ lịch sử làm bài. Mọi thao tác xóa phải có dialog xác nhận rõ ràng để tránh bấm nhầm. Sau khi xóa thành công, danh sách lịch sử và các chỉ số trên màn hình Tiến độ (M12) tự động cập nhật lại. Không tự động xóa theo thời hạn trong MVP.


### M15. Sổ câu nói cá nhân

- Danh sách câu/cụm từ người dùng đã lưu.
- Hiển thị câu tiếng Anh, nghĩa/ghi chú nếu có trong dữ liệu, chủ đề nguồn và ngày lưu nếu có.
- Cho phép bỏ lưu và xác nhận nhẹ nếu hành động có thể làm mất ghi chú.
- Nút nghe mẫu chỉ xuất hiện nếu có audio/TTS thực sự.
- Trạng thái rỗng nên gợi ý lưu câu từ màn hình kết quả, không chỉ nói “Chưa có dữ liệu”.
- Tính năng này có thể là P1; nếu chưa triển khai, không hiển thị mục điều hướng giả.

### M16. Hồ sơ và cài đặt

- Thông tin cơ bản đã được hệ thống cung cấp.
- Chỉ cho sửa trường nào backend hỗ trợ.
- Không cho người dùng sửa vai trò hoặc trạng thái tài khoản.
- Có hành động đăng xuất rõ ràng.
- Các cài đặt chưa triển khai (đổi mật khẩu, thông báo, tùy chỉnh mục tiêu…) không được trình bày như tính năng hoạt động.

### M17. Gửi phản hồi — nếu được đưa vào MVP

- Cho chọn loại góp ý nếu có các nhóm phù hợp.
- Ô nội dung có giới hạn và hướng dẫn rõ.
- Có trạng thái đang gửi, gửi thành công và lỗi.
- Không hứa thời gian xử lý nếu không có quy trình thực tế.

---

## 7. Website quản trị React

### 7.1. Khung giao diện chung

- Layout desktop-first, phù hợp laptop; sidebar trái, header ngắn, vùng nội dung chính.
- Responsive ở mức đủ dùng trên màn hình nhỏ; không cố ép bảng dữ liệu nhiều cột vào mobile.
- Dùng token chung trong `DESIGN_SYSTEM.md`, nhưng mật độ thông tin cao hơn app sinh viên.
- Giảm mascot, sticker và animation; ưu tiên rõ ràng, tốc độ thao tác và an toàn dữ liệu.
- Các trang cần có tiêu đề, mô tả ngắn khi cần, CTA chính và trạng thái tải/lỗi/rỗng.

### 7.2. A01. Đăng nhập admin

- Email/tên đăng nhập và mật khẩu theo backend thực tế.
- Không có đăng ký công khai.
- Lỗi xác thực hiển thị an toàn; không tiết lộ chi tiết tài khoản nhạy cảm.
- Chỉ admin được điều hướng vào khu vực quản trị; backend vẫn phải xác minh quyền ở mỗi API.

### 7.3. A02. Tổng quan

- Chỉ hiển thị các số liệu thực tế có API và ý nghĩa rõ ràng, ví dụ số tài khoản đang hoạt động hoặc số chủ đề/bài học đã công bố.
- Nếu số liệu chưa có API, bỏ card đó; không hiển thị số giả.
- Có lối tắt đến “Tạo tài khoản”, “Tạo chủ đề” hoặc “Tạo bài học” nếu các luồng tương ứng đã hoạt động.
- Không cần biểu đồ nâng cao trong MVP.

### 7.4. A03. Quản lý tài khoản

**Danh sách:**
- Bảng gồm các trường cần cho quản trị như tên/email, vai trò, trạng thái và thời điểm tạo nếu có.
- Tìm kiếm/lọc theo vai trò hoặc trạng thái nếu dữ liệu đủ lớn và API hỗ trợ.
- Có phân trang hoặc tải thêm khi cần.
- Trạng thái hiển thị bằng nhãn chữ và màu, không chỉ bằng màu.

**Tạo tài khoản:**
- Form với các trường bắt buộc, validation gần trường lỗi.
- Vai trò chọn từ tập hợp hợp lệ; không cho nhập vai trò tự do.
- Cảnh báo rõ nếu có mật khẩu tạm hoặc yêu cầu đổi mật khẩu ở lần đầu, tùy cơ chế backend.
- Không hiển thị mật khẩu rõ sau khi đóng form; không lưu mật khẩu trong log.

**Kích hoạt/vô hiệu hóa:**
- Hỏi xác nhận khi hành động ảnh hưởng quyền truy cập.
- Hiển thị trạng thái mới sau khi API xác nhận thành công.
- Nếu lỗi, giữ trạng thái hiện tại và thông báo có thể thử lại.

**Nhập danh sách:** chỉ hiển thị nếu chức năng nhập thực sự được triển khai; có hướng dẫn định dạng, xem trước lỗi và xác nhận trước khi ghi dữ liệu.

### 7.5. A04. Quản lý chủ đề

- Danh sách chủ đề có tên, mô tả ngắn, trạng thái và số bài liên quan nếu có dữ liệu.
- Tạo/sửa chủ đề bằng form rõ ràng, nhóm trường hợp lý.
- Trạng thái nội dung tối thiểu: nháp, đã công bố, ẩn/ngừng công bố hoặc trạng thái tương đương được thống nhất trong backend.
- Trước khi công bố, kiểm tra trường bắt buộc và cảnh báo nội dung chưa đủ điều kiện.
- Có thể xem trước cách chủ đề hiển thị trên app sinh viên nếu làm được mà không tạo thêm kiến trúc phức tạp.

### 7.6. A05. Quản lý bài học và bài tập

- Danh sách bài có chủ đề, loại bài, kỹ năng, mức độ và trạng thái nếu dữ liệu có sẵn.
- Form thay đổi theo loại bài, nhưng dùng lại cùng một ngôn ngữ thiết kế.
- Nhóm các trường theo nội dung, tài nguyên/audio, câu hỏi/nhiệm vụ, đáp án/tiêu chí đánh giá và trạng thái.
- Với bài nghe có đáp án chuẩn, yêu cầu đáp án trước khi công bố.
- Với bài nói, yêu cầu hướng dẫn và tiêu chí phù hợp; không bắt buộc có đáp án duy nhất nếu bản chất bài không có đáp án duy nhất.
- Hiển thị lỗi validation ngay gần trường cần sửa.
- Có lưu nháp và công bố nếu backend hỗ trợ.
- Không công bố nội dung do AI tạo mà chưa được rà soát.

### 7.7. Dialog, thông báo và thao tác nguy hiểm

- Dialog chỉ dùng cho xác nhận hoặc quyết định quan trọng, không lạm dụng.
- Xóa, khóa tài khoản hoặc thay đổi trạng thái có ảnh hưởng phải mô tả rõ tác động.
- Sau thao tác thành công, thông báo ngắn và cập nhật dữ liệu hiển thị.
- Không hiện toast thành công trước khi API trả về thành công.
- Khi lỗi, không xóa dữ liệu form người dùng đã nhập nếu có thể giữ lại an toàn.

---

## 8. Luồng người dùng quan trọng

### 8.1. Luồng đăng nhập và bắt đầu học

1. Mở app → màn hình đăng nhập.
2. Nhập thông tin → backend xác thực tài khoản, trạng thái và vai trò.
3. Nếu lần đầu và bài đánh giá đầu vào khả dụng: giới thiệu bài test hoặc cho bắt đầu cơ bản theo chính sách.
4. Nếu không có bài test: vào trang chủ với CTA bắt đầu bài cơ bản.
5. Chọn bài → hoàn thành → xem kết quả → nhận đề xuất tiếp theo.

### 8.2. Luồng luyện nghe

1. Trang chủ hoặc Học tập → chọn chủ đề/bài.
2. Xem hướng dẫn → phát audio.
3. Chọn đáp án/điền từ → kiểm tra/nộp.
4. Xem kết quả và giải thích.
5. Kết quả được lưu → xem CTA luyện tiếp hoặc tiến độ.

### 8.3. Luồng luyện nói

1. Chọn dạng bài và nhiệm vụ.
2. Đọc hướng dẫn → cấp quyền micro nếu cần.
3. Ghi âm → nghe lại/ghi lại nếu hỗ trợ → gửi.
4. Hiển thị trạng thái xử lý thật.
5. Nhận transcript/phản hồi nếu dịch vụ thành công.
6. Lưu kết quả và hiển thị bước tiếp theo.
7. Nếu STT/AI lỗi, giải thích rõ, giữ dữ liệu đã có và cung cấp hành động phục hồi phù hợp.

### 8.4. Luồng admin tạo và công bố bài

1. Đăng nhập admin.
2. Mở Chủ đề hoặc Bài học & bài tập.
3. Tạo/sửa nội dung.
4. Kiểm tra validation và xem trước nếu có.
5. Lưu nháp hoặc công bố.
6. Chỉ nội dung đã công bố và hợp lệ mới xuất hiện trên app sinh viên.

---

## 9. Quy chuẩn trạng thái giao diện

Mọi màn hình có gọi API hoặc tải dữ liệu cần xem xét các trạng thái sau; không chỉ thiết kế trạng thái thành công.

### 9.1. Loading

- Dùng spinner/skeleton ở đúng khu vực đang tải.
- Không khóa toàn bộ màn hình nếu chỉ một card hoặc danh sách đang tải.
- Với tác vụ dài như xử lý bài nói, giải thích tác vụ đang thực hiện.
- Không hiển thị phần trăm tiến độ nếu hệ thống không có số liệu thật.

### 9.2. Empty state

Mỗi danh sách cần có trạng thái rỗng với:
- Lời giải thích ngắn.
- Gợi ý hành động tiếp theo.
- CTA nếu có hành động hợp lý.

Ví dụ: lịch sử rỗng → “Hoàn thành bài luyện đầu tiên để theo dõi tiến độ của bạn” + CTA bắt đầu học.

### 9.3. Error state

- Mô tả dễ hiểu, không lộ stack trace, token, thông tin nội bộ hoặc thông tin nhạy cảm.
- Có hành động thử lại nếu hợp lý.
- Giữ nội dung người dùng đã nhập/ghi âm nếu có thể.
- Phân biệt lỗi mạng, dữ liệu không hợp lệ, hết phiên đăng nhập và lỗi dịch vụ bên ngoài khi UX có đủ thông tin.

### 9.4. Offline/mất mạng

- Thông báo kết nối bị gián đoạn.
- Không giả vờ thao tác đã lưu thành công.
- Nếu thao tác chưa được lưu, nói rõ và cho phép thử lại.
- Không cam kết chế độ offline đầy đủ vì sản phẩm không yêu cầu hoạt động ngoại tuyến hoàn toàn.

### 9.5. Success state

- Thông báo thành công ngắn gọn.
- Cập nhật dữ liệu sau khi backend xác nhận.
- Không yêu cầu người dùng đóng popup chỉ để tiếp tục một luồng học đơn giản.

### 9.6. Permission state

Đối với microphone:
- Trước khi xin quyền, giải thích ngắn vì sao cần.
- Nếu bị từ chối, chỉ dẫn cách bật lại hoặc quay về bài khác.
- Không lặp lại yêu cầu quyền liên tục khi người dùng đã từ chối.

---

## 10. Microcopy — giọng điệu nội dung

### 10.1. Giọng điệu

- Thân thiện, rõ ràng, tôn trọng sinh viên.
- Khích lệ bằng thông tin cụ thể, không khen chung chung quá mức.
- Ưu tiên câu ngắn và động từ rõ ràng.
- Dùng tiếng Việt cho hướng dẫn UI; nội dung tiếng Anh nằm trong bài học theo mục tiêu học tập.
- Tránh thuật ngữ kỹ thuật như STT, API hoặc model AI trong thông báo dành cho sinh viên nếu không cần thiết.

### 10.2. Ví dụ microcopy

| Tình huống | Nên dùng | Tránh dùng |
|---|---|---|
| Bắt đầu học | “Bắt đầu với một bài ngắn nhé” | “Bạn phải học ngay” |
| Trả lời sai | “Chưa đúng lần này. Hãy xem gợi ý rồi thử lại.” | “Sai rồi! Bạn không hiểu bài.” |
| Tiến bộ | “Bạn đã hoàn thành thêm 2 bài nghe tuần này.” | “Bạn giỏi hơn tất cả mọi người.” |
| AI chưa phản hồi | “Chưa thể tạo phản hồi lúc này. Bài ghi âm của bạn vẫn được giữ nếu đã lưu thành công.” | “AI đánh giá bạn kém.” |
| Bỏ lỡ streak | “Sẵn sàng bắt đầu lại với một bài ngắn?” | “Bạn đã phá hỏng chuỗi học của mình.” |
| Danh sách rỗng | “Các câu bạn lưu để ôn sẽ xuất hiện ở đây.” | “Không có dữ liệu.” |
| Mạng lỗi | “Kết nối bị gián đoạn. Hãy kiểm tra mạng rồi thử lại.” | “Lỗi hệ thống.” |

---

## 11. Accessibility và khả năng sử dụng

- Tuân thủ nguyên tắc trong `DESIGN_SYSTEM.md`, mục tiêu tương phản WCAG 2.2 AA.
- Không dùng màu sắc làm dấu hiệu duy nhất cho đúng/sai, trạng thái tài khoản hoặc tiến độ.
- Hỗ trợ cỡ chữ hệ thống và nội dung xuống dòng hợp lý trên mobile.
- Nút bấm đủ lớn, khoảng cách giữa các vùng chạm hợp lý.
- Trên website, có focus state rõ ràng và điều hướng bàn phím hợp lý.
- Các trường form có label và lỗi gắn với trường tương ứng.
- Icon chức năng cần có tooltip/accessible label khi không có nhãn chữ.
- Audio có điều khiển rõ; không tự phát âm thanh bất ngờ.
- Animation ngắn, không nhấp nháy và không chặn thao tác tiếp theo.
- Kiểm tra màn hình nhỏ, bàn phím mở, nội dung dài, tên chủ đề dài và trạng thái không có ảnh/audio.

---

## 12. Responsive và quy tắc nền tảng

### 12.1. Flutter mobile app

- Thiết kế mobile-first, ưu tiên thao tác một tay khi hợp lý.
- Tôn trọng safe area, bàn phím hệ thống và kích thước màn hình khác nhau.
- Không đặt CTA chính dưới vùng bị bàn phím che; form có thể cuộn.
- Không phụ thuộc hover để người dùng hiểu cách tương tác.
- Xin quyền micro đúng thời điểm và xử lý trạng thái quyền theo hệ điều hành.
- Có thể tái sử dụng quy tắc thiết kế, nhưng component phải theo cấu trúc Flutter hiện có.

### 12.2. React admin website

- Tối ưu laptop/desktop; ở màn hình hẹp, sidebar có thể thu gọn và bảng có thể chuyển thành bố cục dễ đọc.
- Không để form hoặc dialog vượt quá chiều cao màn hình mà không cuộn được.
- Bảng có tiêu đề cột rõ, căn chỉnh nhất quán và trạng thái rỗng/loading/error.
- Không tạo giao diện mobile admin đầy đủ nếu điều đó vượt phạm vi; vẫn phải tránh vỡ layout.
- Component dùng theo cấu trúc hiện có, không thêm thư viện UI mới khi chưa được phê duyệt.

---

## 13. Quy tắc dữ liệu và tính trung thực của UI

- UI chỉ hiển thị trường dữ liệu mà backend thực sự cung cấp.
- Nếu một giá trị chưa có, ẩn trường hoặc dùng trạng thái “Chưa có dữ liệu”; không tự bịa.
- Không dùng mock data trong môi trường production/demo cuối như thể là dữ liệu thật.
- Mock data trong môi trường phát triển phải được đánh dấu rõ và không lẫn với dữ liệu thực.
- Không hiển thị transcript, lịch sử hoặc thông tin cá nhân của người dùng khác.
- Nếu API trả về lỗi, UI không tự chuyển sang trạng thái thành công.
- Không hiển thị kết quả AI sai định dạng hoặc không đáng tin như phản hồi đã xác nhận.
- Mọi trạng thái “đã lưu”, “đã công bố”, “đã hoàn thành” phải dựa trên kết quả thao tác thật.

---

## 14. Phạm vi MVP và các mục không được tự ý thêm

### 14.1. Cần ưu tiên cho MVP

- Đăng nhập/đăng xuất theo tài khoản được cấp.
- Trang chủ học tập.
- Danh sách/chọn chủ đề và bài đã công bố.
- Luồng luyện nghe với chấm theo đáp án chuẩn.
- Luồng luyện nói theo các phương pháp được backend hỗ trợ; xử lý trạng thái micro, STT và AI.
- Màn hình kết quả/phản hồi.
- Lịch sử và tiến độ cơ bản.
- Hồ sơ/cài đặt cơ bản.
- Website admin quản lý tài khoản, chủ đề, bài học/bài tập.
- Loading, empty, error, success và xử lý lỗi dịch vụ.

### 14.2. Đã quyết định hoãn (2026-10-15)

- Đánh giá đầu vào (M02).
- Sổ câu nói cá nhân/TTS (M15).
- Gửi phản hồi người dùng (M17).
- Hội thoại theo vai, nói theo ảnh, thử thách nói có thời lượng.
- Streak, XP, huy hiệu, mục tiêu hàng ngày, thống kê nâng cao, bảng xếp hạng.
- Nhập tài khoản hàng loạt ở website admin.
- Xem trước nội dung admin trong giao diện app (chưa quyết định; mặc định không làm).


### 14.3. Giai đoạn sau — không tự triển khai trong MVP

- Cộng đồng bài viết/bình luận.
- Chức năng nghiệp vụ riêng cho giảng viên.
- Yêu cầu giảng viên góp ý và phản hồi.
- Hands-free voice mode, hội thoại mở tự do.
- Mô phỏng bảo vệ đồ án/phản biện thiết kế nâng cao.
- Ôn tập cách quãng tự động.
- Mini-test theo từng chủ đề.
- Push notification, leaderboard hoặc hệ thống gamification nâng cao nếu chưa được duyệt.

---

## 15. Tiêu chí nghiệm thu UI/UX

### 15.1. App sinh viên

- [ ] Sinh viên đăng nhập được bằng tài khoản hợp lệ được cấp; không có đăng ký công khai.
- [ ] Trang chủ có một hành động chính dễ hiểu và không quá tải thông tin.
- [ ] Có thể tìm/chọn chủ đề và mở bài đã công bố.
- [ ] Luồng luyện nghe thể hiện tiến trình câu hỏi, audio, đáp án và kết quả rõ ràng.
- [ ] Luồng luyện nói thể hiện trạng thái micro, ghi âm, xử lý và lỗi rõ ràng.
- [ ] Kết quả phân biệt rõ dữ liệu định lượng, transcript và nhận xét AI.
- [ ] Sau bài luyện có hành động tiếp theo hữu ích, không tạo ngõ cụt.
- [ ] Lịch sử/tiến độ phản ánh dữ liệu thật và chỉ hiển thị dữ liệu của người dùng hiện tại.
- [ ] Có trạng thái loading, empty, error, success và mất mạng phù hợp.
- [ ] Giao diện tươi sáng, dễ thương vừa phải, thống nhất với `DESIGN_SYSTEM.md`.
- [ ] Màu sắc/animation không cản trở đọc câu hỏi hoặc thao tác làm bài.
- [ ] Không có số liệu, phần thưởng, feedback AI hoặc nút bấm giả trong bản trình diễn cuối.

### 15.2. Website admin

- [ ] Admin có thể đăng nhập và truy cập các trang đúng vai trò.
- [ ] Có thể quản lý tài khoản, vai trò và trạng thái theo phạm vi backend.
- [ ] Có thể tạo/sửa chủ đề và bài học/bài tập được hỗ trợ.
- [ ] Validation hiển thị gần trường sai và không làm mất dữ liệu đã nhập khi lỗi có thể phục hồi.
- [ ] Nội dung nháp không xuất hiện trong app sinh viên.
- [ ] Trạng thái loading/error/empty/success được xử lý.
- [ ] Các thao tác nguy hiểm có xác nhận phù hợp.
- [ ] Không hiển thị dữ liệu giả như thống kê thật.

### 15.3. Chất lượng và tính nhất quán

- [ ] Token màu, chữ, spacing và radius được lấy từ `DESIGN_SYSTEM.md`.
- [ ] Không tự thêm thư viện UI hoặc đổi kiến trúc khi chưa được chấp thuận.
- [ ] Kiểm tra giao diện trên kích thước màn hình mục tiêu và trạng thái nội dung dài.
- [ ] Không có lỗi điều hướng, nút không hoạt động hoặc đường dẫn đến màn hình chưa triển khai.
- [ ] Có thể trình diễn trọn vẹn luồng: đăng nhập → chọn bài → luyện tập → kết quả → lịch sử/đề xuất tiếp theo.

---

## 16. Hướng dẫn dành cho AI Agent

Trước khi xây giao diện, agent phải đọc `PRD_v1.2.md` (dự thảo), `DESIGN_SYSTEM.md` và file này. Nếu tên file PRD trong repository khác, hãy tìm tài liệu PRD hiện có và xác nhận đó là phiên bản mới nhất thay vì tự tạo PRD thứ hai.

### 16.1. Quy trình triển khai đề xuất

1. Kiểm tra cấu trúc repository và xác định app Flutter, admin React và các component đã tồn tại.
2. Liệt kê các màn hình/luồng đang có và đối chiếu với tài liệu; không xóa hoặc viết lại cấu trúc dự án khi chưa cần.
3. Xây dựng token/theme dùng chung theo ý nghĩa trong `DESIGN_SYSTEM.md` cho từng nền tảng.
4. Xây dựng component cơ bản có thể tái sử dụng: button, input, card, badge, progress, empty state, loading, error state.
5. Triển khai từng luồng end-to-end theo ưu tiên MVP; kết nối dữ liệu/API thật khi endpoint sẵn sàng.
6. Kiểm thử trạng thái thành công và thất bại; không chỉ chụp màn hình trạng thái mặc định.
7. Kiểm tra giao diện ở kích thước nhỏ, nội dung dài, không có dữ liệu, mất mạng và quyền micro bị từ chối.
8. Cập nhật tài liệu khi có thay đổi được chủ dự án chấp thuận.

### 16.2. Ràng buộc

- Không tự ý thay đổi bảng màu, typography hoặc phong cách khỏi `DESIGN_SYSTEM.md`.
- Không thêm chức năng ngoài phạm vi MVP chỉ để làm giao diện trông đầy đủ.
- Không dùng dữ liệu hard-code để giả lập chức năng cốt lõi trong bản trình diễn cuối.
- Không tạo CTA, menu hoặc tab không có hành động thực.
- Không đặt API key hoặc secret trong app Flutter/React.
- Không khẳng định AI có khả năng đánh giá vượt quá dịch vụ được tích hợp.
- Không thêm thư viện mới, thay router hoặc thay cấu trúc thư mục lớn nếu không có lý do và chưa được chấp thuận.
- Nếu thiếu API hoặc trường dữ liệu, ghi rõ phần phụ thuộc và dùng trạng thái UI phù hợp; không bịa dữ liệu.
- Ưu tiên một luồng hoạt động hoàn chỉnh hơn nhiều màn hình đẹp nhưng không kết nối được.

### 16.3. Báo cáo sau mỗi phần việc

Agent cần nêu:
- Màn hình/luồng đã triển khai.
- Component/token dùng lại.
- API/dữ liệu thật đã kết nối và phần nào còn phụ thuộc.
- Trạng thái đã kiểm thử: thành công, loading, empty, lỗi.
- Những điểm chưa làm, giới hạn đã biết và đề xuất bước tiếp theo.

---

## 17. Quy tắc thay đổi

- Mọi thay đổi làm khác phạm vi PRD, chính sách tài khoản, dữ liệu cá nhân, quyền truy cập hoặc luồng học cốt lõi phải được chủ dự án duyệt.
- Khi thay đổi bảng màu hoặc token, cập nhật `DESIGN_SYSTEM.md` trước hoặc cùng lúc với giao diện.
- Khi thêm màn hình/tính năng, xác định rõ mục tiêu, người dùng, trạng thái, dữ liệu/API và tiêu chí nghiệm thu.
- Không triển khai tính năng giai đoạn sau chỉ vì có thể tạo mockup nhanh bằng AI.
