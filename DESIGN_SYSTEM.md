# DESIGN_SYSTEM.md

> **Mục đích:** Quy định ngôn ngữ thiết kế dùng chung cho ứng dụng mobile Flutter dành cho sinh viên và website quản trị React của hệ thống “Xây dựng hệ thống giao tiếp tiếng Anh cơ bản cho sinh viên Kiến trúc”. Đây là nguồn tham chiếu về màu sắc, kiểu chữ, khoảng cách, bo góc, thành phần giao diện và nguyên tắc trải nghiệm.  
> **Trạng thái:** Bản đề xuất ban đầu — **chủ dự án chưa duyệt bảng màu/phong cách** (quyết định 2026-10-15). Cần đối chiếu với `PRD_v1.2.md` và có thể tinh chỉnh sau khi dựng prototype.

## 1. Định hướng thiết kế

### 1.1. Tên phong cách

**Candy Pop × Creative Studio** — tươi sáng, vui nhộn, thân thiện và có cá tính sáng tạo của sinh viên Kiến trúc.

- **Tươi sáng, bắt mắt:** nền sáng, các màu nhấn rõ ràng và những điểm màu có chủ đích.
- **Dễ thương vừa phải:** minh họa thân thiện, icon mềm mại, microcopy tích cực; tránh biến giao diện thành sản phẩm dành riêng cho trẻ em.
- **Hiện đại, có tính học thuật:** bố cục gọn gàng, thứ bậc thông tin rõ, nội dung bài học dễ đọc.
- **Khuyến khích quay lại học:** thể hiện mục tiêu nhỏ, tiến độ, streak và huy hiệu một cách tích cực; không tạo cảm giác tội lỗi khi người học bỏ lỡ một ngày.
- **Nhất quán đa nền tảng:** dùng chung tên token và ý nghĩa màu giữa Flutter mobile app và React admin website, nhưng dùng component theo chuẩn riêng của từng nền tảng.

### 1.2. Nguyên tắc cốt lõi

1. **Nội dung học là trung tâm.** Trang trí không được cạnh tranh với câu hỏi, transcript, audio, câu trả lời hoặc phản hồi.
2. **Một màn hình, một hành động chính.** Mỗi màn hình ưu tiên một CTA chính dễ nhận biết.
3. **Màu nhấn có mục đích.** Không dùng tất cả màu nổi cùng lúc; thông thường mỗi màn hình chỉ có một màu CTA chính và một màu nhấn phụ.
4. **Vui vẻ nhưng không gây áp lực.** Phản hồi sai phải hướng dẫn người học sửa, không chế giễu hay làm họ xấu hổ.
5. **Khả năng đọc và tiếp cận quan trọng hơn trang trí.** Không dùng màu sắc làm dấu hiệu duy nhất cho trạng thái hoặc kết quả.

## 2. Bảng màu đề xuất

Bảng màu **Candy Pop × Creative Studio** dưới đây là **bản nháp đề xuất, chưa được chủ dự án duyệt**; không được coi là chính thức cho đến khi chủ dự án xác nhận. Trong lúc chờ, chỉ dùng để dựng prototype/khung, tập trung token ở một nơi để đổi dễ; không tự ý tạo bảng màu khác trong từng màn hình và không hoàn thiện giao diện cuối trước khi được duyệt.

### 2.1. Màu thương hiệu và màu nhấn

| Token | HEX | Vai trò |
|---|---|---|
| `color.brand.primary` | `#7657E8` | Tím chủ đạo: CTA chính, liên kết quan trọng, trạng thái đang chọn |
| `color.brand.primaryHover` | `#6242D2` | Trạng thái hover trên web hoặc khi tương tác phù hợp |
| `color.brand.primaryPressed` | `#5134B8` | Trạng thái nhấn |
| `color.brand.primarySoft` | `#EEE9FF` | Nền nhẹ cho thẻ hoặc khu vực được chọn |
| `color.brand.secondary` | `#35C9B3` | Xanh mint: tiến độ, thành công nhẹ, nội dung phụ tích cực |
| `color.brand.secondarySoft` | `#DDF8F2` | Nền mint nhạt |
| `color.accent.coral` | `#FF7188` | Điểm nhấn vui nhộn, mascot, lời khen hoặc huy hiệu |
| `color.accent.yellow` | `#FFD166` | Sao, XP, phần thưởng và các chi tiết cần thu hút chú ý |
| `color.accent.blue` | `#56B8FF` | Nhãn thông tin, nội dung nghe/nói hoặc minh họa phụ |

