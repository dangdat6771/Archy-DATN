# AGENTS.md — Quy tắc làm việc cho AI Coding Agents

> **Dự án:** Xây dựng hệ thống giao tiếp tiếng Anh cơ bản cho sinh viên Kiến trúc  
> **Mục tiêu:** Hướng dẫn AI Agent phát triển MVP có thể chạy, kiểm thử, bảo trì và trình diễn; tránh tự mở rộng phạm vi hoặc làm hỏng phần đã hoạt động.  
> **Ngôn ngữ làm việc:** Trao đổi, kế hoạch và báo cáo bằng tiếng Việt; tên biến, hàm, API và mã nguồn dùng quy ước nhất quán của hệ sinh thái.

---

## 1. Thứ tự đọc và áp dụng tài liệu

Trước khi làm việc, hãy tìm và đọc các tài liệu hiện có trong repository theo thứ tự sau:

1. `AGENTS.md` — quy tắc làm việc, giới hạn an toàn và cách phối hợp.
2. `PRD_v1.2.md` (hoặc `PRD.md`) — yêu cầu sản phẩm, phạm vi MVP, vai trò, nghiệp vụ và tiêu chí nghiệm thu.
3. `ARCHITECTURE.md` — kiến trúc, ranh giới module, giao tiếp giữa các thành phần và quyết định kỹ thuật đã chốt.
4. `DATABASE.md` — mô hình dữ liệu, collection, trường, chỉ mục và quy tắc lưu trữ.
5. `API.md` — hợp đồng API, xác thực, request/response và mã lỗi.
6. `UI_UX.md` — điều hướng, màn hình, luồng tương tác và trạng thái UI.
7. `DESIGN_SYSTEM.md` — token và quy tắc thiết kế giao diện.
8. `IMPLEMENTATION_PLAN.md` — thứ tự triển khai, milestone và nhiệm vụ hiện tại.

Nếu một tài liệu chưa tồn tại, ghi nhận rõ tài liệu nào đang thiếu, tiếp tục dựa trên các tài liệu và mã nguồn hiện có, đồng thời tránh tự bịa các quyết định chưa được xác nhận. Nếu phần thiếu ảnh hưởng trực tiếp đến tính đúng đắn, bảo mật, dữ liệu, API hoặc phạm vi, hãy nêu giả định/blocker và hỏi chủ dự án trước khi đưa ra quyết định khó đảo ngược. Không tạo tài liệu trùng lặp chỉ vì tên file khác; hãy tìm file tương ứng và xác minh nội dung/phiên bản trước.

**Khi tài liệu mâu thuẫn:**
- Quy tắc an toàn và bảo mật trong `AGENTS.md` luôn phải được tuân thủ.
- Phạm vi sản phẩm được xác định bởi **PRD mới nhất đã được chủ dự án phê duyệt**. Các ví dụ hoặc danh sách tính năng ngoài MVP ở `AGENTS.md` chỉ là giới hạn mặc định; nếu khác với PRD, không tự ý loại bỏ hoặc triển khai tính năng. Hãy nêu rõ nội dung mâu thuẫn, tác động và hỏi chủ dự án để xác nhận.
- `ARCHITECTURE.md`, `DATABASE.md`, `API.md`, `UI_UX.md`, `DESIGN_SYSTEM.md` và `IMPLEMENTATION_PLAN.md` cung cấp quyết định chi tiết trong phạm vi tương ứng. Nếu chúng mâu thuẫn với nhau hoặc với PRD, không âm thầm chọn phương án ảnh hưởng nghiệp vụ, bảo mật, dữ liệu, API, thiết kế đã duyệt hoặc phạm vi; hãy nêu mâu thuẫn và hỏi chủ dự án.
- Nếu chỉ là khác biệt trình bày nhỏ, giữ nguyên hành vi và kiến trúc hiện có.
- Sau khi được duyệt, cập nhật tài liệu liên quan trước hoặc cùng lúc với mã nguồn.

## 2. Bối cảnh sản phẩm và ranh giới MVP

