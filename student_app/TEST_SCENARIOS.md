# Kịch bản kiểm thử app sinh viên Archy

## 1. Phạm vi khảo sát

Tài liệu này được lập từ mã nguồn Flutter trong `student_app/lib` và các route API được app gọi trong `backend/src/modules`. Bộ kiểm thử bao phủ chức năng hiện diện trong mã nguồn app sinh viên; không bao gồm chức năng riêng của admin web. Các bước là kiểm thử thủ công trên Android/iOS hoặc emulator, dùng backend và dữ liệu kiểm thử phù hợp.

### Module và màn hình

| Module | Màn hình/chức năng |
|---|---|
| Khởi động, điều hướng | AuthGate; thanh tab Trang chủ, Học tập, Tiến độ, Cá nhân; phục hồi app |
| Tài khoản | Đăng nhập; kiểm tra phiên; đổi mật khẩu bắt buộc; đổi mật khẩu trong Hồ sơ; đăng xuất; refresh token/hết phiên |
| Trang chủ | Tóm tắt người học, đề xuất tiếp theo, lối tắt sang học tập/chủ đề |
| Học tự chọn | Danh sách chủ đề, tìm kiếm/lọc, chi tiết chủ đề, lọc bài nghe/nói, danh sách bài tập |
| Luyện nghe | Nghe tổng quát/transcript; trắc nghiệm; điền từ; xếp từ; chọn ảnh; điều khiển audio, nộp bài, xem kết quả, thử lại |
| Luyện nói | Shadowing/đọc câu; nhập vai hội thoại; ghi âm, phát lại, gửi bài, thử lại lượt/toàn bài |
| Lộ trình | Bản đồ/chặng/bài học; bài nghe, bài nói, bài bổ trợ, thử thách cuối bài; danh sách ôn tập |
| Tiến độ | Dashboard, tổng quan/kỹ năng, lịch sử luyện tập, lọc, chi tiết, phát audio, xóa một/xóa tất cả, luyện lại |
| Hồ sơ | Thông tin người dùng, đổi mật khẩu, hướng dẫn quyền micro, đăng xuất |

### Điều kiện và dữ liệu kiểm thử chung

- Có backend chạy và kết nối đúng base URL theo nền tảng; có tài khoản sinh viên thường, tài khoản sinh viên buộc đổi mật khẩu, tài khoản sai vai trò (admin), tài khoản bị khóa/không hợp lệ nếu backend hỗ trợ.
- Nội dung đã publish gồm tối thiểu một chủ đề có bài nghe tổng quát, MCQ, điền từ, xếp từ, chọn ảnh; bài nói shadowing và roleplay; một lộ trình có nhiều chặng, bài bổ trợ và challenge. Chuẩn bị thêm chủ đề rỗng/ít bài, audio hợp lệ/hỏng, và các kết quả đúng/sai.
- Ghi lại tài khoản, thiết bị/OS, phiên bản app, ID chủ đề/bài tập, response API và thời điểm cho các lỗi. Không dùng dữ liệu cá nhân thật.
- P0: đăng nhập, quyền truy cập, nộp bài và lưu kết quả; P1: học/lộ trình/tiến độ; P2: hiển thị phụ trợ. Mức ưu tiên chỉ để sắp thứ tự chạy.

## 2. Kịch bản kiểm thử

### A. Khởi động, phiên và điều hướng

| ID | Ưu tiên | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|---|
| NAV-01 | P1 | Cài mới, chưa có token | Mở app | Hiện trạng thái khởi động rồi đến màn đăng nhập; không vào được màn sinh viên trước xác thực. |
| NAV-02 | P1 | Đã đăng nhập hợp lệ, đóng/mở lại app | Mở app | App gọi xác thực người dùng hiện tại, khôi phục phiên và vào màn chính; không yêu cầu đăng nhập lại khi token còn hiệu lực. |
| NAV-03 | P1 | Có access token không hợp lệ/hết hạn và refresh token còn hiệu lực | Mở app hoặc gọi API cần xác thực | App refresh phiên theo hợp đồng API, tiếp tục luồng nếu refresh thành công; không làm mất dữ liệu người dùng. |
| NAV-04 | P0 | Refresh token sai/hết hạn | Mở app hoặc thực hiện thao tác cần API | Token cũ bị xóa, phiên kết thúc, quay về đăng nhập; không tiếp tục hiển thị nội dung riêng tư. |
| NAV-05 | P1 | Đang ở Trang chủ | Lần lượt chọn bốn tab đáy | Mỗi tab mở đúng nội dung; tab đang chọn được đánh dấu; chuyển tab không làm mất trạng thái màn hiện tại ngoài dự kiến. |
| NAV-06 | P1 | Đang ở một tab, có kết nối mạng | Đưa app xuống nền rồi mở lại; chuyển tab qua lại | Dữ liệu chủ đề, dashboard và danh sách ôn được đồng bộ lại; không tạo màn trùng hoặc lỗi điều hướng. |
| NAV-07 | P2 | Đang ở màn con (chi tiết/challenge) | Dùng nút quay lại hệ thống và nút quay lại trong app | Trở về đúng màn trước; không thoát ứng dụng ngoài dự kiến, không mất kết quả đã nộp. |

### B. Đăng nhập và tài khoản