### 2.2. Màu nền và nội dung

| Token | HEX | Vai trò |
|---|---|---|
| `color.background` | `#F8F7FF` | Nền tổng thể app, hơi ánh tím và không quá chói |
| `color.surface` | `#FFFFFF` | Thẻ, modal, bottom sheet và vùng nội dung |
| `color.surface.subtle` | `#F1EEFF` | Khu vực phụ, thẻ nổi bật nhẹ |
| `color.border` | `#E6E2F0` | Viền input, thẻ và đường phân cách |
| `color.text.primary` | `#292544` | Nội dung chính, tiêu đề |
| `color.text.secondary` | `#69657D` | Mô tả, metadata, nội dung phụ |
| `color.text.disabled` | `#9692A5` | Nội dung bị vô hiệu hóa; vẫn cần đảm bảo dễ nhận biết |
| `color.icon` | `#514C68` | Icon mặc định trên nền sáng |

### 2.3. Màu trạng thái

| Token | HEX | Vai trò |
|---|---|---|
| `color.status.success` | `#18866B` | Hoàn thành, đáp án đúng, thao tác thành công |
| `color.status.successSoft` | `#DDF7EE` | Nền trạng thái thành công |
| `color.status.warning` | `#9A6500` | Cần chú ý, sắp hết thời gian |
| `color.status.warningSoft` | `#FFF2CC` | Nền cảnh báo nhẹ |
| `color.status.error` | `#C83D55` | Lỗi nhập liệu, lỗi thao tác, đáp án sai khi cần chỉ rõ |
| `color.status.errorSoft` | `#FFE6EB` | Nền lỗi nhẹ |
| `color.status.info` | `#246CB5` | Thông tin và hướng dẫn |
| `color.status.infoSoft` | `#E4F2FF` | Nền thông tin nhẹ |

**Quy tắc tương phản:** Không đặt chữ trắng nhỏ trên nền vàng `#FFD166`, mint sáng hoặc coral sáng. Trên các màu nhấn sáng, ưu tiên chữ `#292544` hoặc màu chữ tối đã được kiểm tra tương phản. Chữ trắng chỉ dùng trên màu nền đậm khi đã kiểm tra độ tương phản thực tế.

## 3. Quy tắc sử dụng màu

- CTA chính: nền tím `#7657E8`, chữ trắng nếu đạt chuẩn tương phản; nếu chưa đạt, dùng chữ tối hoặc điều chỉnh sắc độ đậm hơn.
- CTA phụ: nền trắng, viền tím nhạt, chữ tím đậm.
- Nền mặc định: `color.background`; bề mặt nội dung: `color.surface`.
- Tím biểu thị hành động hoặc lựa chọn chính; mint biểu thị tiến độ/tích cực; coral và vàng là màu điểm nhấn, không phải màu phủ nền lớn.
- Màu trạng thái phải đi cùng nhãn, icon hoặc nội dung giải thích. Ví dụ: dấu kiểm + “Chính xác”, không chỉ đổi đáp án thành màu xanh.
- Không dùng coral cho mọi nút quan trọng và không dùng vàng cho đoạn văn dài.
- Tránh gradient rực rỡ làm nền toàn màn hình. Gradient chỉ được dùng làm điểm nhấn nhỏ nếu có lý do thiết kế rõ ràng.
- Website quản trị ưu tiên màu trung tính và mật độ thông tin cao hơn app sinh viên; chỉ sử dụng màu thương hiệu ở CTA, trạng thái và điều hướng cần thiết.

## 4. Typography — kiểu chữ

