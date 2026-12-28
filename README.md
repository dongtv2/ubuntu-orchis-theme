# Ubuntu Orchis Theme (Ubuntu 26.04 LTS / GNOME 50)

Bộ cài đặt **1 lệnh (`curl | bash`)**, **không cần `sudo`**, **không cần `sassc`** cho **Orchis GTK Theme** — đã biên dịch sẵn và tích hợp đầy đủ các bản vá tương thích cho **Ubuntu 26.04 LTS / GNOME Shell 50 / GTK 3.24 / GTK 4.22 / Libadwaita 1.9 / Wayland**.

---

## Cài đặt nhanh bằng 1 lệnh (`curl`)

### Cài đặt mặc định (tự nhận Light/Dark hiện tại)
```bash
curl -fsSL https://raw.githubusercontent.com/dongtv2/ubuntu-orchis-theme/main/bootstrap.sh | bash
```

### Các tùy chọn khác
```bash
# Cài và kích hoạt chế độ Sáng (Orchis-Light)
curl -fsSL https://raw.githubusercontent.com/dongtv2/ubuntu-orchis-theme/main/bootstrap.sh | bash -s -- --light

# Cài và kích hoạt chế độ Tối (Orchis-Dark)
curl -fsSL https://raw.githubusercontent.com/dongtv2/ubuntu-orchis-theme/main/bootstrap.sh | bash -s -- --dark

# Dùng phiên bản gọn (Compact)
curl -fsSL https://raw.githubusercontent.com/dongtv2/ubuntu-orchis-theme/main/bootstrap.sh | bash -s -- --compact

# Kiểm tra trạng thái sau khi cài (read-only)
curl -fsSL https://raw.githubusercontent.com/dongtv2/ubuntu-orchis-theme/main/bootstrap.sh | bash -s -- --verify

# Gỡ cài đặt hoàn toàn, quay về Ubuntu Yaru mặc định
curl -fsSL https://raw.githubusercontent.com/dongtv2/ubuntu-orchis-theme/main/bootstrap.sh | bash -s -- --uninstall
```

> **Lưu ý trên Wayland:** Sau lần cài đầu tiên (hoặc khi nâng cấp bản vá extension), hãy **Log Out → Log In lại 1 lần** (`gnome-session-quit --logout`) để GNOME Shell nạp module `User Themes` và `Rounded Window Corners Reborn`.

---

## Điểm nổi bật & 5 bản vá đã tích hợp sẵn

1. **Tương thích hoàn toàn GTK 4.22 / Libadwaita 1.9 (`0 lỗi CSS parser`):**
   - Sửa lỗi upstream `@define-color theme_selected_bg_color var(--accent-bg-color)` → `@accent_bg_color` trên GTK 4.22.
   - Mở rộng toàn bộ bảng màu `:root` (`$light-*`, `$dark-*`, `$blue_*`…) sang mã hex chuẩn trên cả 12 file `gtk-4.0/gtk*.css`.
   - Hỗ trợ đồng thời **Light / Dark mode** và **Accent Color** gốc của Ubuntu 26.04.
2. **Tự động đồng bộ Light / Dark (`orchis-theme-sync.service`):**
   - Theo dõi `org.gnome.desktop.interface color-scheme`, tự đổi `gtk-theme` và `user-theme` (`Orchis-Light` ↔ `Orchis-Dark`) mỗi khi bạn bật/tắt Sáng/Tối trong **Settings → Appearance** hoặc Quick Settings (tránh lỗi menu nền tối trong chế độ sáng).
   - Không can thiệp nếu bạn chuyển sang `Yaru` hoặc theme khác.
3. **Bo tròn đều 4 góc cho MỌI ứng dụng + bản vá PR #194 cho GNOME 50:**
   - Tích hợp sẵn **Rounded Window Corners Reborn v25** (tương thích GNOME Shell 50).
   - Vá backport **PR #194** (`vfunc_paint_target` tính `textureRect` từ `actor.get_paint_volume()` + `inset = 2` chống viền sáng ở màn hình scale `1.25×` + sửa chỉ số `bounds[2]/bounds[3]`) để bo chuẩn 4 góc cho các app Wayland vẽ bóng/subsurface tràn ngoài main surface (**JetBrains IntelliJ IDEA WLToolkit**, `winit`, `libdecor`…).
   - Cấu hình sẵn: bo đều 4 góc `15px` cho cả cửa sổ thường lẫn **Maximized / Tiled** (`keepRoundedCorners.maximized = true`, `skip-libadwaita-app = false`, chỉ tắt khi Fullscreen `F11`).