| ID | Ưu tiên | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|---|
| AUTH-01 | P0 | Tài khoản sinh viên hợp lệ, không buộc đổi mật khẩu | Nhập email/mật khẩu đúng, gửi | Gửi clientType mobile; token và thông tin user được lưu; vào màn chính. |
| AUTH-02 | P1 | Không có phiên | Bỏ trống email rồi gửi; thử tương tự với mật khẩu trống | Báo validation phù hợp; không gửi đăng nhập với dữ liệu thiếu. |
| AUTH-03 | P0 | Không có phiên | Nhập sai mật khẩu/email không tồn tại | Hiện lỗi có thể hiểu được; không lưu token; vẫn ở màn đăng nhập. |
| AUTH-04 | P0 | Tài khoản admin hợp lệ | Đăng nhập bằng tài khoản admin | Từ chối vào app sinh viên, thông báo đúng vai trò; không giữ token/phiên của admin. |
| AUTH-05 | P1 | Không có phiên | Nhập email có khoảng trắng đầu/cuối, mật khẩu đúng | Email được trim; đăng nhập thành công. Mật khẩu không bị tự ý trim. |
| AUTH-06 | P1 | Tài khoản đánh dấu mustChangePassword | Đăng nhập đúng | Được chuyển thẳng sang màn đổi mật khẩu bắt buộc; không thể vào màn chính trước khi hoàn tất. |
| AUTH-07 | P0 | Đang ở màn đổi mật khẩu bắt buộc | Nhập mật khẩu hiện tại sai, mật khẩu mới bất hợp lệ hoặc xác nhận không khớp | Hiện lỗi tương ứng; không đổi trạng thái sang authenticated; không cho bỏ qua bắt buộc. |
| AUTH-08 | P0 | Đang ở màn đổi mật khẩu bắt buộc | Nhập mật khẩu hiện tại đúng, mật khẩu mới thỏa quy tắc và xác nhận trùng, gửi | Backend cập nhật mật khẩu, token/user mới được lưu nếu trả về; vào màn chính. |
| AUTH-09 | P1 | Đang đăng nhập | Chạm gửi nhiều lần nhanh hoặc trong lúc request pending | Chỉ có một request đang xử lý; nút/loading phản ánh trạng thái; không tạo nhiều phiên hoặc điều hướng lặp. |
| AUTH-10 | P1 | Đang ở Cá nhân, phiên hợp lệ | Mở đổi mật khẩu, thử bỏ trống/sai mật khẩu hiện tại/không trùng xác nhận; sau đó gửi dữ liệu đúng | Validation ngăn dữ liệu sai; trường mật khẩu ẩn/hiện hoạt động; đổi thành công được báo rõ và phiên vẫn hợp lệ. |
| AUTH-11 | P0 | Đang đăng nhập | Mở trang Hồ sơ, chọn đăng xuất, hủy xác nhận | Đóng hộp thoại; phiên vẫn hoạt động và dữ liệu không đổi. |
| AUTH-12 | P0 | Đang đăng nhập | Chọn đăng xuất và xác nhận | Gọi logout best-effort, xóa access/refresh token và dữ liệu phiên; quay lại đăng nhập; nút back không trở lại nội dung riêng tư. |

### C. Trang chủ và khám phá nội dung

| ID | Ưu tiên | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|---|
| HOME-01 | P1 | Đăng nhập, backend có summary/recommendation | Mở Trang chủ | Nội dung chào mừng, tóm tắt và đề xuất hiển thị từ dữ liệu đúng tài khoản; loading kết thúc. |
| HOME-02 | P1 | Có đề xuất bài học/chủ đề | Chạm đề xuất/lối tắt học tiếp | Điều hướng tới đúng chủ đề/bài học và đúng chế độ theo dữ liệu đề xuất. |
| HOME-03 | P1 | Backend trả danh sách rỗng | Mở Trang chủ | Empty state rõ ràng; không crash, không hiển thị đề xuất cũ của phiên khác. |
| HOME-04 | P1 | Backend offline/lỗi 5xx | Mở hoặc kéo làm mới Trang chủ | Có lỗi/retry phù hợp; thao tác tab khác vẫn dùng được; không kẹt spinner. |
| LEARN-01 | P1 | Có chủ đề đã publish | Mở Học tập ở màn chọn chế độ và chọn Học tự chọn | Danh sách chủ đề published hiển thị; chủ đề ẩn/chưa publish không lộ ra. |
| LEARN-02 | P1 | Có nhiều chủ đề thuộc nhiều nhóm | Tìm theo tên/keyword; xóa từ khóa; chọn từng category và “Tất cả” | Danh sách khớp truy vấn/lọc; xóa query phục hồi danh sách; các bộ lọc không làm sai dữ liệu. |
| LEARN-03 | P2 | Danh sách chủ đề đã tải | Kéo làm mới | Gọi tải lại chủ đề và dashboard; nội dung cập nhật, không nhân đôi thẻ. |
| LEARN-04 | P1 | Có chủ đề và bài tập | Mở chủ đề, đổi giữa tab học theo lộ trình và tự chọn; đổi lọc nghe/nói | Chi tiết đúng chủ đề; số lượng, loại bài và trạng thái hoàn thành đúng; bộ lọc chỉ ảnh hưởng danh sách tương ứng. |
| LEARN-05 | P1 | Có chủ đề rỗng hoặc thiếu một loại bài | Mở chi tiết chủ đề | Empty state/loại nội dung có sẵn được xử lý; không mở nhầm bài fallback không thuộc dữ liệu chủ đề. |
| LEARN-06 | P1 | Bài tập có dữ liệu | Mở danh sách bài tập theo bài học/chủ đề | Bài được phân đúng nhóm nghe/nói, nhãn loại đúng, số lượng đúng; chạm thẻ mở đúng luồng bài tập. |
| LEARN-07 | P1 | Chi tiết chủ đề đang mở | Chỉnh nội dung publish/ẩn ở backend rồi đợi đồng bộ hoặc tải lại | Nội dung mới được đồng bộ; nội dung bị ẩn không thể tiếp tục được mở từ danh sách đã refresh. |