- Ưu tiên **Be Vietnam Pro** nếu có thể nhúng và phân phối hợp lệ; nếu không, dùng font hệ thống dễ đọc.
- Nội dung tiếng Anh phải hiển thị tốt dấu câu, IPA/ký hiệu phiên âm và các ký tự đặc biệt.
- Không dùng quá hai họ font trong cùng sản phẩm.
- Tránh dùng font viết tay hoặc display font cho nội dung bài học, transcript, câu hỏi và phản hồi dài.

### 4.1. Thang kiểu chữ tham chiếu

| Token | Kích thước | Độ đậm | Dùng cho |
|---|---:|---|---|
| `type.display` | 30 px | 700 | Lời chào hoặc hero trên màn hình chính; dùng tiết chế |
| `type.heading1` | 26 px | 700 | Tiêu đề màn hình lớn |
| `type.heading2` | 22 px | 700 | Tiêu đề khu vực |
| `type.heading3` | 18 px | 600–700 | Tiêu đề thẻ hoặc bài học |
| `type.bodyLarge` | 16 px | 400–500 | Hướng dẫn hoặc nội dung cần tập trung |
| `type.body` | 14–16 px | 400 | Nội dung chính; không nhỏ hơn 14 px nếu có thể |
| `type.label` | 14 px | 600 | Nhãn, nút, trường nhập liệu |
| `type.caption` | 12 px | 400–500 | Metadata phụ; không dùng cho nội dung quan trọng |

- Line-height cho đoạn văn nên khoảng `1.4–1.6` lần kích thước chữ.
- Không truyền đạt lời giải hoặc chỉ dẫn quan trọng chỉ bằng chữ cỡ caption.
- Cho phép phóng to chữ và nội dung xuống dòng, đặc biệt trên mobile.

## 5. Spacing, layout và hình dạng

Dùng hệ thống khoảng cách theo bội số 4 px để tạo nhịp điệu nhất quán.

| Token | Giá trị | Dùng cho |
|---|---:|---|
| `space.1` | 4 px | Khoảng cách rất nhỏ giữa icon và nhãn |
| `space.2` | 8 px | Thành phần gần nhau |
| `space.3` | 12 px | Khoảng cách trong nhóm |
| `space.4` | 16 px | Padding cơ bản |
| `space.5` | 20 px | Khoảng cách giữa các nhóm |
| `space.6` | 24 px | Khoảng cách giữa các khu vực |
| `space.8` | 32 px | Khoảng cách khu vực lớn |
| `space.10` | 40 px | Khoảng trống lớn, dùng có chọn lọc |

### 5.1. Bo góc

| Token | Giá trị | Dùng cho |
|---|---:|---|
| `radius.small` | 8 px | Badge nhỏ, trường nhỏ |
| `radius.medium` | 12 px | Input, nút phụ |
| `radius.card` | 16 px | Thẻ bài học và thẻ tiến độ |
| `radius.large` | 20 px | Thẻ nổi bật, bottom sheet |
| `radius.pill` | 999 px | Chip, badge hoặc nút dạng viên khi phù hợp |

- Dùng bo góc mềm để tạo cảm giác thân thiện, nhưng không bo mọi thành phần giống nhau.
- Không dùng bóng đổ dày hoặc nhiều lớp. Ưu tiên đường viền nhẹ và phân cấp nền.
- Bảo đảm vùng bấm đủ lớn: mục tiêu khoảng 44 × 44 px trở lên trên mobile khi có thể.

## 6. Thành phần giao diện

### 6.1. Button

- Mỗi màn hình có tối đa một CTA chính nổi bật nhất trong vùng nhìn chính.
- Nút chính: nền `color.brand.primary`, chữ rõ ràng, chiều cao mục tiêu khoảng 48–52 px trên mobile.
- Nút phụ: nền surface, viền border, chữ brand primary.
- Nút nguy hiểm (xóa, khóa tài khoản): dùng màu trạng thái error và cần xác nhận với hành động có hậu quả đáng kể.
- Trạng thái cần được thiết kế: mặc định, hover (web), pressed, focus, disabled và loading.
- Loading phải ngăn gửi lặp và có nhãn/trạng thái rõ ràng.
- Nhãn nút dùng động từ cụ thể: “Bắt đầu luyện nghe”, “Kiểm tra đáp án”, “Luyện lại”; tránh nhãn mơ hồ như “OK” khi có thể viết rõ hơn.

