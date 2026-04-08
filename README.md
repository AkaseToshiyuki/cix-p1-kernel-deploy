# CIX P1 Linux Kernel 7.0 Deploy Script

CIX P1 (Orion O6) Linux 内核 7.0 自动部署脚本

---

## English

### Overview

This repository contains an auto-deploy script for building and installing Linux kernel 7.0 with CIX P1 SOC patches on a Radxa Orion O6N device.

### Hardware Support Status

| Component | Status | Notes |
|-----------|--------|-------|
| GPU (Panther) | ✅ Working | `/dev/dri/card0` |
| DP Display | ✅ Working | `/dev/dri/card2` |
| HDMI Display | ✅ Working | Requires monitor connection |
| DP Sound | ✅ Working | ALSA device registered |
| USB | ✅ Working | Keyboard, etc. |
| PCIe | ✅ Working | RTL8125 NIC |
| VPU | ⚠️ FW Required | Needs edk2 1.2.1+ firmware |
| NPU | ⚠️ FW Required | Needs edk2 1.2.1+ firmware |
| DSP Remoteproc | ✅ Working | `remoteproc0` available |

### Prerequisites

- Device: Radxa Orion O6N (CIX P1 SOC)
- OS: Ubuntu 24.04+ / Debian aarch64
- Architecture: aarch64
- Disk: ~30GB free space for kernel build
- Memory: 16GB+ recommended

### UEFI Firmware Requirements

The following UEFI settings **must** be configured:

1. `Device Manager → O/S Hardware Description Selection` → **ACPI**
2. `Device Manager → Platform Configuration → Compliance Configuration → Enable ACPI SCMI` → **Enabled**

Recommended firmware: **edk2 1.2.1** or later

### Usage

```bash
# Clone this repo / 克隆本仓库
git clone https://github.com/AkaseToshiyuki/cix-p1-kernel-deploy.git
cd cix-p1-kernel-deploy

# Run the script / 运行脚本
bash cix_deploy.sh

# Or with sudo password preset / 或预设 sudo 密码
SUDO_PASS=your_password bash cix_deploy.sh
```

### What the Script Does

1. Install build dependencies / 安装编译依赖
2. Clone Linux kernel 7.0-rc4 source / 克隆内核源码
3. Clone CIX patches from cixtech/cix-linux-main / 克隆 CIX 补丁
4. Apply 29 patches for CIX P1 SOC support / 应用 29 个补丁
5. Configure kernel with CIX defconfig / 配置内核
6. Build deb packages / 编译 deb 包
7. Install kernel / 安装内核
8. Configure GRUB with required parameters (`clk_ignore_unused`) / 配置 GRUB
9. Reboot prompt / 重启提示

### Post-Install Verification

```bash
uname -r              # Should show: 7.0.0-rc4+
ls /dev/dri/          # Should show: card0 card1 card2 card3 renderD128
sudo dmesg | grep -i panthor   # GPU driver loaded
```

### Rollback

If the new kernel fails to boot, select `Advanced options for Ubuntu → 7.0.0-XX-generic` in GRUB to boot the old kernel.

To uninstall:

```bash
sudo dpkg -r linux-image-7.0.0-rc4+ linux-headers-7.0.0-rc4+
```

### Known Issues

**VPU/NPU deferred probe**: `platform CIXH5041:00: deferred probe pending: platform: supplier CIXH2011:00 not ready`

This is a firmware issue. Update to edk2 1.2.1+ and ensure ACPI SCMI is enabled in UEFI.

---

## 中文

### 概述

本仓库包含在 Radxa Orion O6N (CIX P1 SOC) 设备上构建并安装 Linux 内核 7.0 的自动部署脚本。

### 硬件支持状态

| 组件 | 状态 | 备注 |
|------|------|------|
| GPU (Panther) | ✅ 正常 | `/dev/dri/card0` |
| DP 显示 | ✅ 正常 | `/dev/dri/card2` |
| HDMI 显示 | ✅ 正常 | 需连接显示器 |
| DP 声音 | ✅ 正常 | ALSA 设备已注册 |
| USB | ✅ 正常 | 键盘等外设正常 |
| PCIe | ✅ 正常 | RTL8125 网卡 |
| VPU | ⚠️ 需固件 | 需要 edk2 1.2.1+ 固件 |
| NPU | ⚠️ 需固件 | 需要 edk2 1.2.1+ 固件 |
| DSP Remoteproc | ✅ 正常 | `remoteproc0` 可用 |

### 前置条件

- 设备: Radxa Orion O6N (CIX P1 SOC)
- 系统: Ubuntu 24.04+ / Debian aarch64
- 架构: aarch64
- 磁盘: ~30GB 可用空间用于内核编译
- 内存: 推荐 16GB+

### UEFI 固件要求

**必须**配置以下 UEFI 选项：

1. `Device Manager → O/S Hardware Description Selection` → **ACPI**
2. `Device Manager → Platform Configuration → Compliance Configuration → Enable ACPI SCMI` → **Enabled**

推荐固件版本: **edk2 1.2.1** 或更高

### 使用方法

```bash
# 克隆本仓库
git clone https://github.com/AkaseToshiyuki/cix-p1-kernel-deploy.git
cd cix-p1-kernel-deploy

# 运行脚本
bash cix_deploy.sh

# 或预设 sudo 密码
SUDO_PASS=0603 bash cix_deploy.sh
```

### 脚本执行流程

1. 安装编译依赖
2. 克隆 Linux 内核 7.0-rc4 源码
3. 克隆 CIX 补丁仓库 (cixtech/cix-linux-main)
4. 应用 29 个 CIX P1 SOC 支持补丁
5. 配置内核 (CIX defconfig)
6. 编译 deb 包
7. 安装内核
8. 配置 GRUB (添加 `clk_ignore_unused` 参数)
9. 提示重启

### 安装后验证

```bash
uname -r              # 应显示: 7.0.0-rc4+
ls /dev/dri/          # 应显示: card0 card1 card2 card3 renderD128
sudo dmesg | grep -i panthor   # GPU 驱动加载信息
```

### 回退方法

如果新内核启动失败，在 GRUB 选单选择 `Advanced options for Ubuntu → 7.0.0-XX-generic` 启动旧内核。

卸载新内核:

```bash
sudo dpkg -r linux-image-7.0.0-rc4+ linux-headers-7.0.0-rc4+
```

### 已知问题

**VPU/NPU deferred probe**: `platform CIXH5041:00: deferred probe pending: platform: supplier CIXH2011:00 not ready`

这是固件问题。更新到 edk2 1.2.1+ 并确保 UEFI 中已开启 ACPI SCMI。

---

## References / 参考

- Kernel source / 内核源码: https://github.com/torvalds/linux
- CIX patches / CIX 补丁: https://github.com/cixtech/cix-linux-main
- VPU driver / VPU 驱动: https://github.com/cixtech/cix_opensource__vpu_driver
- NPU driver / NPU 驱动: https://github.com/cixtech/cix_opensource__npu_driver