4. **Mở khóa `disable-user-extensions` tự động:**
   - `install.sh` đặt `org.gnome.shell disable-user-extensions false` và kích hoạt trực tiếp `User Themes v50.4` + `Rounded Window Corners Reborn v25`.
5. **Đồng bộ Flatpak tự động:**
   - Cấp quyền đọc chỉ-đọc (`xdg-config/gtk-3.0:ro`, `xdg-config/gtk-4.0:ro`, `~/.themes:ro`) để các ứng dụng Flatpak ăn đúng theme Orchis.

---

## Cài đặt ngoại tuyến (Offline) hoặc tùy biến cục bộ

Nếu muốn tải trước file nén để cài nhiều máy không có Internet:
1. Tải `orchis-theme-ubuntu26-bundle.tar.gz` và `.sha256` từ trang [Releases](https://github.com/dongtv2/ubuntu-orchis-theme/releases/latest).
2. Trên máy đích:
   ```bash
   sha256sum -c orchis-theme-ubuntu26-bundle.tar.gz.sha256
   tar -xzf orchis-theme-ubuntu26-bundle.tar.gz
   cd orchis-theme-bundle
   ./install.sh
   ./verify.sh
   ```

### Các cờ hỗ trợ của `install.sh`
| Cờ | Tác dụng |
| :--- | :--- |
| `--light` | Ép kích hoạt `Orchis-Light` |
| `--dark` | Ép kích hoạt `Orchis-Dark` |
| `--compact` | Dùng phiên bản giao diện gọn (`-Compact`) |
| `--no-shell` | Bỏ qua cài đặt extension GNOME Shell |
| `--no-flatpak` | Bỏ qua cấu hình Flatpak override |
| `--no-sync` | Bỏ qua dịch vụ tự đồng bộ Light/Dark |

---

## Tùy chỉnh sau khi cài

- **Đổi Light / Dark & màu nhấn:** Mở **Settings → Appearance** (mọi thành phần tự đồng bộ).
- **Chỉnh bán kính bo góc / loại trừ ứng dụng:**
  ```bash
  gnome-extensions prefs rounded-window-corners@fxgn
  ```
- **Giữ Ubuntu Dock nguyên bản:** `apply-custom-theme` mặc định giữ `false` để tránh lỗi padding/icon trên GNOME 50.

---

## Cấu trúc mã nguồn

```text
ubuntu-orchis-theme/
├── bootstrap.sh        # Entrypoint cho lệnh `curl | bash` (tải Release + check SHA256)
├── install.sh          # Cài đặt trực tiếp (không cần sudo)
├── uninstall.sh        # Gỡ sạch, quay về Ubuntu Yaru
├── verify.sh           # Kiểm tra 12 hạng mục CSS, extension, PR #194, sync, Flatpak
├── README.md           # Hướng dẫn sử dụng
├── LICENSE             # GPL-3.0
└── payload/
    ├── themes/         # 18 biến thể Orchis đã biên dịch & vá GTK 4.22
    ├── extensions/     # User Themes v50.4 + Rounded Window Corners Reborn v25 (vá PR #194)
    └── systemd/        # orchis-theme-sync + orchis-theme-sync.service (dùng %h portable)
```

---

## Nguồn gốc & Giấy phép (Attribution & License)

Phát hành theo giấy phép **GPL-3.0**, xây dựng dựa trên các dự án mã nguồn mở:
- [vinceliuice/Orchis-theme](https://github.com/vinceliuice/Orchis-theme) (GPL-3.0)
- [flexagoon/rounded-window-corners](https://github.com/flexagoon/rounded-window-corners) + backport [PR #194](https://github.com/flexagoon/rounded-window-corners/pull/194) (GPL-3.0)
- [GNOME Shell User Themes](https://gitlab.gnome.org/GNOME/gnome-shell-extensions) (GPL-2.0-or-later)
