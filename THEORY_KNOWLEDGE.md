# 📖 TÀI LIỆU CHUYÊN SÂU: CƠ CHẾ PHÂN QUYỀN LINUX & BẢO MẬT HỆ THỐNG
## Chuyên Đề: Nguyên Tắc Đặc Quyền Tối Thiểu (Least Privilege) & Quản Trị Phân Quyền Bát Phân (Octal)

---

## PHẦN 1: KIẾN TRÚC LƯU TRỮ & METADATA CỦA HỆ THỐNG TẬP TIN LINUX

### 1.1. Inode và cấu trúc phân quyền trên đĩa cứng
Trong Linux (đặc biệt là các hệ thống tệp ext4, xfs, btrfs), mọi tệp tin và thư mục không chỉ chứa dữ liệu thô (raw data) mà còn được định danh bởi một cấu trúc dữ liệu gọi là **Inode (Index Node)**.
Inode lưu trữ toàn bộ thông tin mô tả (**Metadata**) của tệp tin, bao gồm:
- Loại tệp (Regular file `-`, Directory `d`, Symbolic link `l`, Socket `s`,...).
- Mã định danh người sở hữu (**UID - User ID**).
- Mã định danh nhóm sở hữu (**GID - Group ID**).
- Chuỗi bit phân quyền (**File Permissions / Mode bits**).
- Thời gian truy cập, sửa đổi (`atime`, `mtime`, `ctime`).
- Con trỏ trỏ tới các khối dữ liệu (Data Blocks) trên ổ đĩa.

> **Điểm mấu chốt:** Tên file không được lưu trong inode của chính nó, mà được lưu trong khối dữ liệu của thư mục cha. Quyền xóa hoặc đổi tên một file thực chất phụ thuộc vào quyền **Write (`w`)** trên thư mục cha, chứ không phụ thuộc vào quyền của bản thân file đó!

---

## PHẦN 2: MÔ HÌNH PHÂN QUYỀN KINH ĐIỂN POSIX (UGO MODEL)

Hệ thống phân quyền Linux chia quyền hạn trên mỗi đối tượng thành 3 nhóm độc lập:

```text
    ┌────────────────┬────────────────┬────────────────┐
    │  u (User/Owner)│   g (Group)    │   o (Others)   │
    ├────────────────┼────────────────┼────────────────┤
    │  r   w   x     │  r   w   x     │  r   w   x     │
    │  4   2   1     │  4   2   1     │  4   2   1     │
    └────────────────┴────────────────┴────────────────┘
```

### 2.1. Phân biệt bản chất của 3 quyền cơ bản trên File vs Directory

| Quyền | Giá trị | Đối với File (Tập tin) | Đối với Directory (Thư mục) |
| :---: | :---: | :--- | :--- |
| **`r`** (Read) | **4** | Mở và đọc nội dung văn bản / nhị phân bên trong file. | Cho phép chạy lệnh `ls` để đọc danh sách tên các file/thư mục con. |
| **`w`** (Write) | **2** | Chỉnh sửa, ghi thêm hoặc ghi đè nội dung file. | Cho phép tạo file mới, xóa file cũ, hoặc đổi tên file bên trong thư mục. |
| **`x`** (Execute) | **1** | Cho phép hệ điều hành nạp và thực thi file như một chương trình. | Cho phép "bước vào" thư mục (`cd`) và truy xuất metadata của các file con. |

> [!WARNING]
> **Cạm bẫy thường gặp:** Nếu thư mục có quyền `r` nhưng KHÔNG có quyền `x`, người dùng gõ `ls` vẫn thấy tên file, nhưng khi gõ `cd` vào thư mục hoặc `cat` xem nội dung file thì sẽ bị báo lỗi `Permission denied`!

---

## PHẦN 3: GIẢI MÃ TOÁN HỌC MÃ PHÂN QUYỀN `750`

Mã phân quyền trong lệnh `chmod 750` được tính toán dựa trên hệ bát phân (Octal - cơ số 8), tương ứng với biểu diễn nhị phân (Binary):

$$\mathbf{750}_{8} = \underbrace{[111]_2}_{\mathbf{7}} \quad \underbrace{[101]_2}_{\mathbf{5}} \quad \underbrace{[000]_2}_{\mathbf{0}}$$

### 3.1. Phân tích chi tiết từng chữ số:
1. **Chữ số thứ nhất: `7` (Dành cho Owner `quickbite`)**
   - Phép tính: $4 (\text{Read}) + 2 (\text{Write}) + 1 (\text{Execute}) = 7$
   - Ký hiệu: `rwx`
   - **Ý nghĩa:** Tiến trình dịch vụ QuickBite có toàn quyền quản lý thư mục: tự động sinh file log, ghi cache, cập nhật file jar khi deploy bản mới, dọn dẹp file tạm.