### D. Luyện nghe

Chạy D-01 đến D-05 riêng cho bài tập phù hợp loại tương ứng. Với các bài có kết quả lưu, kiểm tra lại trong Lịch sử và Dashboard.

| ID | Ưu tiên | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|---|
| LISTEN-01 | P1 | Bài listening_general/overview có audio và transcript | Mở bài; play/pause, phát lại từ đầu, bật tốc độ chậm, tua tới câu transcript, đổi chế độ transcript EN/VI/song ngữ | Audio đúng bài; trạng thái điều khiển/tốc độ/tiến độ đồng bộ; tua đến đúng câu; transcript đổi đúng. |
| LISTEN-02 | P1 | Bài listening_mcq có nhiều câu | Chọn đáp án, chuyển câu tiến/lùi/nhảy câu, mở/đóng transcript, tua audio | Đáp án mỗi câu được giữ khi chuyển qua lại; chỉ chọn một đáp án/câu; chỉ số câu đúng; phát audio không khóa thao tác. |
| LISTEN-03 | P0 | Bài listening_mcq, ít nhất một câu chưa trả lời | Bỏ trống một câu rồi hoàn tất/nộp | App xử lý theo quy tắc hoàn tất của giao diện (nhắc hoặc cho nộp); không mất câu đã trả lời; kết quả phản ánh câu bỏ trống. |
| LISTEN-04 | P1 | Bài listening_fill_blank có đáp án | Nhập đúng (kể cả khác hoa/thường hoặc khoảng trắng theo quy tắc), nhập sai, kiểm tra đáp án và chuyển câu | Đối chiếu đáp án đúng theo quy tắc; feedback đúng/sai chính xác; dữ liệu nhập không bị mất khi chuyển câu. |
| LISTEN-05 | P1 | Bài listening_word_order có các từ xáo trộn | Chạm từ để xếp câu; bỏ/chọn lại từ; hoàn tất câu đúng và sai | Từ được thêm/xóa đúng vị trí; không chọn trùng vượt số lượng; kiểm tra chuỗi đúng; chuyển câu giữ trạng thái hợp lệ. |
| LISTEN-06 | P1 | Bài listening_image_choice có ảnh và audio | Nghe câu, chọn ảnh đúng/sai, chuyển câu | Ảnh tải đủ và gắn đúng lựa chọn; chỉ một ảnh được chọn; kết quả chấm đúng câu tương ứng. |
| LISTEN-07 | P0 | Bài nghe có endpoint nộp attempt | Hoàn tất bài với toàn đáp án đúng, rồi chạy lại với đáp án sai; gửi | Gửi đúng exerciseId, câu trả lời và metadata cần thiết; hiện kết quả/điểm đúng; attempt được lưu một lần và xuất hiện trong lịch sử. |
| LISTEN-08 | P1 | Đang làm bài nghe | Mở hộp thoại thoát, chọn ở lại; mở lại và chọn thoát | Ở lại giữ nguyên câu trả lời; xác nhận thoát trở về màn trước; bài chưa hoàn tất không bị ghi thành attempt hoàn thành trừ khi hợp đồng quy định. |
| LISTEN-09 | P1 | Kết quả bài nghe đã hiển thị | Chọn thử lại câu sai (nếu có), thử lại toàn bài, đóng kết quả | Retry sai chỉ gồm câu sai và tính điểm theo tập câu retry; retry toàn bài reset trạng thái; đóng quay đúng màn. |
| LISTEN-10 | P0 | Mất mạng hoặc backend trả lỗi lúc submit | Hoàn tất rồi gửi; phục hồi mạng và dùng chức năng retry đồng bộ nếu có | Không báo thành công giả; hiển thị trạng thái lỗi/chưa đồng bộ; retry không tạo bản ghi trùng; kết quả không mất ngoài dự kiến. |
| LISTEN-11 | P1 | Audio lỗi/URL không hợp lệ hoặc mạng yếu | Mở bài và phát/tua/chuyển tốc độ | Lỗi audio được xử lý, app vẫn cho xem nội dung và trả lời; không crash hoặc spinner vô hạn. |
| LISTEN-12 | P1 | Có nhiều câu, audio đang chạy | Chuyển app xuống nền, khóa màn hình, quay lại | Audio được dừng/tiếp tục theo chính sách app; player và giao diện không lệch trạng thái, không phát chồng. |

### E. Luyện nói và ghi âm

