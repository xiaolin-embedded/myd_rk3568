# MYD-LR3568 SDK 从零上手指南

本指南带你从 GitHub 拉取源码到编译出可烧录固件。适用于全新机器/全新目录。

- 主线仓库：https://github.com/xiaolin-embedded/myd_rk3568.git
- SDK 版本：manifest `rk3566_rk3568_linux6.1_release_v1.1.0_20241220`，Linux 6.1 + Buildroot 2024.02

---

## 0. 前置依赖（Ubuntu/Debian）

```bash
sudo apt update
sudo apt install -y git repo ssh build-essential bison flex libssl-dev \
  libncurses-dev device-tree-compiler python3 python-is-python3 \
  unzip 7z curl wget file cpio rsync kmod bc xz-utils
```

**Python2 必须**（U-Boot / 老脚本依赖，Ubuntu 24.04 已移除 python2）。
推荐从源码快速安装到用户目录（不影响系统）：

```bash
# 方式A：用现成的 python2（本机已装在 ~/.local/bin，把你机器上的路径加进 PATH 即可）
export PATH="$HOME/.local/bin:$PATH"
python2 --version    # 应输出 Python 2.7.18

# 方式B：全新机器没有 python2，用 SDK 兼容的 2.7.18 源码编译
# （若仓库里没有 Python-2.7.18.tgz，可从 https://www.python.org/ftp/python/2.7.18/ 下载）
wget -q https://www.python.org/ftp/python/2.7.18/Python-2.7.18.tgz
tar xf Python-2.7.18.tgz && cd Python-2.7.18
./configure --prefix="$HOME/.local/python2" --enable-unicode=ucs4
make -j$(nproc) && make install
mkdir -p "$HOME/.local/bin"
ln -sf "$HOME/.local/python2/bin/python2.7" "$HOME/.local/bin/python2"
export PATH="$HOME/.local/bin:$PATH"
python2 --version
```

> 关键：后续所有 `./build.sh` 命令都需在一个已 `export PATH="$HOME/.local/bin:$PATH"` 的终端里执行。

---

## 1. 拉取源码

主线仓库已把全部源码**平铺**在目录里，**没有 submodule**，clone 下来即可编译，
无需 `repo sync`，也无需拉取 51 个子仓库（那些只是各子项目的独立存档）。

```bash
# github.com 走代理常返回 502；若你的网络直连正常，去掉 env -u 前缀即可
env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
  git -c http.version=HTTP/1.1 clone \
  https://github.com/xiaolin-embedded/myd_rk3568.git
cd myd_rk3568

# 确认版本信息（已入库）
cat .repo/manifest.xml
```

`http.version=HTTP/1.1` 用于规避 GnuTLS `recv error -110`，建议保留。

**clone 后、编译前必须先补全编译必需的二进制**（约 400MB，一次性）：

```bash
./restore-binaries.sh
```

主线仓库的 `.gitignore` 排除了 `*.so`/`*.a`/`*.elf` 等二进制，clone 出来的
SDK 缺两类文件，直接编译会报下面两种错，该脚本一次性从对应子仓库取回补全，
重复执行安全：

- `prebuilts/` 交叉工具链缺 sysroot 库和 LTO 插件 → U-Boot 阶段报
  `liblto_plugin.so not found`
- `rkbin/` 固件缺 BL31/BL32/DDR 的 `.elf`/`.bin` → U-Boot 打包阶段报
  `cp: cannot stat '.../rkbin/bin/rk35/rk3568_bl31_v1.44.elf'`

> `restore-toolchain.sh` 是旧名字，现已软链到 `restore-binaries.sh`，两者等价。

补全后验证：

```bash
ls -l prebuilts/gcc/linux-x86/aarch64/gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu/libexec/gcc/aarch64-none-linux-gnu/10.3.1/liblto_plugin.so
ls -l rkbin/bin/rk35/rk3568_bl31_v1.44.elf
```

**只有在你想单独研究/分享某个子项目时**，才按需拉取独立子仓库（含 Git LFS，
需先 `sudo apt install git-lfs && git lfs install`）：

