# 🐧 Báo Cáo Thực Hành: Thiết Lập Thư Mục Ứng Dụng & Phân Quyền Tối Giản

> **Môn học:** Quản trị Hệ thống & Triển khai Linux / DevOps  
> **Bài tập:** Session 01 - Exercise 04: Thiết lập thư mục ứng dụng và phân quyền sở hữu tối giản  
> **Sinh viên thực hiện:** Hà Thúc Quốc Hùng  
> **Môi trường thực nghiệm:** Ubuntu (WSL 2 trên Windows 11)  

---

## 📌 1. Mục Tiêu Bài Tập
- Áp dụng nguyên tắc đặc quyền tối thiểu (**Least Privilege**) nhằm bảo vệ an toàn cho mã nguồn và các file cấu hình ứng dụng Java Spring Boot (`user-service`).
- Sử dụng thành thạo các câu lệnh thay đổi quyền sở hữu (`chown`) và phân quyền truy cập tập tin/thư mục (`chmod`).

---

## 🛠️ 2. Nội Dung Script Thiết Lập (`setup-dirs.sh`)

File script `setup-dirs.sh` thực thi tuần tự các bước:

```bash
#!/bin/bash
set -e

echo "=== 1. Tạo thư mục làm việc /opt/quickbite/user-service ==="
sudo mkdir -p /opt/quickbite/user-service

echo "=== 2. Phân quyền sở hữu cho user & group quickbite ==="
sudo chown -R quickbite:quickbite /opt/quickbite

echo "=== 3. Phân quyền truy cập tối giản 750 ==="
sudo chmod -R 750 /opt/quickbite

echo "=== 4. Kiểm tra kết quả phân quyền ==="
ls -la /opt
```

---

## 📚 3. Giải Thích Chi Tiết Ý Nghĩa Mã Phân Quyền `750`

Mã phân quyền trong Linux là hệ số bát phân (Octal) đại diện cho 3 nhóm đối tượng: **Owner (Chủ sở hữu) - Group (Nhóm sở hữu) - Others (Người dùng khác)**:

| Đối tượng | Giá trị | Ký hiệu | Ý nghĩa chi tiết |
| :--- | :---: | :---: | :--- |
| **User (Owner)** | **`7`** | `rwx` *(4+2+1)* | User `quickbite` có **toàn quyền**: Đọc (`r`), Ghi/Sửa/Xóa (`w`), và Thực thi/Truy cập thư mục (`x`). |
| **Group** | **`5`** | `r-x` *(4+0+1)* | Nhóm `quickbite` có quyền **Đọc (`r`)** và **Truy cập thư mục (`x`)**, nhưng **không có quyền ghi/sửa** (không có `w`). |
| **Others** | **`0`** | `---` *(0+0+0)* | Bất kỳ người dùng nào khác trong hệ thống **bị chặn truy cập hoàn toàn** (không đọc, không ghi, không vào được thư mục). |

> **Nguyên tắc Least Privilege:** Thiết lập `750` đảm bảo chỉ tiến trình chạy dưới quyền của `quickbite` mới có thể truy xuất và vận hành file JAR, đồng thời ngăn chặn mọi tài khoản khác đọc trộm các file nhạy cảm như `application.yml` (chứa password DB, JWT secret).

---

## 🔍 4. Kết Quả Kiểm Thử (Hình Ảnh Minh Chứng)

Kiểm tra thuộc tính và quyền hạn thư mục bằng lệnh `ls -la /opt`:

```text
total 12
drwxr-xr-x  3 root      root      4096 Nov 26 14:32 .
drwxr-xr-x 24 root      root      4096 Nov 26 14:30 ..
drwxr-x---  3 quickbite quickbite 4096 Nov 26 14:32 quickbite
```

Cửa sổ Terminal hiển thị kết quả:

![Phân quyền thư mục QuickBite](permissions.png)

---

## 📂 5. Cấu Trúc Thư Mục Nộp Bài

```text
.
├── README.md
├── setup-dirs.sh
├── permissions.png
└── homework/
    └── session_01/
        └── exercise_04/
            ├── setup-dirs.sh       <-- File script nộp bài
            └── permissions.png     <-- Ảnh minh chứng nộp bài
```

---

## 🎯 6. Kết Luận
- Đã hoàn thành cấu hình thư mục ứng dụng `/opt/quickbite/user-service` với quyền sở hữu và phân quyền truy cập chuẩn xác `750`.
- Script `setup-dirs.sh` đã được chạy kiểm thử thành công trên môi trường Ubuntu WSL 2.