| ID | Ưu tiên | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|---|
| SPEAK-01 | P1 | Bài shadowing có câu mẫu | Mở bài, phát mẫu, bật ghi âm, dừng, nghe lại và chuyển câu | Phát đúng mẫu/câu; trạng thái ghi âm rõ; file ghi âm phát lại được; chuyển câu không phát/ghi nhầm câu. |
| SPEAK-02 | P0 | Bài speaking cần gửi audio; quyền micro đã cấp | Ghi âm câu, dừng và gửi | Multipart/audio payload và exerciseId đúng; phản hồi chấm điểm/nhận xét hiển thị; attempt nói được lưu. |
| SPEAK-03 | P1 | Quyền micro chưa cấp | Bắt đầu ghi âm, từ chối quyền; thử lại và cấp quyền | App giải thích cần micro và không giả lập ghi âm; sau khi cấp quyền có thể ghi âm; không treo giao diện. |
| SPEAK-04 | P1 | Thiết bị không có micro/ghi âm bị hệ điều hành chặn | Bắt đầu ghi âm | Báo lỗi có thể hiểu được, các thao tác quay lại vẫn hoạt động. |
| SPEAK-05 | P1 | Bài roleplay nhiều lượt A/B | Phát câu A, ghi câu B, dừng gửi, nghe lại câu trả lời, retry một lượt | Vai A/B đúng thứ tự; audio phát đúng lượt; retry không xóa các lượt khác; trạng thái processing/recording hiển thị chính xác. |
| SPEAK-06 | P1 | Roleplay đã hoàn thành một phần | Chọn restart toàn hội thoại và xác nhận; chạy lại rồi hủy xác nhận | Xác nhận reset toàn bộ lượt; hủy giữ nguyên tiến độ. |
| SPEAK-07 | P0 | Mạng lỗi khi gửi audio | Ghi câu rồi gửi trong lúc offline/5xx | Thông báo gửi thất bại; giữ bản ghi đủ để thử lại nếu thiết kế hỗ trợ; retry không nhân đôi lượt thành công trước đó. |
| SPEAK-08 | P1 | Đang ghi âm/phát audio | Đưa app xuống nền hoặc chuyển sang màn khác | Tài nguyên audio được giải phóng/dừng an toàn; không ghi âm nền ngoài mong đợi, không crash khi quay lại. |

### F. Lộ trình học, chặng và ôn tập

| ID | Ưu tiên | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|---|
| PATH-01 | P1 | Chủ đề có pathway | Từ Học tập chọn Học theo lộ trình, mở chủ đề | Bản đồ hiển thị đúng thứ tự bài/chặng, khóa/mở khóa, tiến độ và trạng thái tải. |
| PATH-02 | P1 | Có lesson trong pathway | Mở bài học, xem các chặng/kỹ năng/bài tập được giao | Chi tiết đúng lesson; hành động mở đúng loại bài tập được giao; nút tải lại phục hồi được khi lỗi mạng. |
| PATH-03 | P0 | Chặng listening có câu hỏi | Trả lời đúng/sai rồi gửi chặng | Gửi đáp án tới submit-listening; hiện điểm/feedback và trạng thái hoàn thành theo response; tiến độ pathway được cập nhật. |
| PATH-04 | P0 | Chặng speaking có câu mẫu | Ghi âm câu được yêu cầu và gửi | Gửi audio/chặng đúng; kết quả được hiển thị; trạng thái nói và điểm được cập nhật. |
| PATH-05 | P1 | Bài tập gắn với một chặng | Hoàn tất bài nghe/nói từ màn bài tập | Kết quả attempt được đồng bộ về stage; chặng phản ánh hoàn tất đúng một lần. |
| PATH-06 | P1 | Chặng chưa đạt ngưỡng, có remediation | Mở bài bổ trợ, hoàn thành listening/speaking và gửi | Tải đúng dữ liệu bổ trợ; câu trả lời được chấm; submit cập nhật chặng; không cho gửi lặp khi đang pending. |
| PATH-07 | P0 | Lesson đủ điều kiện challenge | Mở challenge, tải đề, trả lời nghe và nói, gửi bài | Đề lấy đúng lesson; dữ liệu hai kỹ năng gửi đủ; hiển thị kết quả và trạng thái lesson mở khóa/hoàn tất theo quy tắc backend. |
| PATH-08 | P1 | Challenge đang làm dở | Thử đóng/quay lại; xác nhận rời và hủy rời | Hủy giữ bài; xác nhận quay lại đúng màn trước; không gửi kết quả chưa hoàn tất ngoài ý muốn. |
| PATH-09 | P1 | Có danh sách bài cần ôn | Mở review list từ lộ trình, chọn một mục | Danh sách và lý do ôn đúng; chọn mục mở đúng bài/chủ đề; sau khi luyện, danh sách được tải lại và phản ánh trạng thái mới. |
| PATH-10 | P1 | Có chặng đã hoàn thành/khóa | Chạm chặng khóa, chặng hoàn thành, chặng kế tiếp | Quyền truy cập theo trạng thái; không cho bypass điều kiện; chặng đã xong hiển thị đúng hành động ôn/tái học. |
| PATH-11 | P1 | Backend pathway lỗi/không có dữ liệu | Tải roadmap/lesson/challenge | Hiện trạng thái lỗi hoặc empty state cùng thao tác retry; app không để màn trắng hoặc dữ liệu pathway cũ của chủ đề khác. |