Sản phẩm tập trung vào **luyện giao tiếp tiếng Anh cơ bản, đặc biệt là nghe và nói, cho sinh viên Kiến trúc**.

Các thành phần định hướng:
- **Mobile app sinh viên:** Flutter.
- **Website quản trị:** React + Vite.
- **Backend API:** Node.js + Express.
- **Cơ sở dữ liệu:** MongoDB.
- **Dịch vụ AI/STT:** gọi từ backend; nhà cung cấp phải được chọn theo khả năng, điều khoản, giới hạn miễn phí và chi phí thực tế.

MVP ưu tiên các luồng hoàn chỉnh:
1. Admin được xác thực quản lý tài khoản và vai trò.
2. Admin tạo/sửa/ẩn/công bố chủ đề, bài học, bài tập và đáp án.
3. Sinh viên đăng nhập bằng tài khoản đã được cấp; không có đăng ký công khai.
4. Sinh viên xem nội dung đã công bố và thực hiện bài luyện nghe.
5. Sinh viên ghi âm/gửi bài nói, nhận transcript/phản hồi trong giới hạn dịch vụ được tích hợp.
6. Kết quả và lịch sử luyện tập được lưu; sinh viên xem tiến độ cơ bản.
7. Hệ thống đề xuất bài tiếp theo bằng quy tắc rõ ràng dựa trên dữ liệu thực.
8. Các luồng có trạng thái loading, empty, error và phục hồi phù hợp.

Các phương pháp nội dung được liệt kê trong PRD (ví dụ: nghe chọn đáp án, nghe điền từ, shadowing ba bước, hội thoại theo vai có kịch bản, nói theo ảnh, thử thách nói có thời lượng và sổ câu nói cá nhân) là **danh sách định hướng, không có nghĩa phải triển khai tất cả trong MVP**. Chỉ thực hiện các phương pháp được chọn trong milestone hiện tại. Ưu tiên hoàn thành ít nhất một luồng nghe và một luồng nói từ đầu đến cuối, có lưu kết quả và xử lý lỗi, trước khi mở rộng sang phương pháp khác.

Các tính năng như cộng đồng, chat trực tiếp, dashboard giảng viên, yêu cầu giảng viên góp ý, mô phỏng bảo vệ đồ án, Information Gap linh hoạt, ôn tập cách quãng tự động hoặc hands-free mặc định nằm ngoài MVP **trừ khi PRD mới nhất đã được chủ dự án phê duyệt xác định rõ chúng thuộc phạm vi hiện tại**. Nếu có khác biệt giữa danh sách mặc định này và PRD, hãy nêu mâu thuẫn và hỏi chủ dự án; không tự ý loại bỏ hoặc triển khai. Đánh giá đầu vào có thể lùi nếu chưa được ưu tiên trong milestone. Không xây dựng tính năng ngoài phạm vi chỉ vì AI có thể tạo nhanh.

## 3. Quy trình bắt buộc trước khi sửa mã

Trước mỗi nhiệm vụ:

1. Đọc yêu cầu hiện tại và xác định tiêu chí nghiệm thu cụ thể.
2. Kiểm tra `git status`, nhánh hiện tại và các thay đổi chưa commit. Không ghi đè công việc của người dùng/agent khác.
3. Kiểm tra cấu trúc repository, package scripts, phiên bản runtime, module hiện có và quy ước đặt tên.
4. Đọc tài liệu liên quan đến module cần sửa; kiểm tra API/schema hiện có trước khi thay đổi.
5. Lập kế hoạch ngắn: file sẽ tạo/sửa, lý do, phụ thuộc, cách kiểm thử và những gì nằm ngoài phạm vi.
6. Chọn thay đổi nhỏ nhất để hoàn thành mục tiêu. Nếu nhiệm vụ lớn, chia thành các bước có thể kiểm tra độc lập.
7. Nếu thiếu thông tin quan trọng, nêu giả định hoặc hỏi chủ dự án; không tự bịa nghiệp vụ.

