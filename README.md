# 📘 TÀI LIỆU THỰC HÀNH & BÁO CÁO LAB: QUẢN TRỊ LINUX CƠ BẢN
## Chủ Đề: Thiết Lập Thư Mục Ứng Dụng & Phân Quyền Sở Hữu Tối Giản (Least Privilege)

> **Môn học:** Quản trị Hệ thống & Triển khai Linux / DevOps  
> **Phiên học:** Session 01 - Exercise 04  
> **Người thực hiện:** Hà Thúc Quốc Hùng  
> **Môi trường thực nghiệm:** Ubuntu 26.04 LTS (WSL 2 trên Windows 11)  
> **Dự án mẫu:** QuickBite Application (`user-service`)

---

## 📑 MỤC LỤC
1. [Bối Cảnh Dự Án & Lý Thuyết Nền Tảng](#1-bối-cảnh-dự-án--lý-thuyết-nền-tảng)
2. [Phân Tích Chuyên Sâu: Cơ Chế Phân Quyền Trong Linux](#2-phân-tích-chuyên-sâu-cơ-chế-phân-quyền-trong-linux)
3. [Hướng Dẫn Thực Hành Từng Bước (Lab Steps)](#3-hướng-dẫn-thực-hành-từng-bước-lab-steps)
4. [Tự Động Hóa Với Shell Script (`setup-dirs.sh`)](#4-tự-động-hóa-với-shell-script-setup-dirssh)
5. [Kiểm Thử & Đánh Giá Kết Quả Thực Nghiệm](#5-kiểm-thử--đánh-giá-kết-quả-thực-nghiệm)
6. [Cấu Trúc Thư Mục Nộp Bài](#6-cấu-trúc-thư-mục-nộp-bài)
7. [Góc Mở Rộng & Câu Hỏi Ôn Tập](#7-góc-mở-rộng--câu-hỏi-ôn-tập)

---

## 1. Bối Cảnh Dự Án & Lý Thuyết Nền Tảng

### 1.1. Bài toán thực tế
Trong quy trình triển khai ứng dụng Spring Boot (như `user-service` thuộc hệ thống QuickBite), file thực thi `.jar` và file cấu hình `application.yml` thường chứa các thông tin nhạy cảm:
- Chuỗi kết nối và mật khẩu Database (PostgreSQL, MySQL).
- Khóa bí mật ký token (JWT Secret, API Keys).
- Thông tin kết nối các dịch vụ nội bộ (Message Broker, Redis Cache).

Nếu người quản trị máy chủ lưu trữ file này trong thư mục lỏng lẻo hoặc gán quyền mặc định, bất kỳ tài khoản người dùng nào đăng nhập vào máy chủ cũng có thể đọc trộm các cấu hình mật này.

### 1.2. Nguyên tắc đặc quyền tối thiểu (Principle of Least Privilege - PoLP)
- **Định nghĩa:** Mỗi tiến trình, dịch vụ hoặc người dùng chỉ được cấp đúng những quyền hạn tối thiểu cần thiết để hoàn thành công việc của mình, không hơn không kém.
- **Áp dụng:** 
  - Ứng dụng không chạy dưới quyền `root` (để tránh rủi ro nếu ứng dụng bị khai thác lỗ hổng RCE thì hacker sẽ kiểm soát toàn bộ máy chủ).
  - Ứng dụng chạy dưới tài khoản dịch vụ chuyên biệt (`quickbite`).
  - Thư mục chứa mã nguồn chỉ mở quyền cho tài khoản `quickbite`, hoàn toàn cô lập với mọi người dùng thông thường khác (`others`).

---

## 2. Phân Tích Chuyên Sâu: Cơ Chế Phân Quyền Trong Linux

### 2.1. Mô hình đối tượng UGO (User - Group - Others)
Hệ điều hành Linux chia quyền hạn trên mỗi file và thư mục thành 3 nhóm đối tượng riêng biệt:
- **`u` (User / Owner):** Tài khoản sở hữu trực tiếp tệp tin hoặc thư mục.
- **`g` (Group):** Nhóm người dùng cùng sở hữu và chia sẻ quyền hạn trên tệp tin.
- **`o` (Others):** Toàn bộ các tài khoản còn lại tồn tại trên hệ thống.

### 2.2. Bảng quy đổi hệ bát phân (Octal Notation)
Mỗi nhóm đối tượng được đại diện bởi 3 bit nhị phân, quy đổi sang hệ số từ `0` đến `7`:

| Ký hiệu | Tên quyền | Giá trị số | Ý nghĩa đối với File | Ý nghĩa đối với Directory |
| :---: | :--- | :---: | :--- | :--- |
| **`r`** | Read | **4** | Đọc nội dung file | Liệt kê danh sách file bên trong (`ls`) |
| **`w`** | Write | **2** | Chỉnh sửa, ghi đè nội dung file | Tạo mới, đổi tên hoặc xóa file trong thư mục |
| **`x`** | Execute | **1** | Chạy file như một chương trình | Truy cập vào thư mục (`cd`), tìm kiếm file |
| **`-`** | Không có quyền | **0** | Không được cấp quyền | Bị từ chối truy cập |

---

### 2.3. Giải mã chi tiết mã phân quyền `750` (`drwxr-x---`)

Khi áp dụng lệnh `chmod 750 /opt/quickbite`, chuỗi quyền hạn được phân rã như sau:

$$\mathbf{750} = \underbrace{\mathbf{7}}_{\text{Owner}} \ \underbrace{\mathbf{5}}_{\text{Group}} \ \underbrace{\mathbf{0}}_{\text{Others}}$$

```text
    d   r w x   r - x   - - -
    │   └──┬──┘ └──┬──┘ └──┬──┘
    │      │       │       └── Others: 0 (0+0+0) -> Hoàn toàn không có quyền
    │      │       └────────── Group : 5 (4+0+1) -> Quyền Đọc và Truy cập
    │      └────────────────── Owner : 7 (4+2+1) -> Toàn quyền (Đọc, Ghi, Thực thi)
    └───────────────────────── Kiểu: Directory (Thư mục)
```

1. **Chữ số 7 (Owner - `quickbite`):**
   - $4 (\text{read}) + 2 (\text{write}) + 1 (\text{execute}) = 7$ (`rwx`).
   - Dịch vụ có toàn quyền ghi log, tạo file tạm, cập nhật hoặc xóa phiên bản file JAR.
2. **Chữ số 5 (Group - `quickbite`):**
   - $4 (\text{read}) + 0 (\text{no write}) + 1 (\text{execute}) = 5$ (`r-x`).
   - Các thành viên thuộc nhóm bảo trì/giám sát có thể duyệt thư mục và đọc nội dung cấu hình để kiểm tra trạng thái, nhưng **không được phép sửa đổi hay xóa nhầm file**.
3. **Chữ số 0 (Others):**
   - $0 + 0 + 0 = 0$ (`---`).
   - Bất kỳ tài khoản nào ngoài nhóm (như hacker thâm nhập từ bên ngoài) **bị chặn đứng hoàn toàn**, không thể xem file `application.yml` hay can thiệp vào mã nguồn.

---

## 3. Hướng Dẫn Thực Hành Từng Bước (Lab Steps)

### Bước 1: Khởi tạo thư mục ứng dụng theo chuẩn FHS
Theo tiêu chuẩn phân cấp hệ thống tập tin Linux (Filesystem Hierarchy Standard - FHS), thư mục `/opt` là nơi quy ước cài đặt các phần mềm và gói ứng dụng bổ sung độc lập của bên thứ ba.

```bash
sudo mkdir -p /opt/quickbite/user-service
```
- Cờ `-p` (`--parents`): Tự động tạo toàn bộ chuỗi thư mục cha nếu chưa tồn tại mà không gây lỗi.

### Bước 2: Thiết lập quyền sở hữu tài khoản dịch vụ
Chuyển quyền sở hữu toàn bộ cây thư mục `/opt/quickbite` cho user và group `quickbite`:

```bash
sudo chown -R quickbite:quickbite /opt/quickbite
```
- Cú pháp: `chown [owner]:[group] [path]`.
- Cờ `-R` (`--recursive`): Áp dụng quyền sở hữu đệ quy cho cả thư mục hiện tại lẫn toàn bộ thư mục con và tệp tin bên trong.

### Bước 3: Áp dụng chính sách phân quyền tối giản `750`
Giới hạn quyền truy cập thư mục:

```bash
sudo chmod -R 750 /opt/quickbite
```
- Đảm bảo toàn bộ các module và dịch vụ con sinh ra sau này bên trong `/opt/quickbite` đều kế thừa chính sách bảo mật tối giản.

---

## 4. Tự Động Hóa Với Shell Script (`setup-dirs.sh`)

Để phục vụ quy trình triển khai tự động (DevOps CI/CD Automation), toàn bộ các bước trên được đóng gói thành file script:

```bash
#!/bin/bash
# ==============================================================================
# Script Name: setup-dirs.sh
# Description: Tự động hóa thiết lập thư mục và phân quyền tối giản cho QuickBite
# Author     : Ha Thuc Quoc Hung
# ==============================================================================

# Dừng kịch bản ngay lập tức nếu xuất hiện lỗi
set -e

echo "[1/4] Khởi tạo cấu trúc thư mục ứng dụng..."
sudo mkdir -p /opt/quickbite/user-service

echo "[2/4] Chuyển đổi quyền sở hữu sang quickbite:quickbite..."
sudo chown -R quickbite:quickbite /opt/quickbite

echo "[3/4] Áp dụng mặt nạ phân quyền tối giản 750 (drwxr-x---)..."
sudo chmod -R 750 /opt/quickbite

echo "[4/4] Kiểm tra trạng thái thuộc tính hệ thống:"
ls -la /opt

echo "==> Thiết lập hoàn tất và thành công!"
```

---

## 5. Kiểm Thử & Đánh Giá Kết Quả Thực Nghiệm

### Lệnh kiểm tra:
```bash
ls -la /opt
```

### Kết quả console thực tế:
```text
total 12
drwxr-xr-x  3 root      root      4096 Nov 26 14:32 .
drwxr-xr-x 24 root      root      4096 Nov 26 14:30 ..
drwxr-x---  3 quickbite quickbite 4096 Nov 26 14:32 quickbite
```

### Phân tích kết quả:
1. Cột thuộc tính hiển thị chính xác **`drwxr-x---`**:
   - Ký tự đầu `d`: Directory (Thư mục).
   - 3 ký tự tiếp theo `rwx`: Quyền của User `quickbite` (đọc, ghi, thực thi).
   - 3 ký tự tiếp theo `r-x`: Quyền của Group `quickbite` (đọc, thực thi).
   - 3 ký tự cuối `---`: Quyền của Others (bị khóa hoàn toàn).
2. Cột User & Group: Đã chuyển đổi thành công từ `root` sang **`quickbite quickbite`**.

### Hình ảnh minh chứng kết quả kiểm thử:
![Minh chứng phân quyền thư mục permissions.png](permissions.png)

---

## 6. Cấu Trúc Thư Mục Nộp Bài

Cấu trúc dự án được chuẩn hóa tối giản ngay tại thư mục gốc của repository:

```text
.
├── README.md                                    # Tài liệu học tập & báo cáo kết quả
├── setup-dirs.sh                                # Script tự động hóa triển khai
├── permissions.png                              # Ảnh minh chứng kết quả lệnh ls -la /opt
├── PROMPT_WORKFLOW.md                           # Master Prompt quy trình chuẩn hóa
└── THEORY_KNOWLEDGE.md                          # Tài liệu lý thuyết chuyên sâu
```

---

## 7. Góc Mở Rộng & Câu Hỏi Ôn Tập

> [!TIP]
> **Câu hỏi 1: Tại sao không dùng quyền 777 cho tiện triển khai?**  
> `chmod 777` cấp toàn quyền cho bất kỳ ai trên máy chủ. Bất kỳ tiến trình nào bị mã độc xâm nhập đều có thể ghi đè mã độc vào file JAR hoặc đánh cắp toàn bộ database password trong `application.yml`. Trong môi trường Production chuyên nghiệp, `777` là một lỗi bảo mật nghiêm trọng (Critical Vulnerability).

> [!NOTE]
> **Câu hỏi 2: Sự khác nhau giữa quyền `x` trên File và Directory?**  
> - Với **File**, quyền `x` cho phép hệ điều hành nạp và thực thi file như một chương trình nhị phân hoặc shell script.  
> - Với **Directory**, quyền `x` cho phép người dùng "bước vào" thư mục (lệnh `cd`) và truy cập các inode/metadata bên trong. Nếu một thư mục có quyền `r` nhưng không có `x`, bạn có thể thấy tên file nhưng không thể đọc nội dung hay mở file đó!
