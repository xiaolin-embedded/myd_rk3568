# MYD-LR3568 SDK 仓库使用说明

本仓库用于跟踪 **米尔 MYD-LR3568（Rockchip RK3568）Linux SDK** 的原始内容
以及后续所有定制改动。基线版本：

- Manifest：`rk3566_rk3568_linux6.1_release_v1.1.0_20241220.xml`
- 内核：Linux 6.1；根文件系统：Buildroot 2024.02（另含 Debian / Yocto 方案）
- 初始提交：`Init: pristine MYD-LR3568 SDK baseline`（本地与远端均为 `a97f24a`）

## 一、仓库结构（两层）

GitHub 账号 `xiaolin-embedded` 下共 52 个相关仓库：

| 层级 | 仓库 | 内容 | 提交数 |
|---|---|---|---|
| 主线 | `myd_rk3568` | **全部源码平铺快照**（约 16.5 万文件）+ manifest + 本说明 | 2 |
| 子项目 ×51 | `myd_rk3568-<子项目路径>` | 每个子项目单独一个仓库（kernel、u-boot、buildroot、external/* 等） | 1（快照） |

- 子仓库名规则：路径里的 `/` 换成 `-`，例如 `device/rockchip` → `myd_rk3568-device-rockchip`，
  `yocto/build/conf` → `myd_rk3568-yocto-build-conf`。
- 子仓库是**快照存档**：单 commit、无历史，版本固定不更新。用途是单独查看/分享某个子项目。
- **日常开发只需主线仓库**：源码已全部平铺，改动直接提交到 `myd_rk3568` 即可。
  子仓库不必克隆，也不必同步改动。

## 二、跟踪策略与取舍

| 内容 | 处理方式 | 原因 |
|---|---|---|
| 各子项目源码、板级配置、脚本、文档文本 | 正常跟踪（约 16.5 万文件） | 日常改动对象，`git diff` 可直接看到每次修改 |
| `manifest` 与 `project.list`（`.repo/manifests/*`） | 强制跟踪 | 记录 SDK 版本与全部子项目 revision，是还原 SDK 的钥匙 |
| `.repo/project-objects/`、各子项目 git 历史 | 忽略（约 20G） | 体积过大；完整历史可用 manifest 重新 `repo sync` |
| 预编译二进制（`*.so *.a *.bin *.img` 等）、构建产物 | 忽略 | 厂商发布物，非源码；且 GitHub 单文件上限 100MB |
| 原始 `.git` 软链 | 改名为 `.git.repo-link` 并忽略 | 否则 git 会把子目录当独立仓库，无法递归跟踪源码 |

说明：

- **没有用 submodule**。原 SDK 通过 Google `repo` 管理，49 个子项目原始 remote 是本地
  镜像路径 `../../`，没有公开上游；转 submodule 需为每个子仓库建立远端并推送完整历史
  （其中数个仓库历史含 >100MB 文件，GitHub 会拒收）。因此主线仓库采用平铺快照，
  另外把 51 个子项目源码以单 commit 快照形式存到独立仓库。
- **大文件**主线仓库用 `.gitignore` 排除（厂商发布物，非源码）。但以下 3 个原始
  大二进制已用 **Git LFS** 纳入对应子仓库，已完整保存，无遗漏：
  - `tools`: `linux/PinDebug/pin_debug_tool_v1.11_for_linux.tar`（170MB）
  - `external/camera_engine_rkaiq`: 两个 `libgenMeshLib.a`（108MB + 100MB）
  - 这三个文件在子仓库中是 LFS pointer，clone 时由 git-lfs 自动下载真实内容。
- 子仓库 `.gitattributes` 已配置精确路径的 LFS 规则；其余 <100MB 的二进制
  （如 tools 里 79M/58M/57M/52M 的压缩包）以普通 Git 对象存储，不占 LFS 配额。

## 三、clone 之后的操作

### 1. 克隆主线仓库（日常开发只需这一步）

```bash
# github.com 走代理时常返回 502；若直连正常，去掉 env -u 前缀即可
env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
  git clone https://github.com/xiaolin-embedded/myd_rk3568.git
cd myd_rk3568

# 本仓库没有 submodule，源码已平铺，无需 git submodule update
# 确认版本信息（已入库）
cat .repo/manifest.xml
cat .repo/manifests/release/rk3566_rk3568_linux6.1_release_v1.1.0_20241220.xml
```

### 2. （可选）拉取某个子项目的独立仓库

```bash
# 全部 51 个子仓库，克隆到 ./subprojects/<原路径>
./clone-subprojects.sh

# 只拉取指定子项目（用默认 ./subprojects 目录）
./clone-subprojects.sh kernel-6.1
./clone-subprojects.sh kernel-6.1 u-boot rkbin

# 指定目标目录 + 指定项目
./clone-subprojects.sh /work/subs external/rknpu2 yocto/poky

# 若网络必须走代理
KEEP_PROXY=1 ./clone-subprojects.sh
```

仓库名映射：`myd_rk3568-<路径中/换成->`。完整 51 个项目清单见脚本内 `ALL_PROJECTS`。

### 3. 编译

```bash
# U-Boot 依赖 python2。Ubuntu 24.04 无自带 python2，
# 可用 SDK 自带 Python-2.7.18 源码安装到用户目录（本机为 /home/zaiwei/.local/bin）
export PATH=/home/zaiwei/.local/bin:$PATH

# 选板级配置并全量编译
./build.sh rockchip_rk3568_myd_lr3568x_core_defconfig
./build.sh all 2>&1 | tee full-build-local.log

# 产物
ls -lh output/firmware/update.img
```

## 四、恢复完整 repo 多仓库环境（可选）

本仓库只保存源码快照与 manifest，不含 `.repo` 对象历史。若要恢复完整 repo 管理
（可 `repo sync` 切版本），需要原始 SDK 镜像，或把 manifest 里的 remote `../../`
改为可达地址后重新 init：

```bash
mkdir myd-full && cd myd-full
repo init -u <可达的 manifests 仓库地址> -m rk3566_rk3568_linux6.1_release.xml
repo sync
```

## 五、日常改动如何跟踪

主线仓库直接改源码/配置后正常提交，diff 会精确显示改动：

```bash
git status
git diff
git add <改动文件>
git commit -m "描述你的改动"
git push
```

被忽略的大二进制若确实要纳入，用 `git add -f <file>`（注意 100MB 上限），或改用 Git LFS。

## 六、推送到 GitHub 的代理说明

本机代理对 github.com 返回 502，所有 push/clone/ls-remote 都用去代理方式：

```bash
env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
  git push origin main
```
