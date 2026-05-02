#!/usr/bin/env bash
# deploy-to-q6a.sh — Deploy llama.cpp ARM binaries + DSP .so to Q6A
set -euo pipefail

Q6A="${Q6A:-radxa@192.168.1.11}"
BUILD_DIR="${BUILD_DIR:-$HOME/llama.cpp/build-hexagon}"
DEPLOY_DIR="${DEPLOY_DIR:-llama/bin}"

echo "=== Deploying to ${Q6A}:${DEPLOY_DIR} ==="

# Check build artifacts exist
for f in llama-cli libggml-hexagon.so libggml-hexagon.so.0 libggml-hexagon.so.0.9.11 \
         libggml-base.so libggml-base.so.0 libggml-base.so.0.9.11 \
         libggml-cpu.so libggml-cpu.so.0 libggml-cpu.so.0.9.11 \
         libggml.so libggml.so.0 libggml.so.0.9.11 \
         libllama.so libllama.so.0; do
    if [ ! -f "${BUILD_DIR}/bin/${f}" ]; then
        echo "WARNING: ${f} not found — build may be incomplete"
    fi
done

# Create deploy dir
ssh "${Q6A}" "mkdir -p ~/${DEPLOY_DIR}"

# Deploy ARM binaries
scp "${BUILD_DIR}/bin/llama-cli" "${Q6A}:~/${DEPLOY_DIR}/"
scp "${BUILD_DIR}/bin/libggml-hexagon.so" "${BUILD_DIR}/bin/libggml-hexagon.so".* "${Q6A}:~/${DEPLOY_DIR}/" 2>/dev/null || true
scp "${BUILD_DIR}/bin/libggml-base.so" "${BUILD_DIR}/bin/libggml-base.so".* "${Q6A}:~/${DEPLOY_DIR}/" 2>/dev/null || true
scp "${BUILD_DIR}/bin/libggml-cpu.so" "${BUILD_DIR}/bin/libggml-cpu.so".* "${Q6A}:~/${DEPLOY_DIR}/" 2>/dev/null || true
scp "${BUILD_DIR}/bin/libggml.so" "${BUILD_DIR}/bin/libggml.so".* "${Q6A}:~/${DEPLOY_DIR}/" 2>/dev/null || true
scp "${BUILD_DIR}/bin/libllama.so" "${BUILD_DIR}/bin/libllama.so".* "${Q6A}:~/${DEPLOY_DIR}/" 2>/dev/null || true

# Deploy DSP skel
DSP_SO="${BUILD_DIR}/ggml/src/ggml-hexagonal/libggml-htp-v68.so"
if [ -f "$DSP_SO" ]; then
    scp "$DSP_SO" "${Q6A}:/tmp/"
    ssh "${Q6A}" "echo radxa | sudo -S cp /tmp/libggml-htp-v68.so /usr/lib/dsp/cdsp/libggml-htp-v68.so"
    echo "DSP .so deployed"
else
    echo "WARNING: DSP .so not found at $DSP_SO"
fi

echo "=== Deploy complete ==="
ssh "${Q6A}" "ls -la ~/${DEPLOY_DIR}/"