Không chạy lệnh phá hủy, xóa hàng loạt, reset repository, ghi đè file cấu hình hoặc di chuyển thư mục lớn khi chưa kiểm tra tác động và chưa được cho phép.

## 4. Nguyên tắc kiến trúc và codebase

- Giữ ranh giới rõ giữa Flutter app, React admin, Express backend và lớp truy cập MongoDB.
- Không đặt nghiệp vụ quan trọng trong widget/UI hoặc chỉ kiểm tra quyền ở client.
- Tách route/controller, nghiệp vụ/service và truy cập dữ liệu theo cấu trúc đã được `ARCHITECTURE.md` chốt; không tự áp đặt pattern mới nếu dự án đã có quy ước phù hợp.
- Dùng lại module, component, helper, theme và API client hiện có trước khi tạo bản mới.
- Tránh file quá lớn, logic lặp, tên khó hiểu và abstraction không cần thiết.
- Không tái cấu trúc toàn bộ dự án khi nhiệm vụ chỉ cần sửa một luồng.
- Không thay framework, router, thư viện quản lý trạng thái, ODM hoặc hệ thống build nếu chưa có lý do kỹ thuật rõ ràng và sự chấp thuận.
- Không thêm thư viện lớn chỉ để giải quyết một việc nhỏ. Trước khi thêm dependency, kiểm tra khả năng dùng công cụ hiện có, tính tương thích, kích thước, bảo trì và chi phí.
- Không để mã giả, `TODO`, nút giả hoặc stub được trình bày như chức năng đã hoàn thành. Nếu tạm dùng stub trong phát triển, ghi rõ và không coi là nghiệm thu end-to-end.
- Không sửa các file không liên quan để “dọn dẹp” tiện tay.

## 5. Bảo mật, xác thực và dữ liệu

Đây là các quy tắc bắt buộc:

- Không lưu mật khẩu dạng rõ; dùng cơ chế băm mật khẩu phù hợp.
- Mọi API riêng tư phải xác thực người dùng và kiểm tra quyền ở backend.
- Không tin `role`, `userId`, quyền truy cập hoặc dữ liệu sở hữu do client tự gửi mà chưa xác minh từ phiên/token và dữ liệu server.
- Admin không được tự nâng quyền qua luồng chỉnh sửa tài khoản thông thường; không có đăng ký công khai hoặc tự tạo admin.
- Người dùng chỉ được đọc/sửa dữ liệu cá nhân thuộc quyền của mình, trừ quyền quản trị được quy định rõ.
- Kiểm tra và xác thực dữ liệu đầu vào ở backend; xử lý trường thiếu, kiểu dữ liệu sai, ID không hợp lệ và payload quá lớn.
- Không đưa API key, secret, mật khẩu, chuỗi kết nối hoặc thông tin xác thực vào mã nguồn, repository, log, ứng dụng Flutter/React hay tài liệu công khai.
- Dùng biến môi trường và cung cấp `.env.example` chỉ với tên biến/giá trị mẫu không nhạy cảm. Đảm bảo `.env` thật nằm trong `.gitignore`.
- Không log mật khẩu, token, nội dung nhạy cảm hoặc toàn bộ dữ liệu cá nhân khi không cần thiết.
- Không trả stack trace, secret hoặc chi tiết nội bộ cho client ở môi trường production.
- Dùng quyền truy cập tối thiểu cần thiết; không mở rộng quyền chỉ để làm cho luồng chạy được.
- Thao tác xóa/khóa/công bố nội dung phải được kiểm tra quyền và xử lý rõ ràng.
- Không dùng nội dung do AI tạo làm nội dung học đã công bố nếu chưa có bước rà soát/duyệt phù hợp.

## 6. Quy tắc tích hợp AI và STT

