# CIX P1 Linux Kernel 7.0 Deploy Script

CIX P1 (Orion O6) Linux 内核 7.0 自动部署脚本

---

## English

### Overview

This repository contains auto-deploy scripts for building and installing Linux kernel 7.0 with CIX P1 SOC patches, plus VPU/NPU DKMS drivers on a Radxa Orion O6N device.

### Hardware Support Status

| Component | Status | Notes |
|-----------|--------|-------|
| GPU (Panther) | ✅ Working | `/dev/dri/card0` |
| DP Display | ✅ Working | `/dev/dri/card2` |
| HDMI Display | ✅ Working | Requires monitor connection |
| DP Sound | ✅ Working | ALSA device registered |
| USB | ✅ Working | Keyboard, etc. |
| PCIe | ✅ Working | RTL8125 NIC |
| VPU | ⚠️ FW Required | DKMS driver installed, needs edk2 1.2.1+ firmware |
| NPU | ⚠️ FW Required | DKMS driver installed, needs edk2 1.2.1+ firmware |
| DSP Remoteproc | ✅ Working | `remoteproc0` available |

### Prerequisites

- Device: Radxa Orion O6N (CIX P1 SOC)
- OS: Ubuntu 24.04+ / Debian aarch64
- Architecture: aarch64
- Disk: ~40GB free space for kernel + drivers build
- Memory: 16GB+ recommended

### UEFI Firmware Requirements

The following UEFI settings **must** be configured:

1. `Device Manager → O/S Hardware Description Selection` → **ACPI**
2. `Device Manager → Platform Configuration → Compliance Configuration → Enable ACPI SCMI` → **Enabled**

Recommended firmware: **edk2 1.2.1** or later

### Quick Start

```bash
# Clone this repo / 克隆本仓库
git clone https://github.com/AkaseToshiyuki/cix-p1-kernel-deploy.git
cd cix-p1-kernel-deploy

# 1. Build and install kernel / 编译安装内核
bash cix_deploy.sh

# 2. Reboot / 重启
sudo reboot

# 3. Build and install VPU/NPU drivers / 编译安装 VPU/NPU 驱动
bash cix_vpu_npu_deploy.sh

# 4. Load drivers / 加载驱动
sudo modprobe amvx   # VPU
sudo modprobe aipu   # NPU
```

Or with sudo password preset / 或预设 sudo 密码:

```bash
SUDO_PASS=your_password bash cix_deploy.sh
SUDO_PASS=your_password bash cix_vpu_npu_deploy.sh
```

### Scripts

#### cix_deploy.sh

Deploys Linux kernel 7.0 with CIX P1 SOC patches.

**Steps:**
1. Install build dependencies / 安装编译依赖
2. Clone Linux kernel 7.0-rc4 source / 克隆内核源码
3. Clone CIX patches from cixtech/cix-linux-main / 克隆 CIX 补丁
4. Apply 29 patches for CIX P1 SOC support / 应用 29 个补丁
5. Configure kernel with CIX defconfig / 配置内核
6. Build deb packages / 编译 deb 包
7. Install kernel / 安装内核
8. Configure GRUB with required parameters (`clk_ignore_unused`) / 配置 GRUB
9. Reboot prompt / 重启提示

#### cix_vpu_npu_deploy.sh

Builds and installs VPU/NPU DKMS drivers.

**Dependencies:** kernel must be already deployed (cix_deploy.sh)

**Steps:**
1. Install DKMS build dependencies / 安装 DKMS 编译依赖
2. Clone VPU driver repo / 克隆 VPU 驱动仓库
3. Clone NPU driver repo / 克隆 NPU 驱动仓库
4. Build VPU DKMS packages / 编译 VPU DKMS 包
5. Build NPU DKMS packages / 编译 NPU DKMS 包
6. Install all DKMS packages / 安装所有 DKMS 包

### Post-Install Verification

```bash
# Kernel
uname -r              # Should show: 7.0.0-rc4+
ls /dev/dri/          # Should show: card0 card1 card2 card3 renderD128

# Drivers
ls /lib/modules/$(uname -r)/updates/dkms/
dkms status

# Load VPU/NPU (requires firmware update for full functionality)
sudo modprobe amvx   # VPU
sudo modprobe aipu   # NPU
lsmod | grep -E "amvx|aipu"
```

### Rollback

If the new kernel fails to boot, select `Advanced options for Ubuntu → 7.0.0-XX-generic` in GRUB to boot the old kernel.

To uninstall:

```bash
# Kernel
sudo dpkg -r linux-image-7.0.0-rc4+ linux-headers-7.0.0-rc4+

# VPU/NPU drivers
sudo dpkg -r cix-vpu-driver-dkms cix-vpu-firmware cix-npu-driver-dkms
sudo rm -rf /var/lib/dkms/aipu /var/lib/dkms/cix-vpu-driver
```

### Known Issues

**VPU/NPU deferred probe**: `platform CIXH5041:00: deferred probe pending: platform: supplier CIXH2011:00 not ready`

This is a firmware issue. Update to edk2 1.2.1+ and ensure ACPI SCMI is enabled in UEFI. The DKMS drivers are correctly installed but hardware cannot probe without firmware support.

