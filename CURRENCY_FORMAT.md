# Hướng Dẫn Tính Năng Định Dạng Tiền Tệ

## 🎯 Tính Năng Mới
Ứng dụng giờ đây hỗ trợ định dạng tiền tệ tự động khi nhập giá, với dấu chấm (.) ngăn cách mỗi 3 chữ số.

## 📝 Cách Nhập Giá
Khi bạn nhập giá trong các trường:
- **Giá/Đơn Vị (VND)**
- **Giảm Giá (VND)**

Ứng dụng sẽ tự động thêm dấu chấm mỗi 3 chữ số:

### Ví Dụ:
```
Bạn nhập:     450000
Hiển thị:     450.000

Bạn nhập:     1200000
Hiển thị:     1.200.000

Bạn nhập:     5000
Hiển thị:     5.000

Bạn nhập:     30
Hiển thị:     30
```

## ⌨️ Cách Sử Dụng
1. **Nhấn vào trường Giá/Đơn Vị**
2. **Nhập các chữ số** (không cần nhập dấu chấm, ứng dụng sẽ tự thêm)
3. **Giá trị sẽ tự động định dạng** khi bạn gõ

## 💾 Lưu Trữ
- Dữ liệu được lưu với giá trị thực (không có dấu chấm)
- Định dạng dấu chấm chỉ dùng để hiển thị

## 📊 Hiển Thị Danh Sách
Trong danh sách bill, tất cả các giá được hiển thị với định dạng:
- `450.000₫` thay vì `450000`
- `1.200.000₫` thay vì `1200000`

## 🔄 Chỉnh Sửa Bill
Khi chỉnh sửa bill cũ:
- Giá cũ sẽ được hiển thị với định dạng (ví dụ: `450.000`)
- Bạn có thể tiếp tục nhập/chỉnh sửa bình thường

## 📋 Xuất Excel
Giá trong file Excel được xuất dưới dạng số thực, không có dấu chấm,
để thuận tiện cho việc tính toán sau này.

---

**Cập nhật:** 2026-06-07
