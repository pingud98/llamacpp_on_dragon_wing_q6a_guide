#!/usr/bin/env bash
set -euo pipefail

HEXAGON_SDK_ROOT=/local/mnt/workspace/Qualcomm/Hexagon_SDK/5.5.6.0
HEXAGON_TOOLS_ROOT=${HEXAGON_SDK_ROOT}/tools/HEXAGON_Tools/8.7.06
LLAMA_SRC="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="${LLAMA_SRC}/build-hexagon"

cmake -B "${BUILD_DIR}" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_SYSTEM_NAME=Linux \
  -DBUILD_SHARED_LIBS=ON \
  -DCMAKE_INSTALL_RPATH='$ORIGIN' \
  -DCMAKE_BUILD_RPATH='$ORIGIN' \
  -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
  -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc \
  -DCMAKE_CXX_COMPILER=aarch64-linux-gnu-g++ \
  -DLLAMA_BUILD_TESTS=OFF \
  -DLLAMA_BUILD_SERVER=OFF \
  -DGGML_HEXAGON=ON \
  -DHEXAGON_SDK_ROOT="${HEXAGON_SDK_ROOT}" \
  -DHEXAGON_TOOLS_ROOT="${HEXAGON_TOOLS_ROOT}" \
  "-DCMAKE_C_FLAGS=-DMAX_DOMAIN_NAMELEN=64" \
  "-DCMAKE_CXX_FLAGS=-DMAX_DOMAIN_NAMELEN=64" \
  "${LLAMA_SRC}"

cmake --build "${BUILD_DIR}" -- -j$(nproc)