### 6.2. Cards

- Dùng card cho bài luyện tập, chủ đề, tiến độ, streak và đề xuất bài tiếp theo.
- Mỗi card nên có tiêu đề rõ, mô tả ngắn và một hành động hoặc đích nhấn chính.
- Dùng màu pastel làm nền phụ, không dùng nhiều card có màu bão hòa mạnh liền nhau.
- Không làm cả card và nút bên trong cùng tranh giành sự chú ý; xác định rõ vùng tương tác.

### 6.3. Inputs và lựa chọn đáp án

- Có label cố định; placeholder chỉ là ví dụ, không thay thế label.
- Trạng thái focus phải nhìn thấy rõ bằng viền và/hoặc vòng focus.
- Lỗi phải giải thích cách sửa, đặt gần trường tương ứng.
- Đáp án đúng/sai có icon hoặc nhãn cùng màu; cho phép đọc và phân biệt mà không phụ thuộc màu.
- Vùng chọn đáp án đủ lớn để thao tác trên màn hình điện thoại.

### 6.4. Chips, badges và progress

- Chip dùng cho lọc chủ đề, cấp độ hoặc loại bài luyện.
- Badge dùng tiết chế cho cấp độ, streak, XP và trạng thái hoàn thành.
- Thanh tiến độ cần có nhãn hoặc giá trị, ví dụ “3/5 câu”; không chỉ dùng một thanh màu.
- Không biến mọi chỉ số thành gamification. Ưu tiên chỉ số giúp sinh viên hiểu rõ mình đã học gì và nên làm gì tiếp theo.

### 6.5. Audio và speaking controls

- Nút phát audio phải dễ nhận ra, có trạng thái đang phát/tạm dừng và hỗ trợ phát lại khi cần.
- Nút ghi âm phải thể hiện rõ trạng thái sẵn sàng, đang ghi, đang xử lý, đã ghi xong và lỗi quyền microphone.
- Khi đang ghi âm, cung cấp chỉ báo trạng thái không chỉ dựa vào màu; dùng icon, chữ và/hoặc thời lượng.
- Xin quyền microphone đúng thời điểm, giải thích mục đích và cung cấp cách xử lý khi quyền bị từ chối.
- Không tuyên bố hệ thống chấm phát âm chính xác ở cấp âm vị nếu backend chỉ cung cấp transcript hoặc đánh giá tổng quát.

## 7. Minh họa, icon và mascot

- Phong cách minh họa: hình khối đơn giản, nét mềm, vui vẻ; có thể lấy cảm hứng từ bản vẽ, giấy note, mô hình kiến trúc và vật dụng học tập.
- Icon ưu tiên cùng một bộ icon nhất quán; không trộn nhiều phong cách outline/filled khác nhau trong cùng khu vực.
- Mascot là yếu tố tùy chọn, xuất hiện ở màn hình chào mừng, trạng thái trống, lời khen hoặc hướng dẫn; không che nội dung bài học.
- Tránh nhồi nhiều sticker, emoji hoặc hình minh họa vào màn hình luyện nghe/nói vì có thể gây mất tập trung.
- Khi người học trả lời sai, minh họa và lời nhắn nên động viên, không chê bai.

## 8. Gamification và động lực học tập

Gamification phải hỗ trợ việc học thực chất, không thay thế chất lượng bài học.

- **Daily goal:** mục tiêu ngắn, khả thi, ví dụ hoàn thành một bài luyện trong ngày; có thể cấu hình theo năng lực và thời gian.
- **Streak:** thể hiện chuỗi ngày học theo cách tích cực. Không dùng thông báo mang tính trách móc nếu streak bị ngắt.
- **XP và huy hiệu:** trao cho hành vi học có ý nghĩa như hoàn thành bài, luyện lại lỗi cũ hoặc cải thiện kết quả; không thưởng quá mức cho việc bấm nhanh.
- **Phản hồi tiến bộ:** nêu cụ thể điểm người học làm tốt và một việc nên cải thiện tiếp theo.
- **Bước tiếp theo:** sau mỗi phiên luyện, hiển thị một đề xuất tiếp theo phù hợp thay vì một danh sách quá dài.
- **Không dùng dark pattern:** không gây áp lực, tạo cảm giác thất bại hoặc dùng thông báo liên tục để ép người học quay lại.

