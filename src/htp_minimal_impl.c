// Minimal DSP test library - no dspqueue dependencies
// Tests whether basic FastRPC skeleton loading works
// Implements the htp_iface interface with correct signatures

#include "htp_iface.h"
#include <string.h>

// Static sentinel for handle — gives a valid pointer address
// without malloc. The QAIC-generated skel dispatcher uses the
// handle value as an opaque pointer; a static variable ensures
// the address is always valid.
static int _htp_ctx_sentinel = 0;

// Stub implementations - just return success

AEEResult htp_iface_open(const char *uri, remote_handle64 *handle) {
    (void)uri;
    *handle = (remote_handle64)(uintptr_t)&_htp_ctx_sentinel;
    return AEE_SUCCESS;
}

AEEResult htp_iface_close(remote_handle64 handle) {
    (void)handle;
    return AEE_SUCCESS;
}

AEEResult htp_iface_start(remote_handle64 _h, uint32 sess_id,
    uint64 dsp_queue_id, uint32 n_hvx, uint32 use_hmx) {
    (void)_h; (void)sess_id; (void)dsp_queue_id;
    (void)n_hvx; (void)use_hmx;
    return AEE_SUCCESS;
}

AEEResult htp_iface_stop(remote_handle64 _h) {
    (void)_h;
    return AEE_SUCCESS;
}

AEEResult htp_iface_enable_etm(remote_handle64 _h) {
    (void)_h;
    return AEE_SUCCESS;
}

AEEResult htp_iface_disable_etm(remote_handle64 _h) {
    (void)_h;
    return AEE_SUCCESS;
}

AEEResult htp_iface_compute(remote_handle64 _h,
    const uint8 *op_data, int op_dataLen,
    const uint8 *src0, int src0Len,
    const uint8 *src1, int src1Len,
    const uint8 *dst, int dstLen) {
    // dst is declared 'const' in IDL (should be 'rout', not 'in'),
    // but on Hexagon DSP there's no MMU write protection.
    // This works in practice; fix the IDL upstream if submitting.
    (void)_h; (void)op_data; (void)op_dataLen;
    (void)src1; (void)src1Len;
    if (dstLen >= src0Len && src0Len > 0) {
        memcpy((void*)dst, src0, src0Len);
    }
    return AEE_SUCCESS;
}
