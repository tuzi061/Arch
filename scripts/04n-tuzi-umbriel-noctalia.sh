#!/usr/bin/env bash

# ==============================================================================
# 04n-tuzi-umbriel-noctalia.sh - Tuzi + Noctalia + Umbriel 桌面
# ==============================================================================

# --- Import Utilities ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(dirname "$SCRIPT_DIR")"

if [[ -f "$SCRIPT_DIR/00-utils.sh" ]]; then
    source "$SCRIPT_DIR/00-utils.sh"
else
    echo "Error: 00-utils.sh not found in $SCRIPT_DIR."
    exit 1
fi

check_root
rm -f "$VERIFY_LIST" # 确保每次运行生成全新的订单

# --- Identify User & DM Check ---
log "Identifying target user..."
detect_target_user

if [[ -z "$TARGET_USER" || ! -d "$HOME_DIR" ]]; then
    error "Target user invalid or home directory does not exist."
    exit 1
fi

info_kv "Target User" "$TARGET_USER"

check_dm_conflict

grant_temp_sudo

# ==============================================================================
# 组件选择
# ==============================================================================
# 每个组件对应：要装的包 + 要部署的 dotfile 目录 + 配置文件里的 "# >>> if <组件>" 区块。
# 取消勾选的组件，它的配置区块也会在部署时一并删掉。
ALL_COMPONENTS="tools filepreview browser media screenrec proton wallpaper misc"

comp_has() { [[ " ${SELECTED_COMPONENTS:-} " == *" $1 "* ]]; }

# 删除文件里属于未选中组件的条件区块：
#   # >>> if <组件>
#   ...
#   # <<< end
filter_components() {
    local file="$1"
    [ -f "$file" ] || return 0
    awk -v comps=" ${SELECTED_COMPONENTS:-} " '
        /^[[:space:]]*# >>> if / {
            c = $0
            sub(/^[[:space:]]*# >>> if /, "", c)
            gsub(/[[:space:]]+$/, "", c)
            skip = (index(comps, " " c " ") == 0)
            next
        }
        /^[[:space:]]*# <<< end/ { skip = 0; next }
        !skip { print }
    ' "$file" > "$file.tuzi.tmp" && mv "$file.tuzi.tmp" "$file"
}

select_components() {
    # 允许通过环境变量预设（非交互）
    if [ -n "${SELECTED_COMPONENTS:-}" ]; then
        log "Using preset components: $SELECTED_COMPONENTS"
        return 0
    fi

    local ITEMS=(
        "终端与常用工具（fish / starship / yazi / btop / cava / fastfetch / fzf / ripgrep …）|tools"
        "文件管理器预览支持（gvfs / 缩略图 / 压缩包 / 网络共享）|filepreview"
        "浏览器 Firefox（含主题同步与扩展策略）|browser"
        "图片与视频查看（imv / mpv）|media"
        "录屏后端（Noctalia 官方录屏插件 + gpu-screen-recorder）|screenrec"
        "运行 Windows 程序（tuzi-proton-wrapper）|proton"
        "壁纸与随机壁纸|wallpaper"
        "可选小工具（fuzzel / timg / nwg-look / opencode / bazaar）|misc"
    )

    if ! command -v fzf >/dev/null 2>&1; then
        SELECTED_COMPONENTS="$ALL_COMPONENTS"
        log "fzf is not available; selecting all components."
        return 0
    fi

    local list=() item
    for item in "${ITEMS[@]}"; do
        list+=("${item%%|*}"$'\t'"${item##*|}")
    done

    local raw key selected_items
    raw=$(printf '%s\n' "${list[@]}" | fzf \
        --multi \
        --delimiter='\t' \
        --with-nth=1 \
        --layout=reverse \
        --border="rounded" \
        --border-label="  选择要安装的组件  " \
        --border-label-pos=5 \
        --color="marker:cyan,pointer:cyan,label:yellow" \
        --header=" [TAB] 勾选/取消 | [CTRL-A] 全选 | [CTRL-D] 全不选 | [ENTER] 确认 | [CTRL-X] 什么都不装 " \
        --pointer=">" \
        --expect=ctrl-x,enter \
        --bind 'start:select-all,ctrl-a:select-all,ctrl-d:deselect-all,ctrl-c:abort,esc:abort,j:down,k:up' \
        --height=~20)

    local fzf_status=$?
    if [ $fzf_status -eq 130 ]; then
        echo -e "\n   ${H_RED}>>> Installation aborted by user.${NC}"
        exit 130
    elif [ $fzf_status -gt 1 ]; then
        error "The menu could not be shown (fzf exit code $fzf_status)."
        exit 1
    fi

    SELECTED_COMPONENTS=""
    if [ -n "$raw" ]; then
        key=$(head -n 1 <<< "$raw")
        selected_items=$(sed '1d' <<< "$raw")
        if [[ "$key" != "ctrl-x" && -n "$selected_items" ]]; then
            SELECTED_COMPONENTS=$(echo "$selected_items" | awk -F'\t' '{print $2}' | tr '\n' ' ' | sed 's/ $//')
        fi
    fi

    log "Selected components: ${SELECTED_COMPONENTS:-（仅核心桌面）}"
}