## 9. Nguyên tắc màn hình app sinh viên

1. **Trang chủ:** chào mừng ngắn gọn, mục tiêu hôm nay, tiếp tục bài học, đề xuất bài tiếp theo và tiến độ gần đây.
2. **Danh sách chủ đề:** phân nhóm rõ ràng theo tình huống giao tiếp; hiển thị độ khó và loại kỹ năng.
3. **Màn hình luyện tập:** tập trung vào một nhiệm vụ; hạn chế thành phần trang trí và điều hướng không cần thiết.
4. **Kết quả:** tổng kết rõ ràng, phản hồi cụ thể, điểm mạnh, điểm cần cải thiện và CTA luyện tiếp.
5. **Lịch sử/tiến độ:** ưu tiên xu hướng dễ hiểu và so sánh theo thời gian; không làm người học hiểu nhầm rằng một điểm số đơn lẻ phản ánh toàn bộ năng lực tiếng Anh.
6. **Trạng thái trống/lỗi:** giải thích điều gì đang xảy ra và đưa ra hành động khắc phục rõ ràng.

## 10. Nguyên tắc website quản trị React

- Cùng token màu, kiểu chữ, khoảng cách và trạng thái với app sinh viên.
- Giao diện ưu tiên hiệu quả công việc, khả năng quét thông tin và thao tác quản trị; giảm mascot, sticker và hiệu ứng trang trí.
- Dùng bảng, bộ lọc, biểu mẫu và dialog theo bố cục nhất quán.
- Các thao tác nguy hiểm như xóa hoặc khóa tài khoản phải phân biệt rõ và có xác nhận phù hợp.
- Trạng thái tài khoản, bài học và nội dung phải có nhãn văn bản bên cạnh màu.
- Bố cục responsive cho màn hình desktop/laptop; nếu có hỗ trợ màn hình nhỏ, ưu tiên các tác vụ cốt lõi thay vì thu nhỏ bảng dữ liệu đến mức khó đọc.

## 11. Accessibility và khả năng sử dụng

- Kiểm tra tương phản chữ/nền theo WCAG 2.2 AA: mục tiêu tối thiểu 4.5:1 cho chữ thường và 3:1 cho chữ lớn; kiểm tra cả trạng thái hover, disabled, error và selected theo ngữ cảnh.
- Không dùng màu làm phương tiện duy nhất để truyền tải thông tin.
- Hỗ trợ bàn phím, focus rõ ràng và thứ tự điều hướng hợp lý trên website.
- Tôn trọng cài đặt tăng cỡ chữ và các tùy chọn trợ năng của nền tảng khi có thể.
- Tránh animation nhấp nháy, chuyển động quá nhiều hoặc hiệu ứng kéo dài. Animation nên ngắn, có mục đích và không cản trở hoàn thành bài.
- Âm thanh phải có điều khiển rõ ràng; không tự phát âm thanh gây bất ngờ.

## 12. Motion và tương tác

- Chuyển trạng thái ngắn, thường khoảng 150–250 ms nếu phù hợp với nền tảng.
- Dùng animation để xác nhận hành động, thể hiện tiến độ hoặc làm rõ thay đổi trạng thái; không dùng để trang trí liên tục.
- Hiệu ứng hoàn thành bài/huy hiệu có thể vui nhộn nhưng phải ngắn, không chặn CTA tiếp theo.
- Tôn trọng tùy chọn giảm chuyển động của hệ điều hành nếu có thể.

## 13. Quy ước triển khai kỹ thuật

### 13.1. Token là nguồn sự thật duy nhất