### G. Tiến độ và lịch sử luyện tập

| ID | Ưu tiên | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|---|
| PROG-01 | P1 | Có lịch sử nghe và nói với điểm khác nhau | Mở Tiến độ | Summary, các chỉ số kỹ năng và đề xuất khớp API/attempt; dữ liệu gắn đúng user. |
| PROG-02 | P1 | Có dữ liệu theo ngày | Chọn ngày khác trên biểu đồ/lịch | Chi tiết ngày và giá trị hiển thị khớp; chọn lại hôm nay khôi phục dữ liệu đúng. |
| PROG-03 | P1 | Có nhiều loại attempt | Mở lịch sử qua lối vào giao diện, chọn từng bộ lọc loại/kỹ năng | Danh sách khớp filter; chuyển filter không lặp item; thứ tự ngày và nhãn thời gian chính xác theo thiết bị. |
| PROG-04 | P1 | Attempt có detail | Mở chi tiết một lượt | Điểm, câu trả lời, đáp án đúng, nhận xét và thời gian khớp dữ liệu lượt. |
| PROG-05 | P1 | Attempt có audio | Chạm play, chạm lần nữa để dừng, chờ phát hết | Phát đúng audio attempt; trạng thái play reset khi dừng/phát xong; audio không có URL thì nút không gây lỗi. |
| PROG-06 | P0 | Có một attempt có thể xóa | Xóa attempt rồi xác nhận | Gọi delete đúng ID; item biến mất; summary/historical data được tải lại; attempt khác còn nguyên. |
| PROG-07 | P0 | Có nhiều attempt | Chọn xóa tất cả, hủy | Đóng xác nhận; không có bản ghi nào bị xóa. |
| PROG-08 | P0 | Có nhiều attempt | Chọn xóa tất cả, xác nhận | Gọi xóa toàn bộ theo tài khoản; danh sách rỗng; summary cập nhật; nội dung học không bị xóa. |
| PROG-09 | P1 | Có attempt liên kết topic | Từ chi tiết attempt chọn luyện lại chủ đề | Mở đúng topic/bài luyện; quay lại lịch sử vẫn giữ filter/không crash. |
| PROG-10 | P1 | Backend summary/history lỗi hoặc trả danh sách rỗng | Mở Tiến độ/Lịch sử và kéo làm mới | Empty state và lỗi phân biệt rõ; có thể tải lại; không hiển thị số liệu giả hoặc spinner vô hạn. |

### H. Hồ sơ, quyền riêng tư và chất lượng xuyên suốt

| ID | Ưu tiên | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|---|
| PROF-01 | P1 | Đăng nhập bằng tài khoản sinh viên | Mở Cá nhân | Tên/email/thông tin lấy từ user hiện tại; không lộ thông tin của tài khoản trước. |
| PROF-02 | P2 | Đang ở Cá nhân | Mở thông tin quyền micro | Sheet mô tả đúng mục đích; đóng sheet trở lại hồ sơ, không đổi trạng thái quyền hệ điều hành. |
| PROF-03 | P1 | Đang ở bất kỳ tab nào | Logout; sau đó thử back và mở lại app | App về login, xóa dữ liệu xác thực; không khôi phục phiên sau khi khởi động lại. |
| QUAL-01 | P1 | Chạy trên thiết bị màn hình nhỏ và lớn | Đi qua các màn dài, dialog, bottom sheet; mở bàn phím | Không overflow/cắt nút chính; vùng cuộn và inset bàn phím hoạt động; thao tác chính vẫn chạm được. |
| QUAL-02 | P1 | Có dữ liệu tiếng Việt/Anh, ký tự dài và nội dung rỗng | Kiểm tra tên topic, transcript, feedback, email dài | Nội dung không crash; wrap/ellipsis hợp lý; ngôn ngữ/encoding đọc được. |
| QUAL-03 | P1 | Có mạng chập chờn, timeout, 401/403/404/5xx | Thực hiện tải topic, detail, audio và submit | Lỗi API được biểu diễn phù hợp; 401 xử lý phiên; lỗi nội dung không làm hỏng toàn app. |
| QUAL-04 | P1 | Có audio và ghi âm | Đi qua nhiều bài nghe/nói, sau đó thoát từng màn | AudioPlayer/recorder được dừng và dispose; không phát chồng, không rò tài nguyên, không crash khi mở bài kế tiếp. |
| QUAL-05 | P1 | Sau khi hoàn tất một attempt | Đóng/mở app và mở Tiến độ/Lịch sử | Dữ liệu attempt đã lưu vẫn hiện đúng; không dựa duy nhất vào state trong bộ nhớ. |

## 3. Luồng kiểm thử đầu-cuối đề xuất

### E2E-01 — Sinh viên mới phải đổi mật khẩu rồi học bài nghe

1. Đăng nhập bằng tài khoản có cờ bắt buộc đổi mật khẩu.
2. Xác nhận app chặn màn chính; nhập mật khẩu hiện tại sai và xác nhận lỗi.
3. Đổi mật khẩu thành công; xác nhận vào Trang chủ.
4. Vào Học tập → Học tự chọn → chọn chủ đề → chọn bài listening MCQ.
5. Phát audio, trả lời một số đúng và một số sai, nộp bài.
6. Xác nhận kết quả, mở Tiến độ/Lịch sử và kiểm tra attempt, điểm, thời gian.
7. Đăng xuất, mở lại app và xác nhận phiên đã kết thúc.