section "Tuzi Noctalia" "Components"
select_components

# 记住这次的选择，方便日后查看/重跑
as_user mkdir -p "$HOME_DIR/.config/tuzi-setup"
printf '%s\n' "$SELECTED_COMPONENTS" | as_user tee "$HOME_DIR/.config/tuzi-setup/components.list" >/dev/null

# --- Installation: Core Components ---
section "Tuzi Noctalia" "Core Components"
log "Installing core desktop components..."

# umbriel 自带依赖 xdg-desktop-portal-umbriel 与 xorg-xwayland；portal-gtk 作为通用兜底（文件选择等）
install_desktop_pkgs umbriel noctalia luciole kitty xdg-terminal-exec \
    xdg-desktop-portal-gtk sound-theme-freedesktop adw-gtk-theme breeze-cursors

# --- Component Packages ---
section "Tuzi Noctalia" "Component Packages"

if comp_has tools; then
    log "Installing terminal utilities..."
    # 剪贴板历史是 Noctalia 内置的，无需 wl-clipboard / cliphist / clipse
    install_desktop_pkgs fish starship zoxide eza bat yazi cava fzf \
        fd ripgrep fastfetch btop jq imagemagick libnotify \
        ttf-googlesanscode-nerd ttf-maplemono-nf-cn
fi

if comp_has filepreview; then
    log "Installing Luciole dependencies (previews, gvfs, thumbnails)..."
    install_desktop_pkgs gvfs gvfs-smb gvfs-mtp gvfs-gphoto2 gvfs-afc gvfs-dnssd glib-networking \
        gnome-keyring gst-plugins-base gst-plugins-good gst-libav ffmpegthumbnailer poppler-glib \
        webp-pixbuf-loader libgsf 7zip ffmpeg python-pillow
fi

if comp_has media; then
    log "Installing image/video viewers..."
    install_desktop_pkgs imv mpv
fi

if comp_has browser; then
    log "Installing Firefox..."
    install_desktop_pkgs firefox
fi

if comp_has screenrec; then
    # Noctalia 官方 noctalia/screen_recorder 插件的后端；截图/剪贴板均由 shell 内置，
    # 不再额外安装 tuzi-screenrec-menu 这类同功能菜单脚本。
    log "Installing Noctalia screen recorder backend..."
    install_optional_pkgs gpu-screen-recorder
fi

if comp_has misc; then
    log "Installing optional small tools..."
    install_optional_pkgs fuzzel timg nwg-look opencode bazaar
fi

# --- Dotfiles & Wallpapers ---
section "Tuzi Noctalia" "Dotfiles & Wallpapers"

log "Preparing dotfiles for selected components..."
STAGE=$(mktemp -d)
cp -a "$PARENT_DIR/noctalia-dotfiles/." "$STAGE/"

# 未选中的组件：删掉它对应的 dotfile 目录
comp_has tools     || rm -rf "$STAGE/.config/fish" "$STAGE/.config/btop" "$STAGE/.config/cava"
comp_has media     || rm -rf "$STAGE/.config/mpv"
comp_has misc      || rm -rf "$STAGE/.config/fuzzel" "$STAGE/.local/share/nwg-look"
comp_has wallpaper || rm -rf "$STAGE/.local/bin"

# 未选中的组件：删掉配置文件里的条件区块
filter_components "$STAGE/.config/noctalia/config.toml"
filter_components "$STAGE/.config/mimeapps.list"
filter_components "$STAGE/.config/fish/config.fish"

log "Deploying user dotfiles..."
force_copy "$STAGE/." "$HOME_DIR"
rm -rf "$STAGE"

log "Deploying Umbriel configuration..."
as_user mkdir -p "$HOME_DIR/.config/umbriel"
force_copy "$PARENT_DIR/umbriel-config/." "$HOME_DIR/.config/umbriel"

