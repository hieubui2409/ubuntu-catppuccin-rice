#!/usr/bin/env bash
# build-shell-theme.sh — Dựng theme GNOME Shell Catppuccin Mocha Mauve cho GNOME ≥ 47 (user-space).
#
# Vì sao: theme shell của catppuccin/gtk (repo đã archived) viết cho cấu trúc quick settings của
# GNOME 44–46 (.quick-menu-toggle / .quick-toggle-arrow). GNOME 47+ đổi sang .quick-toggle-has-menu /
# .quick-toggle-menu-button / .quick-toggle-separator → nút mũi tên mất định dạng, lòi ra ngoài ô.
# Cách làm: lấy CSS Yaru dark của CHÍNH bản GNOME đang chạy (đúng mọi class mới), đổi bảng màu xám
# Yaru sang Catppuccin Mocha và thay biến màu nhấn bằng mauve. Chạy lại sau mỗi lần nâng GNOME.
#
#   ./scripts/build-shell-theme.sh            # dựng + chọn làm theme shell (extension User Themes)
#   THEME_NAME=... ./scripts/build-shell-theme.sh
set -euo pipefail

THEME_NAME=${THEME_NAME:-catppuccin-mocha-mauve-shell}
SRC_GRES=/usr/share/gnome-shell/theme/Yaru/gnome-shell-theme.gresource
SRC_CSS=/org/gnome/shell/theme/Yaru/gnome-shell-dark.css
OUT_DIR="$HOME/.themes/$THEME_NAME/gnome-shell"
log() { echo "[$(date +%H:%M:%S)] $*"; }

[ -f "$SRC_GRES" ] || { echo "Thiếu $SRC_GRES (gói yaru-theme-gnome-shell)"; exit 1; }
gresource list "$SRC_GRES" | grep -qx "$SRC_CSS" || { echo "Không có $SRC_CSS trong $SRC_GRES"; exit 1; }

mkdir -p "$OUT_DIR"
TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
gresource extract "$SRC_GRES" "$SRC_CSS" > "$TMP"
before=$(grep -c . "$TMP")

# Bảng đổi màu: xám Yaru → Mocha theo độ sáng; cam/vàng/đỏ Ubuntu → peach/yellow/red/maroon của Mocha.
# Từ khoá `white` giữ nguyên (dùng trong st-mix để tạo sắc độ), chỉ đổi mã hex.
sed -E -i \
  -e 's/-st-accent-fg-color/#1e1e2e/g' \
  -e 's/-st-accent-color/#cba6f7/g' \
  -e 's/#131313\b/#11111b/gI' \
  -e 's/#(202020|222222)\b/#1e1e2e/gI' \
  -e 's/#(2f2f2f|333333|36363a|373737)\b/#313244/gI' \
  -e 's/#(424247|47474c|4a4a4f|4d4d4d)\b/#45475a/gI' \
  -e 's/#(54545a|56565c)\b/#585b70/gI' \
  -e 's/#9b9b9d\b/#9399b2/gI' \
  -e 's/#b2b2b4\b/#a6adc8/gI' \
  -e 's/#d8d8d8\b/#bac2de/gI' \
  -e 's/#(f2f2f2|ffffff)\b/#cdd6f4/gI' \
  -e 's/rgba\(242, 242, 242,/rgba(205, 214, 244,/g' \
  -e 's/#(ea5b29|ec6d40|ee7b53|ef825c|e95420)\b/#fab387/gI' \
  -e 's/#(fea320|ffbd45)\b/#f9e2af/gI' \
  -e 's/#(de1930|c7162b|e82d43|e7243b)\b/#f38ba8/gI' \
  -e 's/#fe9d96\b/#eba0ac/gI' \
  "$TMP"

# Sàn: kết quả phải còn đủ dòng và KHÔNG còn biến màu nhấn / mã xám Yaru chính.
left=$(grep -cE -- '-st-accent|#(222222|36363a|f2f2f2)\b' "$TMP" || true)
after=$(grep -c . "$TMP")
mauve=$(grep -c '#cba6f7' "$TMP" || true)
[ "$after" -eq "$before" ] || { echo "Số dòng đổi ($before → $after) — sed hỏng"; exit 1; }
[ "$left" -eq 0 ] || { echo "Còn $left chỗ chưa đổi màu"; exit 1; }
[ "$mauve" -gt 100 ] || { echo "Chỉ $mauve chỗ mauve — Yaru đổi cách dùng màu nhấn? kiểm tra lại"; exit 1; }

{
  echo "/* $THEME_NAME — sinh bởi ubuntu-catppuccin-rice/scripts/build-shell-theme.sh"
  echo " * nguồn: $SRC_GRES:$SRC_CSS (gnome-shell $(gnome-shell --version | grep -oE '[0-9.]+'))"
  echo " * ĐỪNG SỬA TAY — chạy lại script. */"
  cat "$TMP"
} > "$OUT_DIR/gnome-shell.css"
log "Đã dựng $OUT_DIR/gnome-shell.css ($after dòng, $mauve chỗ mauve)"

# Chọn làm theme shell (extension User Themes đọc khoá này; đổi là áp dụng ngay, không cần đăng xuất)
if dconf read /org/gnome/shell/extensions/user-theme/name >/dev/null 2>&1; then
  dconf write /org/gnome/shell/extensions/user-theme/name "'$THEME_NAME'"
  log "user-theme/name = $THEME_NAME"
fi
gsettings set org.gnome.desktop.interface accent-color 'purple' 2>/dev/null || true
