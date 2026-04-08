#!/bin/bash
#
# CIX P1 VPU/NPU DKMS Driver Deploy Script
# CIX P1 VPU/NPU DKMS 驱动部署脚本
#
# Must run AFTER cix_deploy.sh (kernel must be deployed first)
# 必须在 cix_deploy.sh 之后运行（需先部署内核）
#
# Usage / 用法:
#   bash cix_vpu_npu_deploy.sh
#   SUDO_PASS=xxxx bash cix_vpu_npu_deploy.sh
#

set -e

WORKSPACE="$HOME"
VPU_REPO="https://github.com/cixtech/cix_opensource__vpu_driver.git"
NPU_REPO="https://github.com/cixtech/cix_opensource__npu_driver.git"
VPU_DIR="$WORKSPACE/cix_vpu_driver"
NPU_DIR="$WORKSPACE/cix_npu_driver"
VPU_BRANCH="cix_mainline_dev"
NPU_BRANCH="cix_mainline_dev"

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

# Check prerequisites / 检查前置条件
check_prereq() {
    info "Checking prerequisites / 检查前置条件..."
    if [ ! -d "/lib/modules/$(uname -r)/build" ]; then
        error "Kernel headers not found. Run cix_deploy.sh first / 未找到内核头文件，请先运行 cix_deploy.sh"
    fi
    info "Prerequisites OK / 前置条件满足"
}

# Install build dependencies / 安装编译依赖
install_deps() {
    info "Installing build dependencies / 安装编译依赖..."
    get_sudo
    run_sudo apt-get update -qq
    run_sudo apt-get install -y -qq git-buildpackage devscripts dh-exec dh-dkms
    info "Dependencies installed / 依赖安装完成"
}

# Clone VPU driver / 克隆 VPU 驱动
clone_vpu() {
    if [ -d "$VPU_DIR" ]; then
        warn "VPU repo already exists / VPU 仓库已存在: $VPU_DIR, skipping"
        return
    fi
    info "Cloning VPU driver / 克隆 VPU 驱动..."
    git clone --depth 1 "$VPU_REPO" -b "$VPU_BRANCH" "$VPU_DIR"
    info "VPU repo cloned / VPU 仓库克隆完成"
}

# Clone NPU driver / 克隆 NPU 驱动
clone_npu() {
    if [ -d "$NPU_DIR" ]; then
        warn "NPU repo already exists / NPU 仓库已存在: $NPU_DIR, skipping"
        return
    fi
    info "Cloning NPU driver / 克隆 NPU 驱动..."
    git clone --depth 1 "$NPU_REPO" -b "$NPU_BRANCH" "$NPU_DIR"
    info "NPU repo cloned / NPU 仓库克隆完成"
}

# Build VPU DKMS packages / 构建 VPU DKMS 包
build_vpu() {
    if ls /tmp/cix-vpu-*.deb 2>/dev/null | grep -q .; then
        warn "VPU packages already exist / VPU 包已存在，跳过构建"
        return
    fi
    info "Building VPU DKMS packages / 构建 VPU DKMS 包..."

    # Create orig tarball
    cd "$WORKSPACE"
    VPU_VERSION=$(grep "^cix-vpu-driver" "$VPU_DIR/debian/changelog" | head -1 | sed 's/.*(\([^)]*\)).*/\1/' | cut -d'-' -f1)
    tar -czf "cix-vpu-driver_${VPU_VERSION}.orig.tar.gz" -C "$WORKSPACE" "cix_vpu_driver"

    # Build
    cd "$VPU_DIR"
    debuild --no-lintian -uc -us

    info "VPU packages built / VPU 包构建完成"
}

# Build NPU DKMS packages / 构建 NPU DKMS 包
build_npu() {
    if ls /tmp/cix-npu-*.deb 2>/dev/null | grep -q .; then
        warn "NPU packages already exist / NPU 包已存在，跳过构建"
        return
    fi
    info "Building NPU DKMS packages / 构建 NPU DKMS 包..."

    # Create orig tarball
    cd "$WORKSPACE"
    NPU_VERSION=$(grep "^cix-npu-driver" "$NPU_DIR/debian/changelog" | head -1 | sed 's/.*(\([^)]*\)).*/\1/' | cut -d'-' -f1)
    tar -czf "cix-npu-driver_${NPU_VERSION}.orig.tar.gz" -C "$WORKSPACE" "cix_npu_driver"

    # Build
    cd "$NPU_DIR"
    debuild --no-lintian -uc -us

    info "NPU packages built / NPU 包构建完成"
}

# Install VPU/NPU packages / 安装 VPU/NPU 包
install_drivers() {
    info "Installing drivers / 安装驱动..."
    get_sudo

    # Install DKMS first
    run_sudo apt-get install -y -qq dkms

    # Find and install packages
    cd "$WORKSPACE"
    VPU_FW=$(ls /tmp/cix-vpu-firmware_*.deb 2>/dev/null | head -1)
    VPU_DRV=$(ls /tmp/cix-vpu-driver-dkms_*.deb 2>/dev/null | head -1)
    NPU_DRV=$(ls /tmp/cix-npu-driver-dkms_*.deb 2>/dev/null | head -1)

    if [ -z "$VPU_FW" ] || [ -z "$VPU_DRV" ] || [ -z "$NPU_DRV" ]; then
        error "Driver packages not found / 未找到驱动包: VPU_FW=$VPU_FW, VPU_DRV=$VPU_DRV, NPU_DRV=$NPU_DRV"
    fi

    run_sudo dpkg -i "$VPU_FW" "$VPU_DRV" "$NPU_DRV"
    info "Drivers installed / 驱动安装完成"
}

# Verify installation / 验证安装
verify() {
    info "Verifying installation / 验证安装..."
    info "DKMS status / DKMS 状态:"
    dkms status 2>/dev/null
    info "Installed modules / 已安装模块:"
    ls /lib/modules/$(uname -r)/updates/dkms/ 2>/dev/null
}

# Main / 主流程
main() {
    echo "========================================"
    echo " CIX P1 VPU/NPU Driver Deploy Script"
    echo " CIX P1 VPU/NPU 驱动部署脚本"
    echo "========================================"
    echo

    check_prereq
    install_deps
    clone_vpu
    clone_npu
    build_vpu
    build_npu
    install_drivers
    verify

    echo
    echo "========================================"
    info "VPU/NPU drivers installed! / VPU/NPU 驱动安装完成！"
    echo "========================================"
    echo
    echo "Next steps / 下一步:"
    echo "  1. Reboot to ensure kernel modules are loaded / 重启确保内核模块加载"
    echo "  2. Load drivers / 加载驱动: sudo modprobe amvx && sudo modprobe aipu"
    echo "  3. Note: Full VPU/NPU functionality requires edk2 1.2.1+ firmware"
    echo "     注意: 完整的 VPU/NPU 功能需要 edk2 1.2.1+ 固件"
    echo
}

main "$@"