# MYD-LR3568 SDK 基线仓库使用说明

本仓库用于跟踪 **米尔 MYD-LR3568（Rockchip RK3568）Linux SDK** 的原始内容
以及后续所有定制改动。基线版本：

- Manifest：`rk3566_rk3568_linux6.1_release_v1.1.0_20241220.xml`
- 内核：Linux 6.1；根文件系统：Buildroot 2024.02（另含 Debian / Yocto 方案）
- 初始提交：`Init: pristine MYD-LR3568 SDK baseline`

## 一、仓库结构与跟踪策略

这套 SDK 原本由 Google `repo` 工具管理，包含约 49 个子项目
（kernel、u-boot、buildroot、device/rockchip、external/* 等）。本仓库采用
**单一 git 仓库快照 + manifest** 的方式跟踪，取舍如下：

| 内容 | 处理方式 | 原因 |
|---|---|---|
| 各子项目源码、板级配置、脚本、文档文本 | **正常跟踪**（约 16.5 万个文件） | 这是日常改动的对象，`git diff` 可直接看到每次修改 |
| `manifest` 与 `project.list`（`.repo/manifests/*`） | **强制跟踪** | 记录 SDK 版本与全部子项目 revision，是还原 SDK 的钥匙 |
| `.repo/project-objects/`、各子项目 git 历史 | 忽略（约 20G） | 体积过大；完整历史可用 manifest 重新 `repo sync` |
| 预编译二进制（`*.so *.a *.bin *.img` 等）、构建产物 | 忽略 | 厂商发布物，非源码；且 GitHub 单文件上限 100MB |
| 原始 `.git` 软链 | 改名为 `.git.repo-link` 并忽略 | 否则 git 会把子目录当独立仓库，无法递归跟踪源码 |

关于 submodule：原始 49 个子项目的 remote 是本地镜像路径 `../../`，没有公开上游；
若要转成可分享的 submodule，需先为每个子仓库建立可访问的远端并推送历史
（其中数个仓库历史含 >100MB 文件，且 GitHub 对短时间内建仓有限流）。成本很高，
故当前不采用。若将来确实需要多仓库结构，以入库的 manifest 走 `repo` 方案更稳妥。

关于大文件：当前用 `.gitignore` 排除。若某个大文件后续需要纳入版本管理，
可用 Git LFS（`git lfs track "*.xxx"` 后重新 `git add`），但注意流量与仓库配额。

## 二、clone 之后的操作

```bash
# 1. 克隆（走代理时 github.com 可能 502，必要时临时去掉代理）
env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
  git clone https://github.com/xiaolin-embedded/myd_rk3568.git
cd myd_rk3568

# 2. 本仓库没有 submodule，无需 git submodule update —— 源码已平铺在目录中。

# 3. 确认版本信息（已入库）
cat .repo/manifest.xml
cat .repo/manifests/release/rk3566_rk3568_linux6.1_release_v1.1.0_20241220.xml

# 4. 编译前需 python2（U-Boot 依赖）。Ubuntu 24.04 无自带 python2，
#    可用 SDK 自带的 Python-2.7.18 源码安装到用户目录，Make 时确认可访问。

# 5. 选板级配置并全量编译
export PATH=/home/zaiwei/.local/bin:$PATH     # 指向你的 python2
./build.sh rockchip_rk3568_myd_lr3568x_core_defconfig
./build.sh all

# 6. 产物
ls -lh output/firmware/update.img
```

## 三、恢复完整 repo 多仓库环境（可选）

本仓库只保存源码快照与 manifest，不含 `.repo` 对象历史。若要恢复完整的
repo 管理（可 `repo sync` 切版本），需要原始 SDK 镜像或把 manifest 里的
remote `../../` 改为可达地址后重新 init：

```bash
mkdir myd-full && cd myd-full
repo init -u <可达的 manifests 仓库地址> -m rk3566_rk3568_linux6.1_release.xml
repo sync
```

## 四、日常改动如何跟踪

直接改源码或配置，然后正常提交即可，diff 会精确显示你改了什么：

```bash
git status
git diff
git add <改动文件>
git commit -m "描述你的改动"
git push
```

被忽略的大二进制若确实要纳入，用 `git add -f <file>`（注意 100MB 上限），
或改用 Git LFS。