- Tất cả lời gọi dịch vụ AI/STT phải đi qua backend; không gọi nhà cung cấp có secret trực tiếp từ ứng dụng mobile hoặc website.
- Đặt thông tin nhà cung cấp trong cấu hình môi trường; không khóa cứng nhà cung cấp trong logic nghiệp vụ nếu tài liệu kiến trúc yêu cầu khả năng thay thế.
- Xử lý timeout, lỗi mạng, giới hạn sử dụng, phản hồi không hợp lệ và dịch vụ không khả dụng.
- Không giả lập thành công khi dịch vụ thất bại; UI phải báo trạng thái thật và cho phép thử lại khi phù hợp.
- Phân biệt transcript (kết quả nhận dạng lời nói) với đánh giá chất lượng câu trả lời.
- AI chỉ hỗ trợ phản hồi về nội dung, từ vựng, một số lỗi ngữ pháp và gợi ý học tiếp trong phạm vi đã xác định. Không tuyên bố chấm phát âm cấp âm vị hoặc xếp loại CEFR chính xác nếu chưa có công nghệ được tích hợp và kiểm chứng.
- Với câu hỏi nghe có đáp án chuẩn, dùng logic xác định để chấm; không nhờ AI đoán đáp án.
- Đầu ra AI phải được kiểm tra cấu trúc, giới hạn độ dài và xử lý an toàn trước khi lưu/hiển thị.
- Không gửi dữ liệu người dùng không cần thiết đến dịch vụ bên ngoài; chỉ truyền phần dữ liệu tối thiểu phục vụ tác vụ.
- Ghi rõ giới hạn và chi phí/quotas đã biết trong báo cáo; không giả định gói miễn phí sẽ tồn tại vĩnh viễn.

## 7. Quy tắc giao diện: Flutter và React

### 7.1. Nguồn chuẩn thiết kế

- Tuân thủ `DESIGN_SYSTEM.md` và luồng trong `UI_UX.md`.
- Chỉ sử dụng bảng màu, phong cách và token **đã được chủ dự án phê duyệt trong `DESIGN_SYSTEM.md`**. Nếu bảng màu/phong cách vẫn đang được cân nhắc hoặc tài liệu chưa xác định lựa chọn cuối cùng, không tự ý chốt phong cách, thay đổi token hay tạo bảng màu mới; hãy đề xuất phương án và hỏi chủ dự án trước khi áp dụng diện rộng.
- Không tự tạo bảng màu riêng cho từng màn hình. Khi token đã được duyệt, ưu tiên dùng token thống nhất giữa Flutter và React.
- Thiết kế cần thân thiện, sáng tạo và phù hợp sinh viên Kiến trúc mà không trở nên trẻ con hoặc quá trang trí; nội dung học, câu hỏi, audio, transcript và phản hồi phải là trung tâm.
- App sinh viên ưu tiên sự khích lệ và thao tác ngắn; website admin ưu tiên hiệu quả quản lý, khả năng quét dữ liệu và tính rõ ràng.
- Mỗi màn hình nên có một CTA chính rõ ràng; không tạo nhiều nút cạnh tranh sự chú ý.
- Dùng cùng ý nghĩa token giữa Flutter và React, nhưng không bắt buộc dùng chung implementation component.

### 7.2. Điều hướng MVP

Mobile app tối đa bốn mục chính theo UI_UX:
1. Trang chủ.
2. Học tập.
3. Tiến độ.
4. Cá nhân.

Website admin ưu tiên:
1. Tổng quan.
2. Tài khoản.
3. Chủ đề học.
4. Bài học & bài tập.
5. Cài đặt tài khoản.

Không tạo tab/menu cho cộng đồng, giảng viên, chat, hands-free hoặc bảo vệ đồ án khi các tính năng này chưa được triển khai và duyệt cho MVP.

### 7.3. Trạng thái và tính dùng được

