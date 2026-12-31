#!/usr/bin/env bash
# 把 packages/ 下的 tuzi 工具安装到系统（需要 root）
# 用法: bash packages/install.sh [DESTDIR] [COMPONENTS]
#   COMPONENTS: 空格分隔的额外组件（proton）；留空则不装额外组件，未传第二参数时默认 proton
set -euo pipefail

BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DESTDIR="${1:-}"
COMPS="${2-proton}"
has_comp() { [[ " $COMPS " == *" $1 "* ]]; }

# --- tuzi-contrib（脚本 + `tuzi` 主调度器）---
install -dm755 "$DESTDIR/usr/lib/tuzi-contrib"
find "$BASE/contrib" -mindepth 2 -maxdepth 2 -type f \
    ! -path "$BASE/contrib/bin/*" ! -path "$BASE/contrib/pkg/*" \
    -exec install -Dm755 {} -t "$DESTDIR/usr/lib/tuzi-contrib/" \;
install -Dm755 "$BASE/contrib/bin/tuzi" "$DESTDIR/usr/bin/tuzi"
install -Dm644 "$BASE/contrib/pkg/tuzi.fish" "$DESTDIR/usr/share/fish/vendor_completions.d/tuzi.fish"
for cmd in quicksave quickload change-grub-theme; do
    if [ -f "$DESTDIR/usr/lib/tuzi-contrib/$cmd" ]; then
        ln -sfn "/usr/lib/tuzi-contrib/$cmd" "$DESTDIR/usr/bin/$cmd"
    fi
done

# --- tuzi-pac (pac / pacr) ---
bash "$BASE/pac/packaging/install.sh" "${DESTDIR:-/}"

# --- tuzi-proton-wrapper（可选组件；仓库自带启动脚本；管理器需 cargo 构建，未装则跳过）---
if has_comp proton; then
    install -Dm755 "$BASE/proton-wrapper/tuzi-proton-wrapper" "$DESTDIR/usr/bin/tuzi-proton-wrapper"
    install -Dm644 "$BASE/proton-wrapper/tuzi-proton-wrapper-run-windows-program.desktop" \
        "$BASE/proton-wrapper/tuzi-proton-wrapper-windows-program-configure.desktop" \
        "$BASE/proton-wrapper/tuzi-proton-wrapper-manager.desktop" \
        "$BASE/proton-wrapper/io.github.tuzi.proton_wrapper_configure.desktop" \
        "$BASE/proton-wrapper/io.github.tuzi.proton_wrapper_manager.desktop" \
        -t "$DESTDIR/usr/share/applications/"
    install -Dm644 "$BASE/proton-wrapper/icons/tuzi-proton.png" \
        "$DESTDIR/usr/share/icons/hicolor/512x512/apps/tuzi-proton.png"
fi

echo "tuzi tools installed (components: ${COMPS:-none})."
