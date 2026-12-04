#!/usr/bin/env bash
# install-cli-theme.sh — Theme Catppuccin Mocha cho terminal & CLI stack (user-space)
# Ghostty, p10k, fzf/eza (qua zshrc), bat, btop, fastfetch, tmux.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
log() { echo "[$(date +%H:%M:%S)] $*"; }

# 1. Ghostty — đổi theme sang catppuccin-mocha (giữ nguyên phần còn lại)
GHOSTTY="$HOME/.config/ghostty/config"
if [ -f "$GHOSTTY" ]; then
  if grep -qE '^theme = ' "$GHOSTTY"; then
    sed -i 's/^theme = .*/theme = catppuccin-mocha/' "$GHOSTTY"
  else
    echo "theme = catppuccin-mocha" >> "$GHOSTTY"
  fi
  mkdir -p "$REPO_DIR/configs/ghostty" && cp "$GHOSTTY" "$REPO_DIR/configs/ghostty/config"
  log "Ghostty → catppuccin-mocha"
fi

# 2. p10k overrides — copy file + append source vào ~/.p10k.zsh (idempotent)
mkdir -p "$HOME/.config/zsh"
cp "$REPO_DIR/configs/zsh/p10k-catppuccin-overrides.zsh" "$HOME/.config/zsh/"
if [ -f "$HOME/.p10k.zsh" ] && ! grep -q "p10k-catppuccin-overrides" "$HOME/.p10k.zsh"; then
  printf '\n# Catppuccin Mocha overrides (ubuntu-catppuccin-rice)\nsource "$HOME/.config/zsh/p10k-catppuccin-overrides.zsh"\n' >> "$HOME/.p10k.zsh"
  log "p10k overrides appended"
else
  log "p10k overrides đã có / không có ~/.p10k.zsh"
fi

# 3. fzf/eza/grep colors — source từ ~/.zshrc (idempotent)
cp "$REPO_DIR/configs/zsh/catppuccin-cli.zsh" "$HOME/.config/zsh/"
if ! grep -q "catppuccin-cli.zsh" "$HOME/.zshrc"; then
  printf '\n# Catppuccin Mocha CLI colors (ubuntu-catppuccin-rice)\n[[ -f "$HOME/.config/zsh/catppuccin-cli.zsh" ]] && source "$HOME/.config/zsh/catppuccin-cli.zsh"\n' >> "$HOME/.zshrc"
  log "zshrc: source catppuccin-cli.zsh appended"
fi

# 4. bat
if command -v bat >/dev/null; then
  BAT_DIR="$(bat --config-dir)"
  mkdir -p "$BAT_DIR/themes"
  cp "$REPO_DIR/configs/bat/Catppuccin Mocha.tmTheme" "$BAT_DIR/themes/"
  bat cache --build >/dev/null
  BAT_CFG="$(bat --config-file)"
  mkdir -p "$(dirname "$BAT_CFG")"; touch "$BAT_CFG"
  grep -q 'Catppuccin Mocha' "$BAT_CFG" || echo '--theme="Catppuccin Mocha"' >> "$BAT_CFG"
  log "bat OK"
fi

# 5. btop
mkdir -p "$HOME/.config/btop/themes"
cp "$REPO_DIR/configs/btop/catppuccin_mocha.theme" "$HOME/.config/btop/themes/"
BTOP_CFG="$HOME/.config/btop/btop.conf"
if [ -f "$BTOP_CFG" ]; then
  sed -i 's|^color_theme = .*|color_theme = "catppuccin_mocha"|' "$BTOP_CFG"
  grep -q '^color_theme' "$BTOP_CFG" || echo 'color_theme = "catppuccin_mocha"' >> "$BTOP_CFG"
else
  printf 'color_theme = "catppuccin_mocha"\ntheme_background = False\n' > "$BTOP_CFG"
fi
log "btop OK"

# 6. fastfetch
mkdir -p "$HOME/.config/fastfetch"
cp "$REPO_DIR/configs/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
log "fastfetch OK"