- Mọi luồng bất đồng bộ cần trạng thái loading, success, error và empty phù hợp.
- Nút đang gửi phải chống gửi lặp; lỗi cần có hướng khắc phục khi khả thi.
- Không để nút, tab, liên kết hoặc CTA không có hành động thực.
- Không hard-code số liệu tiến độ, streak, XP, huy hiệu, kết quả AI hoặc nội dung giả để tạo cảm giác app đã hoạt động.
- Dữ liệu demo chỉ được dùng khi được yêu cầu rõ, phải được nhận diện là demo và không trộn lẫn với dữ liệu thật.
- Lỗi phải đi kèm nhãn/icon hoặc giải thích, không chỉ dựa vào màu.
- Kiểm tra màn hình nhỏ, nội dung dài, bàn phím mở, mất mạng, quyền microphone bị từ chối và audio không tải được.
- Không tự phát audio gây bất ngờ. Xin quyền microphone đúng thời điểm và giải thích mục đích.
- Hoạt ảnh ngắn, có mục đích; không thêm animation nặng, popup liên tục hoặc cơ chế gây áp lực.

## 8. Quy tắc API và xử lý lỗi

- `API.md` là hợp đồng cho endpoint, request, response, xác thực và mã lỗi. Không tự tạo endpoint hoặc đổi schema response mà không cập nhật tài liệu liên quan.
- Dùng HTTP status code và định dạng lỗi nhất quán với dự án hiện có.
- Kiểm tra dữ liệu ở cả client để cải thiện trải nghiệm và backend để bảo đảm tính đúng đắn/bảo mật.
- Phân trang/lọc/sắp xếp phải theo API đã thiết kế; không tải toàn bộ dữ liệu không giới hạn nếu danh sách có thể lớn.
- Không để client phụ thuộc vào stack trace hoặc thông báo lỗi nội bộ.
- Nếu API chưa sẵn sàng, không bịa dữ liệu như thể là dữ liệu server. Có thể xây UI theo trạng thái rỗng/lỗi và ghi rõ phần phụ thuộc.
- Khi đổi API, kiểm tra tất cả caller liên quan ở Flutter, React và backend; cập nhật tài liệu và kiểm thử hồi quy.

## 9. Quy tắc dữ liệu và nội dung học

- `DATABASE.md` là nguồn chuẩn cho collection, trường, kiểu dữ liệu, chỉ mục và quan hệ.
- Mỗi lần luyện tập là một bản ghi riêng; không ghi đè lịch sử cũ khi người học làm lại bài.
- Kết quả, transcript, phản hồi và đề xuất phải gắn với đúng người dùng/lần luyện tập theo schema đã chốt.
- Nội dung nháp/ẩn chưa công bố không được xuất hiện với sinh viên.
- Không cho phép bài học thiếu dữ liệu bắt buộc hoặc đáp án cần thiết được công bố nếu quy tắc validation đã xác định.
- Tái sử dụng chủ đề, câu mẫu, từ vựng, audio và nội dung giữa các phương pháp theo mô hình dữ liệu được thiết kế; tránh nhân bản dữ liệu không cần thiết.
- Không thay đổi schema một cách ngầm định. Nếu cần migration hoặc dữ liệu hiện hữu cần cập nhật, mô tả cách chuyển đổi và rủi ro trước khi thực hiện.
- Dùng dữ liệu mẫu có chủ đích cho seed/dev; không đưa tài khoản/mật khẩu mặc định không an toàn vào production.

## 10. Chiến lược kiểm thử và tiêu chí hoàn thành

Không coi một nhiệm vụ là xong chỉ vì code đã được tạo. Tùy phạm vi, chạy các kiểm tra phù hợp:

### Backend
- Cài dependency/kiểm tra script theo lockfile hiện có.
- Chạy lint/typecheck/test nếu dự án đã cấu hình.
- Kiểm tra validation, lỗi xác thực, phân quyền, dữ liệu không hợp lệ và lỗi dịch vụ ngoài.
- Kiểm tra API với dữ liệu thành công và thất bại.

### React admin
- Chạy build và lint/test có sẵn.
- Kiểm tra loading, empty, error, validation, thao tác nguy hiểm và responsive cơ bản.
- Xác minh không có route/nút giả hoặc lỗi console nghiêm trọng.