- Tạo token dùng chung về **tên và ý nghĩa**; không hardcode mã màu tùy ý trong từng màn hình.
- Flutter: tập trung token trong một nơi, ví dụ `lib/core/theme/app_colors.dart`, `app_spacing.dart`, `app_typography.dart` và cấu hình `ThemeData`/`ColorScheme`.
- React: tập trung token trong CSS variables hoặc theme module, ví dụ `src/styles/tokens.css` và theme phù hợp với cấu trúc hiện có.
- Không bắt buộc Flutter và React dùng chung một thư viện component; chúng cần dùng chung quy ước thiết kế và giá trị token.
- Tránh tạo token trùng nghĩa hoặc tên mơ hồ. Nếu cần thêm màu, hãy cập nhật tài liệu trước khi sử dụng rộng rãi.

### 13.2. Tên token gợi ý

```text
color.brand.primary
color.brand.primaryHover
color.brand.primaryPressed
color.brand.primarySoft
color.brand.secondary
color.brand.secondarySoft
color.accent.coral
color.accent.yellow
color.accent.blue
color.background
color.surface
color.surface.subtle
color.border
color.text.primary
color.text.secondary
color.status.success
color.status.warning
color.status.error
color.status.info
space.1 ... space.10
radius.small
radius.medium
radius.card
radius.large
radius.pill
type.display
type.heading1
type.heading2
type.heading3
type.bodyLarge
type.body
type.label
type.caption
```

### 13.3. Giới hạn phạm vi

- Không thêm thư viện UI lớn chỉ để tạo vài nút hoặc card nếu cấu trúc hiện tại không cần.
- Không tái cấu trúc toàn bộ dự án để áp dụng design system; tích hợp từng bước và giữ thay đổi trong phạm vi cần thiết.
- Không thay đổi nghiệp vụ, API hoặc mô hình dữ liệu chỉ vì lý do thẩm mỹ.
- Nếu cần đổi token hoặc thành phần dùng chung, kiểm tra các màn hình đã sử dụng thành phần đó để tránh lỗi giao diện hồi quy.

## 14. Tiêu chí nghiệm thu giao diện

- [ ] Các màn hình dùng token màu thống nhất; không tự phát sinh bảng màu riêng.
- [ ] CTA chính có thứ bậc rõ ràng; màu nhấn không bị sử dụng tràn lan.
- [ ] Nội dung bài học, transcript và phản hồi dễ đọc trên màn hình mobile.
- [ ] Trạng thái loading, empty, error, success và disabled có thiết kế rõ.
- [ ] Đáp án đúng/sai có nhãn hoặc icon, không phụ thuộc riêng vào màu.
- [ ] Các nút và điều khiển audio/microphone dễ nhận biết và có trạng thái tương ứng.
- [ ] Có kiểm tra tương phản cho cặp màu chữ/nền được dùng thực tế.
- [ ] Website quản trị nhất quán về token nhưng ưu tiên tính hiệu quả, không quá trang trí.
- [ ] Gamification khuyến khích tiến bộ và không tạo áp lực hoặc làm xao nhãng việc học.
- [ ] Flutter và React dùng cùng ý nghĩa token, không nhất thiết phải dùng chung component implementation.

## 15. Hướng dẫn cho AI agent

Trước khi triển khai giao diện:

1. Đọc `DESIGN_SYSTEM.md` cùng `PRD_v1.2.md`, `UI_UX.md` và các tài liệu dự án hiện có.
2. Kiểm tra cấu trúc thư mục hiện tại trước khi sửa; không tự tạo lại dự án nếu dự án đã được khởi tạo.
3. Tạo hoặc cập nhật design tokens trước, sau đó áp dụng vào các component dùng chung.
4. Bảng màu Candy Pop × Creative Studio **chưa được duyệt**; chỉ dùng làm bản nháp cho prototype, hỏi chủ dự án trước khi áp dụng diện rộng hoặc chốt giao diện.
5. Ưu tiên hoàn thiện một luồng end-to-end trước; không xây dựng toàn bộ component library phức tạp ngoài phạm vi đồ án.
6. Không tự thêm tính năng nghiệp vụ, màn hình hoặc thư viện ngoài phạm vi PRD chỉ vì thấy phù hợp về thẩm mỹ.
7. Báo rõ những thành phần chưa thể kiểm tra trên thiết bị thật và những quyết định thiết kế đang chờ chủ dự án duyệt.
