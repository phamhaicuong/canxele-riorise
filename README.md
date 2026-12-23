# canxele_riorise

Loader `.dylib` siêu nhẹ cho `RioRise` (`com.novabits.riorise`, iOS `arm64`, `minOS 15.6`), không phụ thuộc `CydiaSubstrate`, không ghi vùng code `RWX`, hỗ trợ sửa nóng giao diện menu từ `Documents/canxele/menu.html` mà không phải build hay cài lại IPA.

## Bước 1 — Build `canxele_loader.dylib` (chỉ làm 1 lần)
1. Tạo 1 repo mới trên GitHub và đẩy toàn bộ thư mục này lên:
   ```powershell
   git init
   git add .
   git commit -m "init canxele_loader"
   git branch -M main
   git remote add origin https://github.com/<user>/<repo>.git
   git push -u origin main
   ```
2. Vào tab **Actions** trên GitHub -> đợi ~40 giây -> tải artifact **`canxele_loader-ios-arm64`** -> giải nén lấy `canxele_loader.dylib` bỏ vào thư mục `dist\canxele_loader.dylib`.

## Bước 2 — Đóng gói vào IPA `RioRise` (5 giây)
Chạy lệnh trên Windows:
```powershell
python tools\pack_ipa.py
```
Script tự động:
- Kiểm tra `canxele_loader.dylib` chuẩn `arm64`.
- Chèn `LC_LOAD_DYLIB` (`@rpath/canxele_loader.dylib`) vào `Payload/RioRise.app/RioRise`.
- Xóa sạch toàn bộ `SC_Info/` và `_CodeSignature/` cũ để công cụ ký không bị lỗi `CODESIGNING`.
- Xuất ra `C:\Users\xin chao\Desktop\RioRise_canxele.ipa`.

Ký `RioRise_canxele.ipa` bằng ESign / Sideloadly / zsign (nhớ bật ký lại toàn bộ Frameworks/Dylib) và cài lên iPhone **1 lần duy nhất**.

## Bước 3 — Sửa nóng menu trong 2 giây (không cần build/cài lại)
- Khi mở `RioRise`, góc trái trên sẽ hiện nút kéo thả **`canxele`**. Bấm vào để mở menu ghi **`canxele`**.
- Muốn đổi giao diện/nội dung menu: sửa file `sample/menu.html` rồi chép vào `Documents/canxele/menu.html` trong Data Container của `RioRise` (bằng **3105**, app Tệp, hoặc 3uTools), sau đó bấm nút **Reload** ngay trên thanh tiêu đề menu.