### Flutter
- Chạy `flutter analyze` và test liên quan nếu có.
- Kiểm tra luồng điều hướng, trạng thái loading/error/empty, form validation và quyền microphone/audio khi có thể.
- Nêu rõ nếu chưa thể chạy trên iPhone hoặc thiết bị thật. Môi trường Windows không thay thế macOS/Xcode cho build native iOS.

### Luồng end-to-end cốt lõi
Khi các phần liên quan đã sẵn sàng, kiểm tra luồng:
**đăng nhập → xem chủ đề/bài đã công bố → luyện nghe hoặc nói → xem kết quả → lưu lịch sử → xem tiến độ/đề xuất tiếp theo.**

Nếu không thể chạy một kiểm thử, báo chính xác lý do; không tuyên bố đã kiểm thử hoặc đã thành công khi chưa thực hiện. Sửa lỗi do thay đổi gây ra trước khi kết thúc, trong phạm vi an toàn và nhiệm vụ được giao.

## 11. Git, dependency, chi phí và cấu hình

- Giữ thay đổi nhỏ, có phạm vi rõ và dễ review; hoàn thành từng milestone nhỏ trước khi chuyển sang module phụ thuộc. Không triển khai đồng thời nhiều module nền tảng khi module trước chưa ổn định hoặc chưa được kiểm tra.
- Khi gặp lỗi, trước tiên tái hiện lỗi, đọc log/thông báo, xác định nguyên nhân và sửa trong phạm vi nhiệm vụ. Không vội thêm thư viện, đổi framework hoặc thay kiến trúc chỉ để né lỗi; nếu cần thay đổi lớn, trình bày lý do và xin duyệt.
- Không xóa thay đổi chưa commit của người dùng hoặc agent khác.
- Không commit secret, file build, cache hoặc thư mục dependency.
- Không cập nhật hàng loạt dependency hoặc lockfile ngoài nhu cầu nhiệm vụ.
- Không chạy lệnh Git phá hủy như `reset --hard`, `clean -fd`, force push hoặc xóa nhánh khi chưa có chấp thuận rõ ràng.
- Không sửa script chạy/build chỉ để che lỗi thực tế.
- Giữ file cấu hình nhất quán giữa local và môi trường triển khai; cung cấp ví dụ cấu hình không chứa bí mật.
- **Không đăng ký, bật, nâng cấp hoặc sử dụng dịch vụ/API có thể phát sinh phí** nếu chưa được chủ dự án chấp thuận rõ ràng. Kiểm tra giới hạn miễn phí, điều khoản và khả năng phát sinh chi phí trước khi tích hợp; không mặc định rằng API miễn phí hoặc hạn mức không giới hạn.
- Nếu có nhiều package/app, chỉ chạy lệnh trong đúng thư mục và nêu rõ phạm vi đã kiểm tra.

### 11.1. Bàn giao khi kết thúc hoặc dừng phiên

Trước khi kết thúc phiên làm việc, tạo/cập nhật ghi chú bàn giao tại vị trí phù hợp với repository (ưu tiên mục trạng thái trong `IMPLEMENTATION_PLAN.md` hoặc file handoff hiện có; không tạo thêm file trùng lặp nếu đã có nơi ghi nhận). Ghi rõ:

1. Milestone/nhiệm vụ đang làm và trạng thái thực tế: hoàn thành, một phần hay bị chặn.
2. Các file đã tạo/sửa và những thay đổi quan trọng.
3. Lệnh đã chạy, kiểm thử đã thực hiện và kết quả thực tế; không ghi lệnh chưa chạy như đã kiểm thử.
4. Lỗi còn tồn tại, log/thông báo liên quan, nguyên nhân đã xác định hoặc các giả thuyết chưa xác minh.
5. Việc còn dang dở, phụ thuộc/blocker và quyết định cần chủ dự án xác nhận.
6. Bước tiếp theo cụ thể, nhỏ nhất và cách kiểm tra kết quả.

Không tuyên bố hoàn thành nếu chưa đạt tiêu chí nghiệm thu. Agent phiên sau phải đọc ghi chú bàn giao, kiểm tra trạng thái repository và xác minh lại các giả định quan trọng trước khi tiếp tục.

