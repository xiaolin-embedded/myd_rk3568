#!/usr/bin/env bash
# 补全主线仓库 clone 后缺失的编译必需二进制（交叉工具链 + rkbin 固件）。
#
# 背景：主线仓库的 .gitignore 排除了 *.so / *.a / *.elf 等二进制，导致 clone
#       出来的 SDK 缺少编译必需文件，典型报错：
#         - aarch64-none-linux-gnu-gcc: '-fuse-linker-plugin', but liblto_plugin.so not found
#         - cp: cannot stat '.../rkbin/bin/rk35/rk3568_bl31_v1.44.elf': No such file
#       这些文件的完整副本保存在对应的独立子仓库中，本脚本从那里取回并补全。
#
# 用法：clone 主线仓库后、编译前，在 SDK 根目录执行一次：
#   ./restore-binaries.sh
#
# 说明：只补齐文件，不改动源码；重复执行安全（覆盖式解压）。
#       网络走 github.com 时若返回 502，脚本已自动去代理。
#       需要网络下载约 400MB（两个工具链 ~380MB + rkbin 25MB）。
set -e

OWNER="xiaolin-embedded"
ROOT="$(cd "$(dirname "$0")" && pwd)"

fetch_and_extract() {
	local repo="$1" dest="$2" label="$3"
	echo "=== 补全 $label -> $dest ==="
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

# 1) 交叉工具链（含 sysroot 库与 LTO 插件）
TC="$ROOT/prebuilts/gcc/linux-x86"
fetch_and_extract \
	"myd_rk3568-prebuilts-gcc-linux-x86-aarch64-gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu" \
	"$TC/aarch64/gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu" "aarch64 工具链"
fetch_and_extract \
	"myd_rk3568-prebuilts-gcc-linux-x86-arm-gcc-arm-10.3-2021.07-x86_64-arm-none-linux-gnueabihf" \
	"$TC/arm/gcc-arm-10.3-2021.07-x86_64-arm-none-linux-gnueabihf" "arm 工具链"

# 2) rkbin 固件（含 BL31/BL32/DDR 的 .elf/.bin）
fetch_and_extract "myd_rk3568-rkbin" "$ROOT/rkbin" "rkbin 固件"

echo ""
echo "编译必需二进制补全完成。可继续："
echo "  ./build.sh rockchip_rk3568_myd_lr3568x_core_defconfig"
echo "  ./build.sh all"
echo ""
echo "验证："
echo "  ls -l $TC/aarch64/gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu/libexec/gcc/aarch64-none-linux-gnu/10.3.1/liblto_plugin.so"
echo "  ls -l $ROOT/rkbin/bin/rk35/rk3568_bl31_v1.44.elf"