if comp_has wallpaper; then
    log "Deploying wallpapers..."
    force_copy "$PARENT_DIR/resources/Wallpapers/." "$HOME_DIR/Pictures/Wallpapers"
fi

# 创建模板文件（文件管理器用）
as_user mkdir -p "$HOME_DIR/Templates"
as_user touch "$HOME_DIR/Templates/new"
if [ ! -e "$HOME_DIR/Templates/new.sh" ]; then
    echo '#!/usr/bin/env bash' | as_user tee "$HOME_DIR/Templates/new.sh" >/dev/null
fi

# 文件管理器侧边栏的书签，只在不存在时创建，重复运行时不改动用户自己的
BOOKMARKS_FILE="$HOME_DIR/.config/gtk-3.0/bookmarks"
if [[ ! -e "$BOOKMARKS_FILE" ]]; then
    {
        for name in DOCUMENTS PICTURES VIDEOS MUSIC DOWNLOAD; do
            dir=$(as_user xdg-user-dir "$name")
            dir="${dir%/}"
            [[ -d "$dir" && "$dir" != "$HOME_DIR" ]] || continue
            uri=$(as_user env LC_ALL=C gio info -a standard::name "$dir" | sed -n 's/^uri: //p')
            echo "$uri ${dir##*/}"
        done
        echo "file://$HOME_DIR/.config .config"
        echo "file://$HOME_DIR/.local"
    } | as_user tee "$BOOKMARKS_FILE" >/dev/null
fi

# --- Tuzi Tools (自带工具包，从本仓库 packages/ 安装) ---
section "Tuzi Noctalia" "Tuzi Tools"
PKG_COMPS=""
comp_has proton && PKG_COMPS="$PKG_COMPS proton"

log "Installing Tuzi tools (tuzi-contrib, pac/pacr${PKG_COMPS:+ +$PKG_COMPS})..."
if exe bash "$PARENT_DIR/packages/install.sh" "" "$PKG_COMPS"; then
    log "Linking tuzi-contrib..."
    as_user tuzi link || warn "Could not link tuzi-contrib commands; run 'tuzi link' as $TARGET_USER later."
else
    warn "Could not install the Tuzi tools from packages/. The desktop still works without them."
fi

# 默认终端链接（部分程序仍会找 xterm）
if command -v kitty &>/dev/null; then
    exe ln -sf /usr/bin/kitty /usr/local/bin/xterm
fi

# --- Flatpak & Theme Integration ---
section "Tuzi Noctalia" "Flatpak & Theme Integration"

if command -v flatpak &>/dev/null; then
    log "Configuring Flatpak overrides and themes..."
    as_user flatpak override --user --filesystem=xdg-data/themes
    as_user flatpak override --user --filesystem="$HOME_DIR/.themes"
    as_user flatpak override --user --filesystem=xdg-config/gtk-4.0
    as_user flatpak override --user --filesystem=xdg-config/gtk-3.0
    as_user flatpak override --user --env=GTK_THEME=adw-gtk3-dark
    as_user flatpak override --user --filesystem=xdg-config/fontconfig
    as_user ln -sfn /usr/share/themes "$HOME_DIR/.local/share/themes"
fi

# --- Firefox policies (only if browser component selected) ---
if comp_has browser; then
    log "Configuring Firefox extensions policy..."
    POL_DIR="/etc/firefox/policies"
    if [ ! -e "$POL_DIR/policies.json" ]; then
        exe mkdir -p "$POL_DIR"
        cat << 'EOF' > "$POL_DIR/policies.json"
{
  "policies": {
    "Extensions": {
      "Install": [
        "https://addons.mozilla.org/firefox/downloads/latest/pywalfox/latest.xpi",
        "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi"
      ]
    }
  }
}
EOF
        exe chmod 755 "$POL_DIR"
        exe chmod 644 "$POL_DIR/policies.json"
    elif grep -q pywalfox "$POL_DIR/policies.json"; then
        log "$POL_DIR/policies.json already exists, leaving it unchanged."
    else
        warn "$POL_DIR/policies.json already exists, leaving it unchanged. To sync Firefox colors, install the Pywalfox extension in Firefox."
    fi
fi

# --- Desktop Cleanup ---
section "Config" "Desktop Cleanup"
log "Hiding unnecessary .desktop icons..."
run_hide_desktop_file

# --- Finalization: Login screen (Noctalia Greeter) ---
section "Final" "Login Screen"
if [ "$SKIP_DM" = true ]; then
    log "Display Manager setup skipped (Conflict found or user opted out)."
else
    setup_noctalia_greeter
fi

log "Module 04n completed."