### E2E-02 — Học lộ trình đến challenge

1. Đăng nhập tài khoản có pathway chưa hoàn thành.
2. Học tập → Học theo lộ trình → chọn topic và lesson đang mở.
3. Hoàn tất listening stage, sau đó speaking stage; kiểm tra tiến độ từng stage.
4. Nếu chưa đạt, mở remediation và hoàn tất nội dung bổ trợ.
5. Mở challenge, trả lời câu nghe và ghi âm câu nói, gửi bài.
6. Quay lại roadmap và xác nhận trạng thái lesson/challenge cùng danh sách ôn được cập nhật.

### E2E-03 — Roleplay, phát lại và xóa lịch sử

1. Đăng nhập và mở chủ đề có speaking_roleplay.
2. Phát lượt mẫu, ghi âm từng lượt của sinh viên, gửi và nghe lại kết quả.
3. Thử retry một lượt, sau đó hoàn tất hội thoại.
4. Mở lịch sử, xác nhận attempt nói có chi tiết/audio.
5. Xóa riêng attempt vừa tạo và xác nhận nó biến mất, các attempt khác còn nguyên.

## 4. Ma trận liên kết màn hình và API

| Tính năng | API dự kiến theo app | Kiểm tra chính |
|---|---|---|
| Xác thực | `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/me`, `POST /auth/change-password` | AUTH-01…12, NAV-02…04 |
| Chủ đề/bài tập | `GET /topics`, `GET /topics/:id`, `GET /exercises/:id`, `GET /audio/:id` | LEARN-01…07, LISTEN-01…06 |
| Nộp luyện nghe/nói | `POST /attempts/listening`, `POST /attempts/speaking` | LISTEN-07…10, SPEAK-02…07 |
| Dashboard/đề xuất | `GET /progress/summary`, `GET /recommendations/next` | HOME-01…04, PROG-01…02 |
| Lịch sử | `GET /attempts`, `GET /attempts/:id`, `DELETE /attempts/:id`, `DELETE /attempts` | PROG-03…10 |
| Lộ trình | `GET /pathway/topics/:topicId`, `GET /pathway/lessons/:lessonId`, `POST /pathway/stages/:stageId/submit-listening`, `POST /pathway/stages/:stageId/submit-speaking`, `POST /pathway/stages/:stageId/sync-exercise` | PATH-01…06 |
| Challenge/bổ trợ/ôn tập | `GET/POST /pathway/lessons/:lessonId/challenge[/submit]`, `GET/POST /pathway/stages/:stageId/remediation[/submit]`, `GET /pathway/review-list` | PATH-06…11 |
| Hồ sơ | `GET /auth/me`, `POST /auth/change-password` | PROF-01…03, AUTH-10…12 |

## 5. Ghi chú khi thực thi

- Tên route trên lấy từ `student_app/lib/core/constants/api_endpoints.dart` và đối chiếu với routes backend. Xác minh request/response schema chi tiết với controller/API contract trước khi viết kiểm thử tích hợp tự động.
- Màn “Lịch sử” có widget riêng `PracticeHistoryScreen`; kiểm tra đường dẫn UI thực tế để mở màn này, vì `MainNavigationScreen` hiện khởi tạo `ProgressScreen(onViewHistory: () {})`. Nếu thao tác mở lịch sử không kết nối được, ghi nhận thành lỗi điều hướng cần sửa trước khi chạy các ca PROG-03…09.
- Một số màn học tự chọn có dữ liệu prototype/fallback khi API chưa trả dữ liệu. Phân biệt dữ liệu demo với dữ liệu backend trong kết quả kiểm thử; không coi nội dung prototype là bằng chứng nội dung đã được lưu server.
- Không chạy các ca xóa trên môi trường/dữ liệu dùng chung. Tạo tài khoản và attempts riêng cho từng lượt kiểm thử.

## 6. Bổ sung để đánh giá chất lượng học tiếng Anh

Các ca dưới đây kiểm tra chất lượng nội dung và giá trị sư phạm, ngoài việc xác nhận app không lỗi. Cần người có năng lực tiếng Anh/giảng dạy đối chiếu với đáp án chuẩn và mục tiêu bài học; không chỉ dựa vào điểm do app trả về.

