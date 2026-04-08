#!/bin/bash
#
# CIX P1 (Orion O6) Linux Kernel 7.0 Auto-Deploy Script
# CIX P1 (Orion O6) Linux 内核 7.0 自动部署脚本
#
# Usage / 用法:
#   bash cix_deploy.sh
#   SUDO_PASS=xxxx bash cix_deploy.sh
#
# Supports idempotent execution - skips already completed steps
# 支持幂等执行 - 已完成的步骤会自动跳过
#

set -e

KERNEL_VERSION="7.0-rc4"
KERNEL_BRANCH="v7.0-rc4"
PATCHES_DIR="patches-7.0"
CONFIG_FILE="config-7.0.defconfig"
WORKSPACE="$HOME"
LINUX_SRC="$WORKSPACE/linux"
PATCHES_SRC="$WORKSPACE/cix-linux-main"

# Colors / 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Logging functions / 日志函数
info()    { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# Get sudo password / 获取 sudo 密码
get_sudo() {
    if [ -n "$SUDO_PASS" ]; then return; fi
    echo -n "Enter sudo password / 输入 sudo 密码: "
    read -s SUDO_PASS
    echo
}

# Run sudo command / 执行 sudo 命令
run_sudo() {
    if [ -n "$SUDO_PASS" ]; then
        echo "$SUDO_PASS" | sudo -S "$@"
    else
        sudo "$@"
    fi
}

# Check architecture / 检查架构
check_arch() {
    if [ "$(uname -m)" != "aarch64" ]; then
        error "This script must run on aarch64 architecture / 此脚本只能在 aarch64 架构上运行"
    fi
    info "Architecture check passed / 架构检查通过: $(uname -m)"
}

# Install build dependencies / 安装编译依赖
install_deps() {
    info "Installing build dependencies / 安装编译依赖..."
    get_sudo
    run_sudo apt-get update -qq
    run_sudo apt-get install -y -qq bison flex libelf-dev libssl-dev binutils-dev dwarves kmod cpio debhelper-compat libdw-dev git
    info "Dependencies installed / 依赖安装完成"
}

# Clone kernel source / 克隆内核源码
clone_kernel() {
    if [ -d "$LINUX_SRC" ]; then
        warn "Kernel source already exists / 内核源码已存在: $LINUX_SRC, skipping"
        return
    fi
    info "Cloning kernel source / 克隆内核源码..."
    git clone --depth 1 https://github.com/torvalds/linux.git -b "$KERNEL_BRANCH" "$LINUX_SRC"
    cd "$LINUX_SRC"
    git branch dev-7.0 && git checkout dev-7.0
    info "Kernel source cloned / 内核源码克隆完成"
}

# Clone patches repo / 克隆补丁仓库
clone_patches() {
    if [ -d "$PATCHES_SRC" ]; then
        warn "Patches repo already exists / 补丁仓库已存在: $PATCHES_SRC, skipping"
        return
    fi
    info "Cloning CIX patches repo / 克隆 CIX 补丁仓库..."
    git clone https://github.com/cixtech/cix-linux-main "$PATCHES_SRC"
    info "Patches repo cloned / 补丁仓库克隆完成"
}

# Apply patches / 应用补丁
apply_patches() {
    info "Applying kernel patches / 应用内核补丁..."
    cd "$LINUX_SRC"
    if [ -d "$PATCHES_SRC/$PATCHES_DIR" ]; then
        git am "$PATCHES_SRC/$PATCHES_DIR"/*.patch
    else
        error "Patches dir not found / 补丁目录不存在: $PATCHES_SRC/$PATCHES_DIR"
    fi
    info "Patches applied / 补丁应用完成"
}

# Configure kernel / 配置内核
configure_kernel() {
    info "Configuring kernel / 配置内核..."
    cd "$LINUX_SRC"
    if [ ! -f "$PATCHES_SRC/config/$CONFIG_FILE" ]; then
        error "Config not found / 配置文件不存在: $PATCHES_SRC/config/$CONFIG_FILE"
    fi
    cp "$PATCHES_SRC/config/$CONFIG_FILE" .config
    make olddefconfig
    info "Kernel configured / 内核配置完成"
}

# Build kernel / 编译内核
build_kernel() {
    info "Building kernel (using $(nproc) cores) / 编译内核 (使用 $(nproc) 核心)..."
    cd "$LINUX_SRC"
    make -j$(nproc) bindeb-pkg
    info "Kernel built / 内核编译完成"
}

# Install kernel / 安装内核
install_kernel() {
    info "Installing kernel / 安装内核..."
    get_sudo
    cd "$WORKSPACE"
    KERNEL_DEB=$(ls linux-image-*${KERNEL_VERSION}*_*.deb 2>/dev/null | grep -v dbg | head -1)
    HEADERS_DEB=$(ls linux-headers-*${KERNEL_VERSION}*_*.deb 2>/dev/null | head -1)
    LIBC_DEB=$(ls linux-libc-dev_*${KERNEL_VERSION}*_*.deb 2>/dev/null | head -1)

    if [ -z "$KERNEL_DEB" ]; then
        error "Kernel deb not found / 未找到内核镜像 deb 包"
    fi

    PKGS="$KERNEL_DEB"
    [ -n "$HEADERS_DEB" ] && PKGS="$PKGS $HEADERS_DEB"
    [ -n "$LIBC_DEB" ] && PKGS="$PKGS $LIBC_DEB"

    run_sudo dpkg -i $PKGS
    info "Kernel installed / 内核安装完成"
}

# Configure GRUB / 配置 GRUB
configure_grub() {
    info "Configuring GRUB (adding clk_ignore_unused) / 配置 GRUB (添加 clk_ignore_unused)..."
    get_sudo
    if grep -q 'GRUB_CMDLINE_LINUX="clk_ignore_unused"' /etc/default/grub; then
        warn "clk_ignore_unused already configured / clk_ignore_unused 已配置"
        return
    fi
    run_sudo sed -i 's/GRUB_CMDLINE_LINUX=""/GRUB_CMDLINE_LINUX="clk_ignore_unused"/' /etc/default/grub
    run_sudo update-grub
    info "GRUB configured / GRUB 配置完成"
}

# Verify installation / 验证安装
verify() {
    info "Verifying installation / 验证安装..."
    info "Current kernel / 当前内核: $(uname -r)"
    info "Installed kernel images / 已安装内核镜像:"
    run_sudo dpkg -l 'linux-image-*' 2>/dev/null | grep -E "^ii" | awk '{print $2, $3}'
    info "GRUB params / GRUB 启动参数:"
    grep GRUB_CMDLINE_LINUX /etc/default/grub
}

# Main / 主流程
main() {
    echo "========================================"
    echo " CIX P1 Linux Kernel 7.0 Deploy Script"
    echo " CIX P1 Linux 内核 7.0 部署脚本"
    echo "========================================"
    echo

    check_arch
    install_deps
    clone_kernel
    clone_patches
    apply_patches
    configure_kernel
    build_kernel
    install_kernel
    configure_grub
    verify

    echo
    echo "========================================"
    info "Deployment complete! / 部署完成！"
    echo "========================================"
    echo
    echo "Next steps / 下一步:"
    echo "  1. Enable 'ACPI SCMI' in UEFI settings / 在 UEFI 设置中开启 'ACPI SCMI'"
    echo "  2. Reboot / 重启: sudo reboot"
    echo "  3. Verify / 验证: uname -r && ls /dev/dri/"
    echo
}

main "$@"