## 12. Cách chia việc cho nhiều agent

Khi giao việc cho agent khác:
- Mỗi nhiệm vụ cần có mục tiêu, bối cảnh, file được phép sửa, file không được sửa, phụ thuộc, tiêu chí nghiệm thu và lệnh kiểm thử.
- Tránh để nhiều agent đồng thời sửa cùng file hoặc cùng một lớp nghiệp vụ.
- Chỉ định một agent chịu trách nhiệm tích hợp và kiểm tra thay đổi cuối cùng.
- Không để agent tự mở rộng phạm vi khi gặp khó khăn; yêu cầu báo blocker và đề xuất phương án nhỏ nhất.
- Khi nhận code từ agent khác, review diff, kiểm tra hợp đồng API/schema và chạy kiểm thử liên quan trước khi chấp nhận.

Mẫu nhiệm vụ:

```text
Mục tiêu:
Bối cảnh/tài liệu cần đọc:
Phạm vi được phép sửa:
Không được sửa:
Phụ thuộc:
Tiêu chí nghiệm thu:
Kiểm thử cần chạy:
Cách báo cáo:
```

## 13. Khi nào cần hỏi chủ dự án

Dừng và hỏi trước khi thực hiện nếu nhiệm vụ đòi hỏi:
- Thay đổi phạm vi MVP hoặc thêm tính năng giai đoạn sau.
- Thay đổi kiến trúc, framework, cơ sở dữ liệu hoặc dependency có ảnh hưởng lớn.
- Thay đổi xác thực, vai trò, quyền truy cập hoặc xử lý dữ liệu cá nhân.
- Thay đổi schema/API theo cách có thể phá tương thích.
- Dùng dịch vụ trả phí, vượt hạn mức miễn phí hoặc gửi dữ liệu tới nhà cung cấp mới.
- Xóa/migrate dữ liệu, thay đổi cấu hình triển khai hoặc thực hiện thao tác khó hoàn tác.
- Chọn giữa các yêu cầu mâu thuẫn trong tài liệu.

Có thể tự xử lý các chi tiết triển khai nhỏ nếu chúng nằm trong tài liệu, không làm thay đổi hành vi sản phẩm và có thể kiểm thử.

## 14. Báo cáo bắt buộc sau mỗi nhiệm vụ

Báo cáo bằng tiếng Việt, ngắn gọn nhưng cụ thể:

1. **Đã làm:** các luồng/chức năng hoàn thành.
2. **File thay đổi:** file tạo mới, sửa hoặc xóa và lý do.
3. **Tích hợp:** API, database hoặc dịch vụ bên ngoài đã kết nối; phần nào còn mock/stub.
4. **Kiểm thử:** lệnh đã chạy và kết quả thực tế.
5. **Giới hạn/blocker:** việc chưa hoàn thành, nguyên nhân và tác động.
6. **Bước tiếp theo:** đề xuất một bước ưu tiên nhất, không tự triển khai thêm nếu chưa được giao.

Không báo “hoàn tất 100%”, “đã an toàn” hoặc “đã kiểm thử đầy đủ” nếu bằng chứng thực tế chưa hỗ trợ kết luận đó.

## 15. Nguyên tắc quyết định cuối cùng

- Ưu tiên **một luồng end-to-end hoạt động** hơn nhiều màn hình đẹp nhưng không kết nối được.
- Ưu tiên yêu cầu MVP đã duyệt hơn ý tưởng mới.
- Ưu tiên dữ liệu thật và kết quả có thể giải thích hơn số liệu trình diễn.
- Ưu tiên bảo mật, khả năng kiểm thử và bảo trì hơn cách làm nhanh nhưng mong manh.
- Ưu tiên thay đổi nhỏ, có thể hoàn tác và có kiểm chứng.
- Khi thiếu căn cứ, nói rõ điều chưa biết; không bịa dữ liệu, API, khả năng AI hoặc kết quả kiểm thử.
