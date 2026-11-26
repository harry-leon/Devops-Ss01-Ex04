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
