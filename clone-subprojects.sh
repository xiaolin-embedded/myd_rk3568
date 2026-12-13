#!/usr/bin/env bash
# 批量拉取 MYD-LR3568 SDK 的 51 个独立子项目存档仓库。
#
# 说明：
#   主线仓库 myd_rk3568 已平铺包含全部源码快照，通常 clone 它一个就够了。
#   本脚本用于单独获取/分享某个子项目的独立仓库（每个子项目一个 GitHub 仓库）。
#   子仓库为快照存档（单 commit，无历史），版本不更新。
#
# 用法：
#   ./clone-subprojects.sh [目标目录]              # 默认 ./subprojects，拉取全部 51 个
#   KEEP_PROXY=1 ./clone-subprojects.sh            # 保留系统代理（默认去掉代理，
#                                                  # 因为 github.com 走代理常返回 502）
#
# 依赖：tools 与 external/camera_engine_rkaiq 两个子仓库含 Git LFS 大文件，
#       克隆时需先安装 git-lfs（apt install git-lfs && git lfs install），
#       否则这两个仓库里会留下 LFS pointer 而非真实文件。
#   ./clone-subprojects.sh ./subprojects app/rkadk # 只拉取指定子项目
#   ./clone-subprojects.sh ./subprojects kernel-6.1 u-boot
set -e

OWNER="xiaolin-embedded"

ALL_PROJECTS="
app/lvgl_demo
app/rkadk
app/rkpartybox
buildroot
debian
device/rockchip
docs
docs/cn
docs/cn/RK3566_RK3568
docs/en
docs/en/RK3566_RK3568
external/alsa-config
external/camera_engine_rkaiq
external/chromium
external/common_algorithm
external/dpdk
external/drm-cursor
external/gstreamer-rockchip
external/libmali
external/linux-rga
external/mpp
external/recovery
external/rk_ethercat_release
external/rknn-toolkit2
external/rknpu2
external/rk_pcba_test
external/rkscript
external/rktoolkit
external/rkupdate
external/rkwifibt
external/rkwifibt-app
external/rockchip-test
external/rockit
external/security/bin
external/security/librkcrypto
external/security/rk_tee_user
external/uac_app
external/uvc_app
external/xserver
kernel-6.1
prebuilts/gcc/linux-x86/aarch64/gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu
prebuilts/gcc/linux-x86/arm/gcc-arm-10.3-2021.07-x86_64-arm-none-linux-gnueabihf
rkbin
tools
u-boot
yocto/build/conf
yocto/meta-browser
yocto/meta-clang
yocto/meta-openembedded
yocto/meta-rockchip
yocto/poky
"

# 第一个参数若是已知项目名，则视为项目列表（用默认目录）；否则视为目标目录
if echo "$ALL_PROJECTS" | grep -qxF -- "$1"; then
  BASE="./subprojects"
else
  BASE="${1:-./subprojects}"
  shift 2>/dev/null || true
fi
TARGETS="$*"
if [ -n "$TARGETS" ]; then
  SELECTED="$TARGETS"
else
  SELECTED="$ALL_PROJECTS"
fi

gitc() {
  if [ "${KEEP_PROXY:-0}" = "1" ]; then
    git "$@"
  else
    env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy git "$@"
  fi
}

count=0; skipped=0; failed=0
for path in $SELECTED; do
  name="myd_rk3568-${path//\//-}"
  dest="$BASE/$path"
  if [ -d "$dest/.git" ]; then
    echo "SKIP  $path"
    skipped=$((skipped+1))
    continue
  fi
  mkdir -p "$(dirname "$dest")"
  echo "CLONE $path  <-  $name"
  if gitc clone --depth 1 "https://github.com/$OWNER/$name.git" "$dest"; then
    count=$((count+1))
  else
    echo "FAIL  $path  ($name)" >&2
    failed=$((failed+1))
  fi
done

echo ""
echo "完成：新拉取 $count 个，跳过 $skipped 个，失败 $failed 个。目录：$BASE"
