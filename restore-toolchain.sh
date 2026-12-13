#!/usr/bin/env bash
# 补全主线仓库 clone 后缺失的交叉工具链二进制文件。
#
# 背景：主线仓库的 .gitignore 排除了 *.so / *.a 等二进制，导致 clone 出来的
#       prebuilts/ 工具链缺少 sysroot 库与 LTO 插件（如 liblto_plugin.so），
#       直接编译会在 U-Boot / Buildroot 阶段失败。
#       完整的工具链已保存在两个独立子仓库中，本脚本从那里取回并补全。
#
# 用法：clone 主线仓库后、编译前，在 SDK 根目录执行一次：
#   ./restore-toolchain.sh
#
# 说明：只补齐文件，不改动源码；重复执行安全（覆盖式解压）。
#       网络走 github.com 时若返回 502，脚本已自动去代理。
set -e

OWNER="xiaolin-embedded"
ROOT="$(cd "$(dirname "$0")" && pwd)"
DEST="$ROOT/prebuilts/gcc/linux-x86"

AARCH64_REPO="myd_rk3568-prebuilts-gcc-linux-x86-aarch64-gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu"
ARM_REPO="myd_rk3568-prebuilts-gcc-linux-x86-arm-gcc-arm-10.3-2021.07-x86_64-arm-none-linux-gnueabihf"

fetch_and_extract() {
	local repo="$1" dest="$2" label="$3"
	echo "=== 补全 $label 工具链 -> $dest ==="
	local tarball="/tmp/${repo}-main.tar.gz"
	if [ ! -s "$tarball" ]; then
		echo "下载 $repo ..."
		env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
			curl -fL --retry 3 -o "$tarball" \
			"https://codeload.github.com/$OWNER/$repo/tar.gz/refs/heads/main"
	fi
	mkdir -p "$dest"
	# tarball 顶层是 <repo>-main/，用 --strip-components=1 剥掉
	# --touch: 不恢复原始 mtime（某些受限环境禁止 utime，加此参数避免报错）
	tar xzf "$tarball" --strip-components=1 --touch -C "$dest"
	echo "完成：$label"
}

fetch_and_extract "$AARCH64_REPO" \
	"$DEST/aarch64/gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu" "aarch64"
fetch_and_extract "$ARM_REPO" \
	"$DEST/arm/gcc-arm-10.3-2021.07-x86_64-arm-none-linux-gnueabihf" "arm"

echo ""
echo "工具链补全完成。可继续 ./build.sh all。"
echo "验证：ls -l $DEST/aarch64/gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu/libexec/gcc/aarch64-none-linux-gnu/10.3.1/liblto_plugin.so"
