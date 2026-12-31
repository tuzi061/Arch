# Tuzi Arch Setup — Noctalia + Umbriel

基于 [SHORiN-KiWATA/shorin-arch-setup](https://github.com/SHORiN-KiWATA/shorin-arch-setup) 的二改版本：
桌面为 **Noctalia + Umbriel**（原 Noctalia + Niri），文件管理器 **Luciole**，登录界面 **Noctalia Greeter**，
便利命令与配置改名为 `tuzi` 系列。感谢原作者 SHORiN-KiWATA。

## 使用方法

```bash
curl -L https://raw.githubusercontent.com/tuzi061/umbriel-noctalia-setup/main/strap.sh | bash
```

`strap.sh` 会从本仓库拉取 main 分支的 tarball 到 `/tmp/tuzi-arch-setup` 并执行 `install.sh`。

## 安装流程

1. **选桌面**：`Tuzi_Noctalia_Umbriel`（或 `No_Desktop`）
2. **选可选模块**（fzf 多选）：`IWD WiFi Backend`、`Hardware Drivers`（chwd）
3. **选镜像源**（中国 MirrorZ / 国外 reflector）
4. 更新系统，按顺序执行模块：
   `00-btrfs-init.sh`（snapper 快照 + 回档命令）→ `01a-base.sh`（编辑器 nvim + LazyVim、字体、locale、archlinuxcn、yay/paru）→
   `02a-user.sh`（用户 / sudo / 目录）→ `02b-musthave.sh`（音频、输入法、蓝牙、电源、常用工具、flatpak）→
   可选模块 → `03c-snapshot-before-desktop.sh` → `04n-tuzi-umbriel-noctalia.sh` → `05-verify-desktop.sh`
5. 收尾清理并提示重启

## 桌面组件（安装时勾选）

`04n` 会在 `fzf` 里询问要安装哪些组件（默认全选）：

| 组件 | 装什么 | 联动配置 |
|---|---|---|
| `tools` | fish / starship / zoxide / eza / bat / yazi / cava / fzf / fd / ripgrep / fastfetch / btop / jq / imagemagick / libnotify / 终端字体 | fish、btop、cava 配置，Noctalia 的 starship、fastfetch 模板 |
| `filepreview` | gvfs 全套 / gnome-keyring / gst-plugins / ffmpegthumbnailer / poppler-glib / webp / libgsf / 7zip / ffmpeg / python-pillow | — |
| `browser` | firefox | Firefox 扩展策略（pywalfox、uBlock）、Noctalia pywalfox 模板、`Mod+B` |
| `media` | imv / mpv | mimeapps 图片、视频关联，mpv 配置 |
| `screenrec` | gpu-screen-recorder（Noctalia 官方录屏插件所需后端） | 启用 `noctalia/screen_recorder` 插件（状态栏/控制中心操作，无额外快捷键） |
| `proton` | `tuzi-proton-wrapper` | mimeapps `.exe` 关联 |
| `wallpaper` | 壁纸图片、`random-anime-wallpaper-noctalia` | `Mod+Shift+F10`、fish 的 `raw` 函数 |
| `misc` | fuzzel / timg / nwg-look / opencode / bazaar | fuzzel、nwg-look 配置，`Mod+Alt+O` |

核心桌面始终安装：`umbriel`、`noctalia`、`luciole`、`kitty`、`xdg-terminal-exec`、
`xdg-desktop-portal-gtk`、`sound-theme-freedesktop`、`adw-gtk-theme`、`breeze-cursors`，登录界面为
`greetd` + `noctalia-greeter`；自带工具包 `tuzi-contrib`（`tuzi`、`quicksave`、`quickload`、`sysup`、`clean` 等）与
`pac` / `pacr` 常驻安装。

**内置功能不重复安装**：截图（区域/窗口/显示器 + 标注编辑器 + 复制到剪贴板）由 Umbriel 与 Noctalia 内置，
`Print` / `Shift+Print` / `Ctrl+Print` 直接使用，无需 grim / slurp / swappy / satty；剪贴板历史由 Noctalia 内置，
无需 cliphist / clipse / copyq / wl-clipboard；录屏使用 Noctalia 官方 `noctalia/screen_recorder` 插件，
仅勾选 `screenrec` 时安装其必需的 `gpu-screen-recorder` 后端。

**合成器快捷键**：`umbriel-config/60-binds.toml` 采用 Umbriel 官方默认 `[keybinds]` 全表，
仅新增 `Mod+E` 打开 Luciole 文件管理器、`Mod+B` 打开 Firefox 浏览器。

取消勾选的组件，其 dotfile 目录和配置里的条件区块（`# >>> if <组件>` … `# <<< end`）会在部署时一并删掉，
不会留下无效配置。选择结果保存在 `~/.config/tuzi-setup/components.list`。

## 配置文件位置

- Umbriel：`umbriel-config/` → `~/.config/umbriel/`（`config.toml` include 8 个分节文件，`60-binds.toml` 为官方默认键位 + `Mod+E`/`Mod+B`）
- Noctalia 与终端套件：`noctalia-dotfiles/` → `~/`

## License

Unless otherwise noted, original scripts, configuration files, and dotfiles in this repository are licensed under the GNU Affero General Public License v3.0 or later. See [LICENSE](LICENSE).

Third-party resources keep their original licenses and copyright notices. See [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