---

## 中文

### 概述

本仓库包含在 Radxa Orion O6N (CIX P1 SOC) 设备上构建并安装 Linux 内核 7.0 及 VPU/NPU DKMS 驱动的自动部署脚本。

### 硬件支持状态

| 组件 | 状态 | 备注 |
|------|------|------|
| GPU (Panther) | ✅ 正常 | `/dev/dri/card0` |
| DP 显示 | ✅ 正常 | `/dev/dri/card2` |
| HDMI 显示 | ✅ 正常 | 需连接显示器 |
| DP 声音 | ✅ 正常 | ALSA 设备已注册 |
| USB | ✅ 正常 | 键盘等外设正常 |
| PCIe | ✅ 正常 | RTL8125 网卡 |
| VPU | ⚠️ 需固件 | DKMS 已装，需 edk2 1.2.1+ 固件 |
| NPU | ⚠️ 需固件 | DKMS 已装，需 edk2 1.2.1+ 固件 |
| DSP Remoteproc | ✅ 正常 | `remoteproc0` 可用 |

### 前置条件

- 设备: Radxa Orion O6N (CIX P1 SOC)
- 系统: Ubuntu 24.04+ / Debian aarch64
- 架构: aarch64
- 磁盘: ~40GB 可用空间用于内核和驱动编译
- 内存: 推荐 16GB+

### UEFI 固件要求

**必须**配置以下 UEFI 选项：

1. `Device Manager → O/S Hardware Description Selection` → **ACPI**
2. `Device Manager → Platform Configuration → Compliance Configuration → Enable ACPI SCMI` → **Enabled**

推荐固件版本: **edk2 1.2.1** 或更高

### 快速开始

```bash
# 克隆本仓库
git clone https://github.com/AkaseToshiyuki/cix-p1-kernel-deploy.git
cd cix-p1-kernel-deploy

# 1. 编译安装内核
bash cix_deploy.sh

# 2. 重启
sudo reboot

# 3. 编译安装 VPU/NPU 驱动
bash cix_vpu_npu_deploy.sh

# 4. 加载驱动
sudo modprobe amvx   # VPU
sudo modprobe aipu   # NPU
```

或预设 sudo 密码:

```bash
SUDO_PASS=your_password bash cix_deploy.sh
SUDO_PASS=your_password bash cix_vpu_npu_deploy.sh
```

### 脚本说明

#### cix_deploy.sh

部署 Linux 内核 7.0 及 CIX P1 SOC 补丁。

**流程:**
1. 安装编译依赖
2. 克隆 Linux 内核 7.0-rc4 源码
3. 克隆 CIX 补丁仓库 (cixtech/cix-linux-main)
4. 应用 29 个 CIX P1 SOC 支持补丁
5. 配置内核 (CIX defconfig)
6. 编译 deb 包
7. 安装内核
8. 配置 GRUB (添加 `clk_ignore_unused` 参数)
9. 提示重启

#### cix_vpu_npu_deploy.sh

构建并安装 VPU/NPU DKMS 驱动。

**前置条件:** 内核必须已部署 (cix_deploy.sh)

**流程:**
1. 安装 DKMS 编译依赖
2. 克隆 VPU 驱动仓库
3. 克隆 NPU 驱动仓库
4. 构建 VPU DKMS 包
5. 构建 NPU DKMS 包
6. 安装所有 DKMS 包

### 安装后验证

```bash
# 内核
uname -r              # 应显示: 7.0.0-rc4+
ls /dev/dri/          # 应显示: card0 card1 card2 card3 renderD128

# 驱动
ls /lib/modules/$(uname -r)/updates/dkms/
dkms status

# 加载 VPU/NPU (需要更新固件才能完整工作)
sudo modprobe amvx   # VPU
sudo modprobe aipu   # NPU
lsmod | grep -E "amvx|aipu"
```

### 回退方法

如果新内核启动失败，在 GRUB 选单选择 `Advanced options for Ubuntu → 7.0.0-XX-generic` 启动旧内核。

卸载:

```bash
# 内核
sudo dpkg -r linux-image-7.0.0-rc4+ linux-headers-7.0.0-rc4+

# VPU/NPU 驱动
sudo dpkg -r cix-vpu-driver-dkms cix-vpu-firmware cix-npu-driver-dkms
sudo rm -rf /var/lib/dkms/aipu /var/lib/dkms/cix-vpu-driver
```

### 已知问题

**VPU/NPU deferred probe**: `platform CIXH5041:00: deferred probe pending: platform: supplier CIXH2011:00 not ready`

这是固件问题。更新到 edk2 1.2.1+ 并确保 UEFI 中已开启 ACPI SCMI。DKMS 驱动已正确安装，但硬件需要固件支持才能真正探测到。

---

## References / 参考

- Kernel source / 内核源码: https://github.com/torvalds/linux
- CIX patches / CIX 补丁: https://github.com/cixtech/cix-linux-main
- VPU driver / VPU 驱动: https://github.com/cixtech/cix_opensource__vpu_driver
- NPU driver / NPU 驱动: https://github.com/cixtech/cix_opensource__npu_driver