| ID | Phạm vi | Cách đánh giá | Tiêu chí đạt |
|---|---|---|---|
| ENG-01 | Mục tiêu bài học/CEFR | Chọn mẫu bài ở từng chủ đề và đối chiếu từ vựng, cấu trúc câu, tốc độ nói, độ dài audio với trình độ/CEFR gắn trên bài | Nội dung phù hợp mức công bố; độ khó tăng có chủ đích; không gắn nhãn trình độ sai hoặc dùng từ vượt xa mà không hướng dẫn. |
| ENG-02 | Độ chính xác tiếng Anh | Giáo viên rà soát prompt, transcript, câu hỏi, lựa chọn, đáp án, feedback và câu mẫu nghe/nói | Không có lỗi chính tả/ngữ pháp/dấu câu; cách dùng từ tự nhiên; nhất quán Anh-Anh/Anh-Mỹ nếu bài phân biệt giọng. |
| ENG-03 | Tính đơn nghĩa của câu hỏi | Với mỗi câu MCQ/ảnh, thử giải độc lập khi chưa nghe đáp án; kiểm tra lựa chọn nhiễu | Chỉ có một đáp án đúng theo bằng chứng audio; câu dẫn không mơ hồ; distractor hợp lý nhưng không đánh đố hoặc có nhiều đáp án đúng. |
| ENG-04 | Audio và transcript | Nghe toàn bộ audio ở tốc độ chuẩn; so transcript từng câu, tên riêng/số liệu, ngắt câu và speaker | Audio rõ, âm lượng cân bằng; transcript trùng nội dung; transcript EN/VI đúng câu; dấu câu và phân đoạn hỗ trợ nghe hiểu. |
| ENG-05 | Tốc độ chậm | So nghe chuẩn/chậm trên cùng đoạn, có phát lại và tua | Giảm tốc không đổi cao độ quá mức làm méo âm; nội dung và vị trí câu vẫn đồng bộ; nút hiển thị đúng trạng thái. |
| ENG-06 | Bài điền từ | Thử đáp án chính thức và các biến thể hợp lý: hoa/thường, khoảng trắng, dấu câu, contractions, chính tả Anh-Anh/Mỹ theo quy định | Chấm theo quy tắc được công bố; không chấp nhận biến thể làm đổi nghĩa/sai chính tả; không bác đáp án tương đương hợp lệ nếu rubric cho phép. |
| ENG-07 | Bài xếp từ | Kiểm tra câu có contraction, dấu câu, từ lặp và nhiều thứ tự hợp ngữ pháp | Token đầy đủ, không thiếu/thừa; đáp án chuẩn khớp; nếu tồn tại nhiều trật tự đúng thì rubric/backend xử lý công bằng hoặc dữ liệu được sửa để chỉ còn một đáp án. |
| ENG-08 | Bài chọn ảnh | Đối chiếu mô tả nghe với ảnh, bao gồm chi tiết phân biệt giữa distractor | Chỉ ảnh đúng thể hiện đủ các chi tiết ngôn ngữ; không dùng khác biệt ngoài mục tiêu (màu, độ rõ, kích thước) để lộ đáp án. |
| ENG-09 | Shadowing/phát âm | Người chấm nghe mẫu và bản ghi sinh viên; thử các giọng, tốc độ và thiết bị khác nhau | Tiêu chí phản hồi tập trung vào âm mục tiêu/độ dễ hiểu; không phạt giọng vùng miền hợp lệ; rubric và thang điểm nhất quán; phản hồi chỉ ra cách cải thiện cụ thể. |
| ENG-10 | Roleplay | Chạy hội thoại với nhiều mức phát âm và lỗi nhỏ; nghe lại từng lượt | Prompt nêu rõ vai, mục tiêu và lượt cần nói; câu trả lời được đánh giá theo nội dung và khả năng giao tiếp; điểm không chỉ phụ thuộc một giọng chuẩn duy nhất. |
| ENG-11 | Feedback và đáp án | Trả lời đúng/sai ở từng dạng bài và mở kết quả | Giải thích ngắn gọn chỉ ra bằng chứng/cấu trúc liên quan; không chỉ báo màu hoặc “sai”; đáp án hiển thị không mâu thuẫn với audio, transcript hay điểm. |
| ENG-12 | Bản dịch tiếng Việt | Đối chiếu hướng dẫn, từ vựng, transcript và feedback tiếng Việt | Bản dịch tự nhiên, đúng ngữ cảnh kiến trúc/đời sống sinh viên; thuật ngữ dùng nhất quán; bản dịch hỗ trợ học chứ không tiết lộ đáp án ngoài chủ đích. |
| ENG-13 | Tính tiếp cận bài nghe/nói | Thử loa nhỏ/tai nghe, môi trường yên tĩnh/ồn vừa; ghi âm trên thiết bị khác nhau | Có chỉ dẫn nghe/ghi âm dễ hiểu; người học biết khi nào được phát lại/nộp; không đánh giá sai vì giao diện không báo đang ghi hoặc mic bị chặn. |
| ENG-14 | Tiến bộ học tập | Làm pre-check và post-check cùng mục tiêu nhưng câu hỏi khác tương đương; xem đề xuất kế tiếp | Đề xuất liên quan kỹ năng yếu và trình độ; tiến độ thể hiện năng lực thực tế; câu lặp không tạo cảm giác tăng điểm giả. |

### Rubric tham khảo cho hội đồng chấm nội dung

Chấm từng tiêu chí từ 1 đến 5: 1 = không đạt/có lỗi nghiêm trọng; 2 = cần sửa nhiều; 3 = đạt mức dùng được nhưng còn điểm cần cải thiện; 4 = tốt; 5 = rất tốt, nhất quán và có thể dùng làm mẫu. Hội đồng nên yêu cầu 4/5 trở lên ở độ chính xác ngôn ngữ, tính đúng của đáp án và công bằng khi chấm nói; lỗi làm đổi đáp án hoặc dạy sai kiến thức là lỗi chặn phát hành.

