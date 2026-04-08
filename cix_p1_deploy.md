# CIX P1 (Orion O6) Linux Kernel 7.0 部署指南

## 环境

- **SOC**: Cix P1 (Radxa Orion O6N)
- **当前 OS**: Ubuntu Resolute Raccoon (26.04) aarch64
- **内核**: Linux 7.0.0-rc4+ (自行编译)
- **源码**: https://github.com/cixtech/cix-linux-main

## 部署步骤

### 1. 安装编译依赖

```bash
sudo apt update
sudo apt install -y bison flex libelf-dev libssl-dev binutils-dev dwarves kmod cpio debhelper-compat libdw-dev
```

### 2. 克隆内核源码

```bash
git clone --depth 1 https://github.com/torvalds/linux.git -b v7.0-rc4 ~/linux
cd ~/linux
git branch dev-7.0 && git checkout dev-7.0
```

### 3. 克隆补丁仓库

```bash
git clone https://github.com/cixtech/cix-linux-main ~/cix-linux-main
```

### 4. 应用补丁

```bash
cd ~/linux
git am ~/cix-linux-main/patches-7.0/*.patch
```

### 5. 配置并编译内核

```bash
cp ~/cix-linux-main/config/config-7.0.defconfig .config
make olddefconfig
make -j$(nproc) bindeb-pkg
```

编译产物在 `~/linux-image-*.deb`、`linux-headers-*.deb`、`linux-libc-dev-*.deb`

### 6. 安装内核

```bash
sudo dpkg -i ~/linux-image-7.0.0-rc4+_*.deb ~/linux-headers-7.0.0-rc4+_*.deb ~/linux-libc-dev_*.deb
```

### 7. 配置 GRUB 启动参数

必须添加 `clk_ignore_unused`，否则 GPU 驱动 deferred probe：

```bash
sudo sed -i 's/GRUB_CMDLINE_LINUX=""/GRUB_CMDLINE_LINUX="clk_ignore_unused"/' /etc/default/grub
sudo update-grub
```

### 8. 重启

```bash
sudo reboot
```

### 9. 验证

```bash
uname -r                          # 应显示 7.0.0-rc4+
ls /dev/dri/                      # 应有 card0/card1/card2/card3
sudo dmesg | grep -i panthor      # GPU 驱动加载
sudo dmesg | grep -i linlondp     # DP 驱动加载
```

## UEFI 固件要求

### 必须开启的选项

1. `Device Manager → O/S Hardware Description Selection` → **ACPI**
2. `Device Manager → Platform Configuration → Compliance Configuration → Enable ACPI SCMI` → **Enabled**

### 推荐固件版本

- **edk2 firmware 1.2.1** 及以上
- 固件需包含两个必要 commit：
  - `Add reg-io-width property for SCMI shmem`
  - `Platform/Radxa: add SCMI toggle`

### 检查固件版本

```bash
sudo dmidecode -s bios-version
```

## 已知问题

### VPU/NPU deferred probe

**现象**: `platform CIXH5041:00: deferred probe pending: platform: supplier CIXH2011:00 not ready`

**原因**: 固件中 VPU/NPU 的 supplier 设备未正确就绪，通常是固件版本过旧或 SCMI 未启用。

**解决**: 更新固件至 1.2.1+，确保 UEFI 中 `Enable ACPI SCMI` 已开启。

### CIXH2020 设备创建失败

**现象**: `platform CIXH2020:0x: failed to claim resource ... platform device creation failed: -16`

**说明**: 这是已知问题，不影响主要功能（GPU/DP/USB）。

## 驱动状态

| 组件 | 状态 | 备注 |
|------|------|------|
| GPU (Panther) | ✅ | `/dev/dri/card0` |
| DP Display | ✅ | `/dev/dri/card2` |
| HDMI Display | ✅ | 需连接显示器测试 |
| DP Sound | ✅ | ALSA 设备已注册 |
| USB | ✅ | 键盘等外设正常 |
| PCIe | ✅ | RTL8125 网卡正常 |
| VPU | ⚠️ | 需固件支持 |
| NPU | ⚠️ | 需固件支持 |
| DSP Remoteproc | ✅ | `remoteproc0` 可用 |

## 内核参数

必需参数 (`/etc/default/grub` 的 `GRUB_CMDLINE_LINUX`)：

```
clk_ignore_unused
```

## VPU/NPU DKMS 驱动 (可选)

VPU 和 NPU 需要独立 DKMS 驱动（需固件支持后安装）：

- VPU: https://github.com/cixtech/cix_opensource__vpu_driver (branch: cix_mainline_dev)
- NPU: https://github.com/cixtech/cix_opensource__npu_driver (branch: cix_mainline_dev)

## 回退

如果新内核启动失败，在 GRUB 选单选择 `Advanced options for Ubuntu` → `7.0.0-12-generic` 回退。

卸载新内核：

```bash
sudo dpkg -r linux-image-7.0.0-rc4+ linux-headers-7.0.0-rc4+
```