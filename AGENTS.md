# Q6A Hexagon Guide — AGENTS.md

This repo documents how to get llama.cpp running with the Qualcomm Hexagon CDSP v68 backend on a Radxa Dragon Q6A board (SA8775P), including the patches required for real NPU acceleration.

## Key Rules

1. **Do NOT call FASTRPC_IOCTL_INIT_CREATE manually.** Let libcdsprpc handle it.
2. **Always link against Q6A system libcdsprpc** (`/usr/lib/libcdsprpc.so.1`), not the SDK's cross-compiled version.
3. **Do NOT set CMAKE_SYSROOT** in the cross-compile — it conflicts with Ubuntu's cross-compiler linker scripts.
4. **Use rpcmem_alloc for DSP compute buffers** — stack arrays only work for tiny buffers (~4KB fragile slow path).
5. **The old `llama-cli` binary has hexagon init code baked in.** Deploy `llama-simple` as `llama-cli` on Q6A.

## Current NPU Status (May 2026)

The Hexagon backend NOW offloads MUL_MAT ops to the NPU after implementing `offload_op`. Key changes:

- Added `offload_op` callback returning true for MUL_MAT/MUL_MAT_ID
- Memory raised from 2 GiB hardcoded to 10 GiB
- Direct compute mode bypasses broken dspqueue on this board
- Q8_0 models show **4.3x faster prompt eval** vs CPU (115 vs 27 t/s)
- Generation is 27% slower on NPU (expected for batch-1 on small models)

## Required Env Vars

- `GGML_HEXAGON_DIRECT_COMPUTE=1` — required to bypass broken dspqueue (error 0x0000002e)

## Build Command

```bash
cd ~/llama.cpp
bash scripts/build-hexagon.sh
```

IMPORTANT: Need to apply patches to ggml-hexagon.cpp (offload_op, memory, direct compute).
The patches are maintained in the uncommitted diff of the local git branch.

## Deploy Command

```bash
Q6A=radxa@192.168.1.11 bash scripts/deploy-to-q6a.sh
```

IMPORTANT: Copy `build-hexagon/bin/llama-simple` as `llama-cli` on Q6A (not the old `llama-cli`).

## Test Commands

```bash
# Quick 1B Q8_0 test with NPU
GGML_HEXAGON_DIRECT_COMPUTE=1 timeout 30 ./llama-cli \
    -m ~/models/llama-1b-q8_0.gguf -n 16 -p 'Hello' --no-display-prompt -c 2048

# Q8_0 CPU-only baseline
GGML_HEXAGON_NDEV=0 timeout 30 ./llama-cli \
    -m ~/models/llama-1b-q8_0.gguf -n 16 -p 'Hello' --no-display-prompt -c 2048
```

## File Reference

- `src/test_fastrpc_fixed.c` — Correct init sequence (reference for how to open HTP handles)
- `src/htp_minimal_impl.c` — Minimal DSP stub (for testing, full library works instead)
- `scripts/build-hexagon.sh` — llama.cpp cmake build for aarch64 + Hexagon
- `scripts/deploy-to-q6a.sh` — Deploy to Q6A
- `scripts/test-on-q6a.sh` — Quick 1B inference test
- `scripts/test-7b.sh` — 7B model benchmarks
- `references/fastrpc.h` — FastRPC ioctl definitions from Q6A kernel
- `README.md` — Full guide with all findings

## Performance Summary

| Model | Mode | Prompt t/s | Gen t/s | Notes |
|-------|------|-----------|---------|-------|
| 1B Q8_0 | CPU | 26.8 | 13.1 | Baseline |
| 1B Q8_0 | NPU (direct) | **114.9** | 9.6 | **4.3x prompt speedup** |
| 1B Q4_K_M | Any | 32 | 4.5 | No offload (unsupported quantization) |
| 7B Q4_K_M | Any | ~2.7 | ~1.9 | No offload (unsupported quantization) |

## dspqueue Issue

The default dspqueue path fails with error `0x0000002e` (not a standard AEE error). The direct compute path bypasses this. A CDSP daemon restart (`sudo systemctl restart cdsprpcd`) may fix the dspqueue, but hasn't been tested.

## Supported Quantizations for NPU Offload

Only these types are supported by HTP kernels: Q4_0, Q8_0, IQ4_NL, MXFP4.
Q4_K_M, Q5_K_M, Q6_K, etc. are NOT supported and will fall back to CPU.
