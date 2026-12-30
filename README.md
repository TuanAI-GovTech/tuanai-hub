# Siêu Thị Công Cụ & Tri Thức AI — Tuấn AI

> **Thương hiệu:** Tuấn AI — Khúc Văn Tuấn (Tuấn KTV)  
> **Định vị:** Chuyên gia Khoa học & Công nghệ, Chuyển đổi số & AI Thực chiến  
> **Khẩu hiệu:** *"Từ thao tác thủ công lặp lại sang làm chủ AI nhàn thân"*

Trang web tĩnh thuần **HTML5 + CSS3 + JavaScript** (không cần Node.js, chạy mượt trên Windows CPU-only, triển khai trực tiếp trên GitHub Pages).

## 2 nút bấm nhanh ở thư mục gốc

1. **`Xem_Web_Cua_Toi.bat`** — Bấm đúp để mở xem thử trang web ngay trên máy tính cá nhân.
2. **`Dua_Web_Len_Mang.bat`** — Bấm đúp để tự động:
   - Đồng bộ `CATALOG.md`, `CATALOG_AI_INDEX.md`, `MANIFEST_TONG.json` từ `catalog.json`.
   - Quét bảo mật chặn rò rỉ API key, token, mật khẩu, private key.
   - Chặn thư mục bí mật `KTCS_BI_MAT_CA_NHAN/` và mọi file > 25 MB.
   - Đẩy bản mới nhất lên nhánh `main` của kho [TuanAI-GovTech/tuanai-hub](https://github.com/TuanAI-GovTech/tuanai-hub).

## Cấu trúc thư mục

- `index.html` — Giao diện chính (menu cố định, nút cỡ chữ `A- / Chuẩn / A+`, đầu trang 2 cột, Siêu thị công cụ, hộp xem trước câu lệnh Copy 1 chạm).
- `catalog.json` — Nguồn dữ liệu chính chứa 6 công cụ mẫu & thông tin thương hiệu.
- `CATALOG.md` · `CATALOG_AI_INDEX.md` · `MANIFEST_TONG.json` — Các tệp chỉ mục được đồng bộ tự động từ `catalog.json`.
- `assets/css/styles.css` · `assets/js/app.js` · `assets/js/catalog-fallback.js` — Giao diện & logic thuần.
- `assets/img/portrait-placeholder.svg` — Khung ảnh chân dung chờ (xem `assets/img/README.txt` để thay ảnh thật của anh).
- `scripts/` — Kịch bản PowerShell hỗ trợ đồng bộ, chạy thử cục bộ và quét bảo mật trước khi đẩy GitHub.

## Cộng đồng Tuấn AI

- **Nhóm Zalo:** https://zalo.me/g/yhlzsb501
- **Facebook Page:** Tuấn AI-Công nghệ và chuyển đổi số

---
© 2026 Tuấn AI — Khúc Văn Tuấn (Tuấn KTV)
