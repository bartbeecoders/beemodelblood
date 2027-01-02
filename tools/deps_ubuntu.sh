#!/usr/bin/env bash
# What the build needs on Ubuntu 24.04, and with "test" also what tools/test_window.sh and test_screens.sh need. Run it as root.
set -euo pipefail
apt-get update -qq
apt-get install -y clang-19 lld-19 glslc libwayland-dev libxkbcommon-dev libfontconfig-dev libvulkan-dev
[[ "${1:-}" != test ]] || apt-get install -y sway wtype grim imagemagick mesa-vulkan-drivers