```bash
./clone-subprojects.sh kernel-6.1          # 单个
./clone-subprojects.sh                      # 全部 51 个到 ./subprojects/
```

---

## 2. 选择板级配置

两个 defconfig，区别只在根文件系统：

| defconfig | 根文件系统 | 用途 |
|---|---|---|
| `rockchip_rk3568_myd_lr3568x_core_defconfig` | `rk3568_myir_core` | 精简，推荐先用 |
| `rockchip_rk3568_myd_lr3568x_full_defconfig` | `rk3568_myir_full` | 完整功能 |

```bash
export PATH="$HOME/.local/bin:$PATH"
./build.sh rockchip_rk3568_myd_lr3568x_core_defconfig
```

如需改内核/uboot/buildroot 细节配置：

```bash
./build.sh kernel-config       # 内核 menuconfig（别名 kconfig）
./build.sh buildroot-config    # Buildroot menuconfig（别名 bconfig）
./build.sh config              # 修改 SDK 板级 defconfig
./build.sh menuconfig          # SDK 全局 menuconfig
```

> U-Boot 配置通过 `./build.sh config` 里的 `RK_UBOOT_CFG` 指定（当前为 `myd_lr3568x`），
> 没有独立的 uboot-config 命令。除 kernel/buildroot 外，其余组件都先用 `config` 调整。

---

## 3. 全量编译

```bash
./build.sh all 2>&1 | tee full-build.log
```

流程依次是 loader → U-Boot → kernel → rootfs → recovery → firmware 打包。
编译时间较长（首次通常 30~90 分钟，取决于机器）。

查看所有可用命令：

```bash
./build.sh help
```

---

## 4. 产物与烧录

```bash
# 最终固件
ls -lh output/firmware/update.img

# 各阶段产物
ls -lh output/firmware/        # loader / uboot / kernel / rootfs / update.img
ls -lh kernel-6.1/...          # 视具体配置
```

- 烧录工具：仓库 `tools/windows/RKDevTool/` 下有 Rockchip 驱动和升级工具。
- 常见流程：设备进入 MaskRom/Loader 模式 → 用 RKDevTool 导入 `update.img` → 升级 → 重启。

---

## 5. 日常改动与提交

主线仓库直接改源码/配置，正常 git 提交即可，diff 精确可见：

```bash
git status
git diff
git add <改动文件>
git commit -m "描述改动"
# github.com 去代理推送
env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy git push origin main
```

注意：`.gitignore` 排除了大二进制（厂商发布物）和构建产物（`output/` 等）；
若确实要纳入某个大文件，用 Git LFS（`git lfs track "<路径>"` 后重新 `git add`）。

---

## 附：常见问题

| 现象 | 原因 | 处理 |
|---|---|---|
| `GnuTLS recv error (-110)` | HTTP/2 + 网络问题 | clone/push 加 `-c http.version=HTTP/1.1` |
| 代理 502 | github.com 走代理失败 | 命令前加 `env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy` |
| python 相关报错 | 没找到 python2 | 确认 `python2 --version` 可用，PATH 已导出 |
| clone 的子仓库里是大文件 pointer | 没装 git-lfs | `sudo apt install git-lfs && git lfs install && git lfs pull` |
| `cd: .../device/rockchip/.chip: No such file` 或 `No available defconfigs` | 旧 clone 缺少 `.chip` 软链接 | 仓库已修复；若用旧 clone，执行 `ln -rsn device/rockchip/.chips/rk3566_rk3568 device/rockchip/.chip`，或重新 clone |
| `'-fuse-linker-plugin', but liblto_plugin.so not found` | clone 的交叉工具链缺 `.so`/`.a` | 编译前先跑 `./restore-binaries.sh` 补全 |
| `cp: cannot stat '.../rkbin/bin/rk35/rk3568_bl31_v1.44.elf'` | clone 的 rkbin 缺 `.elf` 固件 | 编译前先跑 `./restore-binaries.sh` 补全（含 rkbin） |

更多仓库结构细节见 `REPO-GUIDE.md`。