| Tiêu chí | Trọng số gợi ý |
|---|---:|
| Độ chính xác ngôn ngữ và đáp án | 25% |
| Mục tiêu, độ khó và phù hợp trình độ | 20% |
| Chất lượng audio, transcript và đồng bộ | 15% |
| Tính rõ ràng/công bằng của câu hỏi và cách chấm | 20% |
| Giá trị feedback và khả năng giúp tự sửa lỗi | 10% |
| Trải nghiệm, khả năng tiếp cận và hướng dẫn | 10% |

## 7. Bổ sung luồng kiểm thử theo màn hình

| ID | Tiền điều kiện | Bước thực hiện | Kết quả mong đợi |
|---|---|---|---|
| FLOW-01 | Sinh viên có topic, bài học và pathway | Trang chủ → Học tập → chọn Học theo lộ trình → topic → roadmap → lesson → stage → bài nghe/nói → kết quả → quay về roadmap | Breadcrumb/quay lại đúng cấp; lesson và stage không lẫn topic; trạng thái hoàn tất được cập nhật trên roadmap sau khi quay về. |
| FLOW-02 | Sinh viên có topic tự chọn | Trang chủ → Học tập → Học tự chọn → tìm/lọc topic → chi tiết → danh sách bài nghe → làm bài → kết quả → thử lại → Tiến độ | Search/filter không mất khi quay lại theo thiết kế; kết quả bài mới phản ánh ở dashboard/lịch sử; retry không ghi nhầm attempt cũ. |
| FLOW-03 | Có attempt nói đã lưu | Cá nhân → thông tin micro → đóng → đổi mật khẩu (hủy) → hủy đăng xuất → Tiến độ → mở chi tiết lượt nói/phát audio | Mỗi sheet/dialog đóng đúng lớp; không đổi dữ liệu khi hủy; audio attempt thuộc đúng lượt. |
| FLOW-04 | Lộ trình có nhiều bước và timer | Vào stage flow, chờ countdown; chủ động mở bước; quay lại giữa bước; hoàn tất kỹ năng | Countdown không mở trùng step; không thể hoàn tất stage trước các bước bắt buộc; tiến độ tổng kết phản ánh chính xác từng bước. |
| FLOW-05 | Có dữ liệu ngày trước và hôm nay, timezone UTC+7 | Mở tiến độ quanh thời điểm qua ngày; chọn từng ngày và so với timestamp API | Nhóm hôm nay/hôm qua/ngày cụ thể dùng local time nhất quán; không đếm attempt lệch ngày do UTC; điểm tổng hợp khớp lịch sử. |

## 8. Điểm cần xác minh khi nghiệm thu app hiện tại

Đây là phát hiện từ lần đọc mã nguồn và ảnh chụp có sẵn, cần xác nhận trên bản chạy và chốt yêu cầu trước khi kết luận lỗi:

| Mã | Quan sát | Tác động cần kiểm tra | Nghiệm thu đề xuất |
|---|---|---|---|
| OBS-01 | `MainNavigationScreen` truyền `ProgressScreen(onViewHistory: () {})` | Hành động xem lịch sử từ Tiến độ có thể không mở `PracticeHistoryScreen` | Thử bấm mọi lối vào lịch sử; nếu không có điều hướng thì sửa và chạy lại PROG-03…09. |
| OBS-02 | Một mục tên hiển thị ở Hồ sơ có `onTap: () {}` | Có thể trông như một chức năng chỉnh sửa nhưng không thực hiện gì | Xác nhận đây là thông tin chỉ đọc hay phải chỉnh sửa; nếu chỉ đọc, bỏ affordance điều hướng; nếu chỉnh sửa, cần form/lưu/validation. |
| OBS-03 | Một số nút phụ trong các màn bài nghe có callback rỗng | Có thể là nút tra từ/ngữ pháp chưa triển khai hoặc control trang trí | Liệt kê toàn bộ control có biểu tượng/tên tương tác; mỗi control phải thao tác được hoặc được hiển thị rõ là chưa khả dụng. |
| OBS-04 | Một số màn có dữ liệu prototype/fallback; topic detail đồng bộ định kỳ | Có nguy cơ sinh viên làm bài demo hoặc UI thay nội dung giữa phiên | Kiểm tra badge/môi trường demo, không gửi demo attempt như bài thật; khi server cập nhật, không làm mất câu trả lời đang làm. |
| OBS-05 | Ảnh chụp có sẵn cho thấy màn Tiến độ từng hiển thị vùng nội dung trắng trong khi thanh tab vẫn hiện | Có thể là trạng thái loading/error, ảnh chụp dở hoặc lỗi render | Mở Tiến độ trên bản chạy với dữ liệu có/không có mạng; xác nhận loading kết thúc, có empty/error state và nội dung không bị che. |

## 9. Cách ghi nhận kết quả chạy ca

Với mỗi ID, ghi: `Pass/Fail/Blocked/Not run`, build/commit, OS và kích thước màn hình, tài khoản dữ liệu kiểm thử, bước gây lỗi, kết quả thực tế, ảnh/video/log, request ID/API status nếu có, mức độ ảnh hưởng, người xác nhận tiếng Anh (cho ENG-*), và liên kết bug. Không đánh dấu Pass nếu chỉ thấy màn hình mở được mà chưa xác nhận dữ liệu lưu/điểm/tiến độ ở server.