# 7. Kate — theme Catppuccin Mocha (file theme chính chủ từ KDE upstream) + Nerd Font
if command -v kate >/dev/null; then
  mkdir -p "$HOME/.local/share/org.kde.syntax-highlighting/themes"
  cp "$REPO_DIR/configs/kate/catppuccin-mocha.theme" "$HOME/.local/share/org.kde.syntax-highlighting/themes/"
  if command -v kwriteconfig5 >/dev/null; then
    kwriteconfig5 --file katerc --group "KTextEditor Renderer" --key "Color Theme" "Catppuccin Mocha"
    kwriteconfig5 --file katerc --group "KTextEditor Renderer" --key "Auto Color Theme Selection" "false"
    kwriteconfig5 --file katerc --group "KTextEditor Renderer" --key "Font" "CaskaydiaCove Nerd Font Mono,12,-1,2,50,0,0,0,0,0"
  fi
  # UI xung quanh (menu/toolbar) của app KF5 đọc màu từ kdeglobals
  mkdir -p "$HOME/.local/share/color-schemes"
  cp "$REPO_DIR/configs/kate/CatppuccinMochaMauve.colors" "$HOME/.local/share/color-schemes/"
  if [ ! -f "$HOME/.config/kdeglobals" ]; then
    { sed '0,/\[General\]/s//[General]\nColorScheme=CatppuccinMochaMauve/' \
        "$REPO_DIR/configs/kate/CatppuccinMochaMauve.colors"
      printf '\n[Icons]\nTheme=Tela-circle-purple-dark\n'
    } > "$HOME/.config/kdeglobals"
  fi
  log "Kate OK"
fi

# 8. tmux (chưa có config trước đó — backup rollback sẽ xoá nếu cần)
mkdir -p "$HOME/.config/tmux"
cp "$REPO_DIR/configs/tmux/tmux.conf" "$HOME/.config/tmux/tmux.conf"
log "tmux OK"

# 9. Ulauncher — theme sinh từ catppuccin/ulauncher install.py (-f mocha -a mauve -r 14)
if command -v ulauncher >/dev/null; then
  mkdir -p "$HOME/.config/ulauncher/user-themes"
  cp -r "$REPO_DIR/configs/ulauncher/Catppuccin-Mocha-Mauve" "$HOME/.config/ulauncher/user-themes/"
  UL_CFG="$HOME/.config/ulauncher/settings.json"
  [ -f "$UL_CFG" ] && python3 - "$UL_CFG" <<'EOF'
import json, sys
d = json.load(open(sys.argv[1])); d["theme-name"] = "Catppuccin-Mocha-Mauve"
json.dump(d, open(sys.argv[1], "w"), indent=4)
EOF
  log "Ulauncher OK (khởi động lại ulauncher để nạp)"
fi

# 10. Flameshot — viền/nút chọn vùng Mauve, bảng màu vẽ Mocha
FS_CFG="$HOME/.config/flameshot/flameshot.ini"
if command -v flameshot >/dev/null; then
  mkdir -p "$(dirname "$FS_CFG")"; [ -f "$FS_CFG" ] || echo "[General]" > "$FS_CFG"
  python3 - "$FS_CFG" <<'EOF'
import sys
p = sys.argv[1]
want = {
    "uiColor": "#cba6f7", "contrastUiColor": "#1e1e2e", "drawColor": "#f38ba8",
    "contrastOpacity": "170",
    "userColors": "picker, #f38ba8, #fab387, #f9e2af, #a6e3a1, #94e2d5, #89b4fa, #cba6f7, #f5c2e7, #cdd6f4, #1e1e2e",
}
lines = open(p).read().splitlines()
out = [f"{l.split('=', 1)[0]}={want.pop(l.split('=', 1)[0])}" if l.split("=", 1)[0] in want else l for l in lines]
i = out.index("[General]") + 1
out[i:i] = [f"{k}={v}" for k, v in want.items()]
open(p, "w").write("\n".join(out) + "\n")
EOF
  log "Flameshot OK"
fi

log "HOÀN TẤT install-cli-theme — mở terminal mới để thấy thay đổi."
