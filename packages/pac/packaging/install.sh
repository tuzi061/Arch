#!/usr/bin/env bash
# 把 pac 和 pacr 需要的文件装到指定的目录，打包时使用：packaging/install.sh <目录>
set -euo pipefail
dest="${1:?用法：packaging/install.sh <目录>}"
cd "$(dirname "${BASH_SOURCE[0]}")/.."

install -Dm755 bin/pac bin/pacr -t "$dest/usr/bin"
install -Dm644 lib/*.sh -t "$dest/usr/lib/tuzi-pac/lib"
install -Dm644 prompts/*.md -t "$dest/usr/lib/tuzi-pac/prompts"
install -Dm644 completions/*.fish -t "$dest/usr/share/fish/vendor_completions.d"
