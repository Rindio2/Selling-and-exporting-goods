# Rindi - Ứng Dụng Bán Hàng và Xuất Bill

Ứng dụng bán hàng đơn giản với chức năng tạo bill và xuất Excel.

## 📋 Chức Năng

### 1. Tạo Bill Mới
- Nhập tên khách hàng
- Thêm chi tiết hàng hóa:
  - Tên hàng
  - Số lượng
  - Đơn vị (thùng, chai, bịch, v.v.)
  - Giá/đơn vị
  - Giảm giá (VND)
- Tự động tính toán tổng tiền
- Lưu bill để xuất Excel

### 2. Danh Sách Bill
- Xem tất cả bill trong ngày
- Hiển thị thông tin tóm tắt:
  - Số lượng bill
  - Tổng số hàng hóa
  - Tổng tiền
- Xem chi tiết từng bill bằng cách nhấp để mở rộng
- Xóa bill riêng lẻ
- Xóa toàn bộ bill trong ngày

### 3. Xuất Excel
- Xuất tất cả bill hôm nay thành file Excel
- File được lưu trong thư mục Documents của thiết bị
- Định dạng bao gồm tất cả thông tin: mã bill, khách hàng, hàng hóa, giá cả, v.v.

## 🚀 Cách Chạy

```bash
# Cài đặt dependencies
flutter pub get

# Chạy trên thiết bị hoặc emulator
flutter run

# Chạy trên nền tảng cụ thể
flutter run -d android    # Android
flutter run -d ios        # iOS
flutter run -d chrome     # Web
flutter run -d windows    # Windows
```

## 📁 Cấu Trúc Dự Án

```
lib/
├── main.dart                          # Ứng dụng chính
├── models/
│   ├── invoice.dart                  # Model hóa đơn
│   └── invoice_item.dart             # Model chi tiết hàng
├── services/
│   ├── invoice_service.dart          # Dịch vụ lưu/tải hóa đơn
│   └── excel_export_service.dart     # Dịch vụ xuất Excel
└── screens/
    ├── home_screen.dart              # Màn hình chính
    ├── add_invoice_screen.dart       # Màn hình tạo bill
    ├── invoice_list_screen.dart      # Màn hình danh sách bill
    └── invoice_item_form_dialog.dart # Dialog thêm/sửa hàng
```

## 🛠️ Technologies

- **Flutter**: Framework UI
- **Dart**: Ngôn ngữ lập trình
- **Hive**: Lưu trữ dữ liệu cục bộ
- **Excel**: Xuất file Excel
- **Intl**: Định dạng ngôn ngữ/tiền tệ

## 💾 Lưu Trữ Dữ Liệu

- Dữ liệu được lưu tại thư mục Documents của ứng dụng
- File JSON `invoices.json` chứa tất cả các bill
- Dữ liệu được lưu tự động khi tạo bill mới

## 📱 Hỗ Trợ Nền Tảng

- ✅ Android (SDK 21+)
- ✅ iOS (11.0+)
- ✅ Web
- ✅ Windows
- ✅ Linux
- ✅ macOS

## 🎨 Giao Diện

- Giao diện Material Design
- Tiếng Việt
- Định dạng tiền tệ VND
- Navigation bar dễ sử dụng

## 📝 Ghi Chú

- Bill được lưu theo ngày
- Danh sách bill chỉ hiển thị bill trong ngày hiện tại
- Có thể chỉnh sửa hàng trước khi lưu bill
- Xuất Excel bao gồm toàn bộ thông tin chi tiết

## 🐛 Troubleshooting

Nếu gặp lỗi:

```bash
# Làm sạch dự án
flutter clean

# Cài đặt lại dependencies
flutter pub get

# Rebuild
flutter run
```

## 📧 Support

Liên hệ để được hỗ trợ thêm.