2. **Chữ số thứ hai: `5` (Dành cho Group `quickbite`)**
   - Phép tính: $4 (\text{Read}) + 0 (\text{No Write}) + 1 (\text{Execute}) = 5$
   - Ký hiệu: `r-x`
   - **Ý nghĩa:** Các kỹ sư vận hành hoặc công cụ giám sát (Monitoring/Prometheus/Logstash) nằm trong group `quickbite` có thể duyệt thư mục, đọc file log và cấu hình để kiểm tra, nhưng **bị tước quyền ghi/sửa** nhằm tránh vô tình làm sai lệch mã nguồn.

3. **Chữ số thứ ba: `0` (Dành cho Others - Toàn bộ người dùng khác)**
   - Phép tính: $0 + 0 + 0 = 0$
   - Ký hiệu: `---`
   - **Ý nghĩa:** Cấm hoàn toàn mọi tương tác. Các tài khoản người dùng bình thường, tài khoản khách hoặc tiến trình không liên quan không thể nhìn thấy, không thể mở và không thể bước vào thư mục này.

---

## PHẦN 4: SO SÁNH CÁC MỨC PHÂN QUYỀN PHỔ BIẾN TRONG DEVOPS

| Quyền | Ký hiệu | Đánh giá an toàn | Trường hợp sử dụng chuẩn |
| :---: | :---: | :---: | :--- |
| **`750`** | `drwxr-x---` | **Rất An Toàn** | **Thư mục ứng dụng Backend, Microservices, file cấu hình nhạy cảm.** |
| **`755`** | `drwxr-xr-x` | **Trung Bình** | Thư mục chứa tài nguyên tĩnh public (Web assets, Nginx HTML root). |
| **`700`** | `drwx------` | **Tối Đa** | Thư mục riêng tư cá nhân (`~/.ssh`, GPG keys, SSL Private Key). |
| **`644`** | `-rw-r--r--` | **Trung Bình** | Tệp tin cấu hình không nhạy cảm, tài liệu tĩnh. |
| **`600`** | `-rw-------` | **Rất An Toàn** | Khóa bí mật (`id_rsa`, `.env` chứa mật khẩu production). |
| **`777`** | `drwxrwxrwx` | **NGUY HIỂM CỰC ĐỘ** | **TUYỆT ĐỐI CẤM** trong Production. Bất kỳ ai cũng có thể chèn mã độc hoặc xóa trắng dữ liệu. |

---

## PHẦN 5: NGUYÊN TẮC ĐẶC QUYỀN TỐI THIỂU (LEAST PRIVILEGE - PoLP)

### 5.1. Rủi ro khi chạy ứng dụng bằng quyền `root`
Nếu một ứng dụng Java Spring Boot chạy trực tiếp dưới quyền `root`:
- Nếu hacker khai thác được một lỗ hổng thực thi mã từ xa (RCE) như Log4Shell hay Spring4Shell, hacker sẽ ngay lập tức thừa hưởng quyền `root`.
- Từ đó, hacker có thể xóa toàn bộ ổ cứng (`rm -rf /`), cài cắm rootkit, đánh cắp mật khẩu hệ thống (`/etc/shadow`), hoặc biến máy chủ thành botnet.

### 5.2. Giải pháp phòng thủ đa tầng:
1. **Dedicated Service Account:** Tạo tài khoản dịch vụ riêng biệt (`quickbite`) chỉ phục vụ chạy service đó.
2. **System Account Flag (`-r`):** Cấp UID hệ thống (< 1000) và không tự tạo thư mục `/home`.
3. **No Login Shell (`-s /bin/false`):** Ngăn chặn hoàn toàn việc ai đó dùng tài khoản này để đăng nhập vào Terminal.
4. **Least Privilege Filesystem (`750`):** Cô lập dữ liệu và mã nguồn ứng dụng khỏi các tiến trình khác.

---

## PHẦN 6: CHUẨN PHÂN CẤP HỆ THỐNG TẬP TIN LINUX (FHS)

Vì sao thư mục ứng dụng lại đặt tại **`/opt/quickbite`**?
- **`/opt` (Optional Add-on Applications):** Nơi quy ước lưu trữ các gói phần mềm độc lập của bên thứ ba không phụ thuộc vào trình quản lý gói của hệ điều hành.
- **`/var/log`:** Nơi lưu trữ nhật ký hoạt động hệ thống và ứng dụng.
- **`/etc`:** Nơi chứa các file cấu hình hệ thống trên toàn máy chủ.
- **`/usr/local`:** Nơi chứa các phần mềm do quản trị viên biên dịch từ mã nguồn (source code).
