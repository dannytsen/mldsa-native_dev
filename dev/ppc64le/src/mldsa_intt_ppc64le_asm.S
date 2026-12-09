/*
 * Copyright (c) The mlkem-native project authors
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */

/*
 * ML-DSA Inverse NTT Implementation for PowerPC64LE
 *
 * Copyright IBM Corp. 2025, 2026
 *
 * ===================================================================================
 * Written by Danny Tsen <dtsen@us.ibm.com>
 *
 * This file implements the inverse Number Theoretic Transform (INTT) for ML-DSA
 * (Module-Lattice-Based Digital Signature Algorithm) using PowerPC64LE SIMD
 * instructions (AltiVec/VSX). Unrolling each layer using 16 vectors to process
 * 64 coefficients on each butterfly operation.
 */

/*yaml
  Name: invntt_ppc64le_asm
  Description: ppc64le inverse NTT
  Signature: void mld_invntt_ppc64le_asm(int32_t *r, const int32_t *qdata)
  ABI:
    Architecture: powerpc64le
    CallingConvention: ELFv2
    Features: [POWER8_VECTOR]
    r3:
      type: buffer
      size_bytes: 1024
      permissions: read/write
      c_parameter: int32_t *r
      description: Input/output polynomial (256 x int32_t)
    r4:
      type: buffer
      size_bytes: 2080
      permissions: read-only
      c_parameter: const int32_t *qdata
      description: Precomputed constants (520 x int32_t)
*/

#include "../../../common.h"
#if defined(MLD_SYS_PPC64LE_POWER8_VECTOR) && \
    defined(MLD_ARITH_BACKEND_PPC64LE_DEFAULT) && \
    !defined(MLD_CONFIG_MULTILEVEL_NO_SHARED)
/* simpasm: header-end */

#include "consts.h"

/*
 * Define 16 vectors for NTT butterfly operation.
 * v0..v15
 */
#define vac0  0
#define vac1  1
#define vac2  2
#define vac3  3
#define vap0  4
#define vap1  5
#define vap2  6
#define vap3  7

#define vbc0  8
#define vbc1  9
#define vbc2  10
#define vbc3  11
#define vbp0  12
#define vbp1  13
#define vbp2  14
#define vbp3  15

/*
 * Constants for INTT.
 */
#define QINV    16
#define V_Q     17
#define V_F     18
#define V_ZETA  18
#define V_Z0    18
#define V_Z1    19
#define V_Z2    20
#define V_Z3    21

.machine "any"
.text

.macro SAVE_REGS
        stdu    1, -352(1)
        mflr    0
        std     14, 56(1)
        std     15, 64(1)
        std     16, 72(1)
        std     17, 80(1)
        std     18, 88(1)
        li      10, 128
        li      11, 144
        li      12, 160
        li      14, 176
        li      15, 192
        li      16, 208
        stxvd2x 32+20, 10, 1
        stxvd2x 32+21, 11, 1
        stxvd2x 32+22, 12, 1
        stxvd2x 32+23, 14, 1
        stxvd2x 32+24, 15, 1
        stxvd2x 32+25, 16, 1
        li      10, 224
        li      11, 240
        li      12, 256
        li      14, 272
        stxvd2x 32+26, 10, 1
        stxvd2x 32+27, 11, 1
        stxvd2x 32+28, 12, 1
        stxvd2x 32+29, 14, 1
.endm

.macro RESTORE_REGS
        li      10, 128
        li      11, 144
        li      12, 160
        li      14, 176
        li      15, 192
        li      16, 208
        lxvd2x  32+20, 10, 1
        lxvd2x  32+21, 11, 1
        lxvd2x  32+22, 12, 1
        lxvd2x  32+23, 14, 1
        lxvd2x  32+24, 15, 1
        lxvd2x  32+25, 16, 1
        li      10, 224
        li      11, 240
        li      12, 256
        li      14, 272
        lxvd2x  32+26, 10, 1
        lxvd2x  32+27, 11, 1
        lxvd2x  32+28, 12, 1
        lxvd2x  32+29, 14, 1
        ld      14, 56(1)
        ld      15, 64(1)
        ld      16, 72(1)
        ld      17, 80(1)
        ld      18, 88(1)

        mtlr    0
        addi    1, 1, 352
.endm

/*
 * set_coeff_base_offset - Set coefficient array base pointer
 *
 * Parameters: _index_offset - Byte offset from array base
 * Output: r5 = r3 + _index_offset
 */
.macro set_coeff_base_offset _index_offset
        addi  5, 3, \_index_offset
.endm

/*
 * set_current_offsets_4x - Set current coefficient offsets
 *
 * Parameters: _c1, _c2, _c3, _c4 - Byte offsets for 4 coefficient positions
 * Output: r9, r11, r15, r17 loaded with offsets
 */
.macro set_current_offsets_4x _c1, _c2, _c3, _c4
        li  9, \_c1
        li  11, \_c2
        li  15, \_c3
        li  17, \_c4
.endm

/*
 * set_peer_offsets_4x - Set peer coefficient offsets
 *
 * Parameters: _p1, _p2, _p3, _p0 - Byte offsets for 4 peer positions
 * Output: r10, r12, r16, r18 loaded with offsets
 */
.macro set_peer_offsets_4x _p1, _p2, _p3, _p0
        li  10, \_p1
        li  12, \_p2
        li  16, \_p3
        li  18, \_p0
.endm

/*
 * load_coeffs_layout_1111 - Load coefficients for len=1 with 1-1-1-1 layout
 *
 * Loads 8 consecutive coefficient pairs from memory and transposes them into
 * a layout suitable for SIMD butterfly operations.
 *
 * Memory layout (8 pairs, 16 coefficients):
 *   [r[j+0], r[j+1], r[j+2], r[j+3], r[j+4], r[j+5], r[j+6], r[j+7],
 *    r[j+8], r[j+9], r[j+10], r[j+11], r[j+12], r[j+13], r[j+14], r[j+15]]
 *
 * After transpose, creates alternating pattern:
 *   r[j] vectors     (_c0, _c1, _c2, _c3):   [r[j+0], r[j+4], r[j+2], r[j+6]], ...
 *   r[j+len] vectors (_p0, _p1, _p2, _p3):   [r[j+1], r[j+5], r[j+3], r[j+7]], ...
 */
.macro load_coeffs_layout_1111 _c0, _c1, _c2, _c3, _p0, _p1, _p2, _p3
        lxvd2x     32+22, 0, 5
        lxvd2x     32+23, 10, 5
        vmrgew \_p0, 22, 23
        vmrgow \_c0, 22, 23
        lxvd2x     32+24, 11, 5
        lxvd2x     32+25, 12, 5
        vmrgew \_p1, 24, 25
        vmrgow \_c1, 24, 25
        lxvd2x     32+22, 15, 5
        lxvd2x     32+23, 16, 5
        vmrgew \_p2, 22, 23
        vmrgow \_c2, 22, 23
        lxvd2x     32+24, 17, 5
        lxvd2x     32+25, 18, 5
        vmrgew \_p3, 24, 25
        vmrgow \_c3, 24, 25
.endm

/*
 * load_coeffs_layout_2222 - Load coefficients for len=2 with 2-2-2-2 layout
 *
 * Loads 8 coefficient pairs (16 coefficients) from memory and transposes them
 * into a layout where pairs of coefficients share the same zeta value.
 *
 * Memory layout (8 pairs, 16 coefficients):
 *   [r[j+0], r[j+1], r[j+2], r[j+3], r[j+4], r[j+5], r[j+6], r[j+7],
 *    r[j+8], r[j+9], r[j+10], r[j+11], r[j+12], r[j+13], r[j+14], r[j+15]]
 *
 * After transpose, creates 2-2-2-2 pattern:
 *   r[j] vectors     (_c0, _c1, _c2, _c3):   [r[j+0], r[j+1], r[j+4], r[j+5]], ...
 *   r[j+len] vectors (_p0, _p1, _p2, _p3):   [r[j+2], r[j+3], r[j+6], r[j+7]], ...
 */
.macro load_coeffs_layout_2222 _c0, _c1, _c2, _c3, _p0, _p1, _p2, _p3
        lxvd2x     1, 0, 5
        lxvd2x     2, 10, 5
        xxpermdi 32+\_p0, 1, 2, 3
        xxpermdi 32+\_c0, 1, 2, 0
        lxvd2x     3, 11, 5
        lxvd2x     4, 12, 5
        xxpermdi 32+\_p1, 3, 4, 3
        xxpermdi 32+\_c1, 3, 4, 0
        lxvd2x     1, 15, 5
        lxvd2x     2, 16, 5
        xxpermdi 32+\_p2, 1, 2, 3
        xxpermdi 32+\_c2, 1, 2, 0
        lxvd2x     3, 17, 5
        lxvd2x     4, 18, 5
        xxpermdi 32+\_p3, 3, 4, 3
        xxpermdi 32+\_c3, 3, 4, 0
.endm

/*
 * load_std_coeffs_4x - Load current and peer coefficients
 */
.macro load_std_coeffs_4x _c0, _c1, _c2, _c3, _p0, _p1, _p2, _p3
        lxvd2x  32+\_p0, 5, 10
        lxvd2x  32+\_p1, 5, 12
        lxvd2x  32+\_p2, 5, 16
        lxvd2x  32+\_p3, 5, 18

        lxvd2x  32+\_c0, 5, 9
        lxvd2x  32+\_c1, 5, 11
        lxvd2x  32+\_c2, 5, 15
        lxvd2x  32+\_c3, 5, 17
.endm

/*
 * __store_std_coeffs_4x - Store updated coefficients after butterfly
 */
.macro __store_std_coeffs_4x _c0, _c1, _c2, _c3, _p0, _p1, _p2, _p3
        stxvd2x 32+\_c0, 5, 9
        stxvd2x 32+\_p0, 5, 10
        stxvd2x 32+\_c1, 5, 11
        stxvd2x 32+\_p1, 5, 12
        stxvd2x 32+\_c2, 5, 15
        stxvd2x 32+\_p2, 5, 16
        stxvd2x 32+\_c3, 5, 17
        stxvd2x 32+\_p3, 5, 18
.endm

/*
 * transpose_and_store_layout_2222 - Restore original order for len=2 layout
 */
.macro transpose_and_store_layout_2222 _c0, _c1, _c2, _c3, _p0, _p1, _p2, _p3
        xxpermdi 1, 32+\_c0, 32+\_p0, 0
        xxpermdi 2, 32+\_c0, 32+\_p0, 3
        stxvd2x    1, 0, 5
        stxvd2x    2, 10, 5
        xxpermdi 3, 32+\_c1, 32+\_p1, 0
        xxpermdi 4, 32+\_c1, 32+\_p1, 3
        stxvd2x    3, 11, 5
        stxvd2x    4, 12, 5
        xxpermdi 1, 32+\_c2, 32+\_p2, 0
        xxpermdi 2, 32+\_c2, 32+\_p2, 3
        stxvd2x    1, 15, 5
        stxvd2x    2, 16, 5
        xxpermdi 3, 32+\_c3, 32+\_p3, 0
        xxpermdi 4, 32+\_c3, 32+\_p3, 3
        stxvd2x    3, 17, 5
        stxvd2x    4, 18, 5
.endm

/*
 * transpose_and_store_layout_1111 - Restore original order for len=1 layout
 */
.macro transpose_and_store_layout_1111 _c0, _c1, _c2, _c3, _p0, _p1, _p2, _p3
        vmrgew 22, \_p0, \_c0
        vmrgow 23, \_p0, \_c0
        stxvd2x 32+22, 0, 5
        stxvd2x 32+23, 10, 5
        vmrgew 24, \_p1, \_c1
        vmrgow 25, \_p1, \_c1
        stxvd2x 32+24, 11, 5
        stxvd2x 32+25, 12, 5
        vmrgew 22, \_p2, \_c2
        vmrgow 23, \_p2, \_c2
        stxvd2x 32+22, 15, 5
        stxvd2x 32+23, 16, 5
        vmrgew 24, \_p3, \_c3
        vmrgow 25, \_p3, \_c3
        stxvd2x 32+24, 17, 5
        stxvd2x 32+25, 18, 5
.endm

/*
 * load_next_zetas_4x - Load next 4 zeta vectors
 */
.macro load_next_zetas_4x
        lxvd2x  32+V_Z0, 0, 14
        addi    14, 14, 16
        lxvd2x  32+V_Z1, 0, 14
        addi    14, 14, 16
        lxvd2x  32+V_Z2, 0, 14
        addi    14, 14, 16
        lxvd2x  32+V_Z3, 0, 14
        addi    14, 14, 16
.endm

/*
 * _fqmul_montgomery_reduce_2x - Pre-Power10 Montgomery reduction
 *
 * Uses vmulesw/vmulosw to process even and odd elements separately:
 *   - vmulesw: Multiply even signed words (elements 0, 2)
 *   - vmulosw: Multiply odd signed words (elements 1, 3)
 *
 * Parameters:
 *   _h1, _h2: Input/output vectors containing r[j+len] coefficients
 *   _vz0, _vz1: Zeta vectors for multiplication
 */
.macro _fqmul_montgomery_reduce_2x  _h1, _h2, _vz0, _vz1, _t1, _t2
        /* Compute 64-bit products for even and odd elements */
        vmulesw 22, \_h1, \_vz0      # v22 = even elements of (h1 * vz0)
        vmulosw 23, \_h1, \_vz0      # v23 = odd elements of (h1 * vz0)
        vmulesw 26, \_h2, \_vz1      # v26 = even elements of (h2 * vz1)
        vmulosw 27, \_h2, \_vz1      # v27 = odd elements of (h2 * vz1)

        /* Montgomery reduction: t = (a * QINV) mod 2^32 (lower 32 bits) */
        vmulosw 24, 22, QINV         # Even elements: (a * QINV) mod 2^32
        vmulosw 25, 23, QINV         # Odd elements: (a * QINV) mod 2^32
        vmulosw 28, 26, QINV
        vmulosw 29, 27, QINV

        /* Compute t * Q (lower 32 bits of 64-bit product) */
        vmulosw 24, 24, V_Q
        vmulosw 25, 25, V_Q
        vmulosw 28, 28, V_Q
        vmulosw 29, 29, V_Q

        /* Subtract to get final result: (a - t*Q) >> 32 */
        vsubudm 22, 22, 24           # 64-bit subtraction for even elements
        vsubudm 23, 23, 25           # 64-bit subtraction for odd elements
        vsubudm 26, 26, 28
        vsubudm 27, 27, 29

        /* Merge even and odd results back together */
        vmrgew  \_t1, 22, 23
        vmrgew  \_t2, 26, 27
.endm

/*
 * _fqmul_montgomery_reduce_4x - Montgomery reduction for 4 vectors
 *
 * Wrapper that applies Montgomery reduction to 4 coefficient vectors
 * by calling the 2-vector version twice.
 */
.macro _fqmul_montgomery_reduce_4x  _h1, _h2, _h3, _h4, _vz0, _vz1, _vz2, _vz3
	_fqmul_montgomery_reduce_2x  \_h1, \_h2, \_vz0, \_vz1, \_h1, \_h2
	_fqmul_montgomery_reduce_2x  \_h3, \_h4, \_vz2, \_vz3, \_h3, \_h4
.endm

/*
 * fqmul_butterfly_add_sub_4x - Combined Montgomery reduction and butterfly
 *
 * Performs the complete INTT butterfly operation for 4 coefficient pairs:
 *   1. Butterfly: temp = r[j] + r[j+len], r[j+len] = r[j] - r[j+len]
 *   2. Set r[j] = temp
 *   3. Perform montgomery reduction: r[j+len] = montgomery_reduce(zeta * r[j+len])
 *
 * This is the core operation of the INTT, combining modular multiplication
 * with the butterfly structure. The Montgomery reduction efficiently computes
 * (zeta * hi) mod Q without explicit division.
 *
 * Parameters:
 *   _lo1-_lo4: Current coefficient vectors (r[j]) - input and output
 *   _hi1-_hi4: Peer coefficient vectors (r[j+len]) - input and output
 *   _vz0-_vz3: Zeta vectors for Montgomery multiplication
 *
 * Output (in-place modification):
 *   _lo1-_lo4: Updated with (r[j] + t)
 *   _hi1-_hi4: Updated with (r[j] - t)
 */
.macro fqmul_butterfly_add_sub_4x _lo1, _hi1, _lo2, _hi2, _lo3, _hi3, _lo4, _hi4, _vz0, _vz1, _vz2, _vz3
        # Save t values before they get overwritten
        vor  26, \_hi1, \_hi1    # v26 = t1
        vor  27, \_hi2, \_hi2    # v27 = t2
        vor  28, \_hi3, \_hi3    # v28 = t3
        vor  29, \_hi4, \_hi4    # v29 = t4

        # new hi = lo - t
        vsubuwm  \_hi1, \_lo1, 26
        vsubuwm  \_hi2, \_lo2, 27
        vsubuwm  \_hi3, \_lo3, 28
        vsubuwm  \_hi4, \_lo4, 29

        # new lo = lo + t
        vadduwm  \_lo1, \_lo1, 26
        vadduwm  \_lo2, \_lo2, 27
        vadduwm  \_lo3, \_lo3, 28
        vadduwm  \_lo4, \_lo4, 29

        _fqmul_montgomery_reduce_4x \_hi1, \_hi2, \_hi3, \_hi4, \_vz0, \_vz1, \_vz2, \_vz3
.endm

/* ========================================================================= */
/*
 * _GS_butterfly_len1_16x - Standard Cooley-Tukey butterfly for len 1 with 1111 layout.
 */
.macro _GS_butterfly_len1_16x start, start2
	set_coeff_base_offset \start
        load_coeffs_layout_1111 vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3

	set_coeff_base_offset \start2
        load_coeffs_layout_1111 vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3

        load_next_zetas_4x
	fqmul_butterfly_add_sub_4x vac0, vap0, vac1, vap1,  \
                                   vac2, vap2, vac3, vap3, V_Z0, V_Z1, V_Z2, V_Z3

        load_next_zetas_4x
	fqmul_butterfly_add_sub_4x vbc0, vbp0, vbc1, vbp1,  \
                                   vbc2, vbp2, vbc3, vbp3, V_Z0, V_Z1, V_Z2, V_Z3

        transpose_and_store_layout_1111 vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
	set_coeff_base_offset \start
        transpose_and_store_layout_1111 vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3
.endm

/*
 * _GS_butterfly_len2_16x - Standard Cooley-Tukey butterfly for len 2 with 2222 layout.
 */
.macro _GS_butterfly_len2_16x start, start2
	set_coeff_base_offset \start
        load_coeffs_layout_2222 vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3
	set_coeff_base_offset \start2
        load_coeffs_layout_2222 vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3

        load_next_zetas_4x
	fqmul_butterfly_add_sub_4x vac0, vap0, vac1, vap1,  \
                                   vac2, vap2, vac3, vap3, V_Z0, V_Z1, V_Z2, V_Z3
        load_next_zetas_4x
	fqmul_butterfly_add_sub_4x vbc0, vbp0, vbc1, vbp1,  \
                                   vbc2, vbp2, vbc3, vbp3, V_Z0, V_Z1, V_Z2, V_Z3

        transpose_and_store_layout_2222 vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
	set_coeff_base_offset \start
        transpose_and_store_layout_2222 vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3
.endm

/*
 * _GS_butterfly_len4_16x - Standard Cooley-Tukey butterfly for len 4
 */
.macro _GS_butterfly_len4_16x start, start2
	set_coeff_base_offset \start
        load_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3

	set_coeff_base_offset \start2
        load_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3

        load_next_zetas_4x
	fqmul_butterfly_add_sub_4x vac0, vap0, vac1, vap1,  \
                                   vac2, vap2, vac3, vap3, V_Z0, V_Z1, V_Z2, V_Z3

        load_next_zetas_4x
	fqmul_butterfly_add_sub_4x vbc0, vbp0, vbc1, vbp1,  \
                                   vbc2, vbp2, vbc3, vbp3, V_Z0, V_Z1, V_Z2, V_Z3

        __store_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
	set_coeff_base_offset \start
        __store_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3
.endm

/*
 * _GS_butterfly_len8_16x - Standard Cooley-Tukey butterfly for len 8
 */
.macro _GS_butterfly_len8_16x start, start2
	set_coeff_base_offset \start
        load_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3

	set_coeff_base_offset \start2
        load_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3

        load_next_zetas_4x
	fqmul_butterfly_add_sub_4x vac0, vap0, vac1, vap1,  \
                                   vac2, vap2, vac3, vap3, V_Z0, V_Z0, V_Z1, V_Z1

	fqmul_butterfly_add_sub_4x vbc0, vbp0, vbc1, vbp1,  \
                                   vbc2, vbp2, vbc3, vbp3, V_Z2, V_Z2, V_Z3, V_Z3

        __store_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
	set_coeff_base_offset \start
        __store_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3
.endm

/*
 * _GS_butterfly_len16_16x - Standard Cooley-Tukey butterfly for len 16
 */
.macro _GS_butterfly_len16_16x start, start2, start3, start4
	set_coeff_base_offset \start
        load_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3

	set_coeff_base_offset \start2
        load_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3

        load_next_zetas_4x
        fqmul_butterfly_add_sub_4x vac0, vap0, vac1, vap1,  \
                                   vac2, vap2, vac3, vap3, V_Z0, V_Z0, V_Z0, V_Z0

        fqmul_butterfly_add_sub_4x vbc0, vbp0, vbc1, vbp1,  \
                                   vbc2, vbp2, vbc3, vbp3, V_Z1, V_Z1, V_Z1, V_Z1

        __store_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
        set_coeff_base_offset \start
        __store_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3

	set_coeff_base_offset \start3
        load_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3

	set_coeff_base_offset \start4
        load_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3

        fqmul_butterfly_add_sub_4x vac0, vap0, vac1, vap1,  \
                                   vac2, vap2, vac3, vap3, V_Z2, V_Z2, V_Z2, V_Z2

        fqmul_butterfly_add_sub_4x vbc0, vbp0, vbc1, vbp1,  \
                                   vbc2, vbp2, vbc3, vbp3, V_Z3, V_Z3, V_Z3, V_Z3

        __store_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
	set_coeff_base_offset \start3
        __store_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3
.endm

/*
 * _GS_butterfly_std_16x - Standard Cooley-Tukey butterfly for len >= 4
 *  Interleave 2 4-bf-pairs vectors.
 */
.macro _GS_butterfly_std_16x  start, start2, _vz0, _vz1, _vz2, _vz3
	set_coeff_base_offset \start
        load_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3

	set_coeff_base_offset \start2
        load_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3

        fqmul_butterfly_add_sub_4x vbc0, vbp0, vbc1, vbp1,  \
                                   vbc2, vbp2, vbc3, vbp3, \_vz0, \_vz1, \_vz2, \_vz3
        fqmul_butterfly_add_sub_4x vac0, vap0, vac1, vap1,  \
                                   vac2, vap2, vac3, vap3, \_vz0, \_vz1, \_vz2, \_vz3

        __store_std_coeffs_4x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
	set_coeff_base_offset \start
        __store_std_coeffs_4x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3
.endm

/*
 * load_f_coeffs_8x - Load 8 coefficient vectors for F multiplication
 */
.macro load_f_coeffs_8x _c0, _c1, _c2, _c3, _c4, _c5, _c6, _c7
        load_std_coeffs_4x \_c0, \_c1, \_c2, \_c3, \_c4, \_c5, \_c6, \_c7
.endm

/*
 * store_f_reduced_8x - Store 8 F-reduced coefficients and advance pointer
 */
.macro store_f_coeffs_8x _c0, _c1, _c2, _c3, _c4, _c5, _c6, _c7
        __store_std_coeffs_4x \_c0, \_c1, \_c2, \_c3, \_c4, \_c5, \_c6, \_c7
	addi	5, 5, 128
.endm

/*
 * poly_fqmul_montgomery_reduce_16x - Process 64 coefficients with F constant
 */
.macro poly_fqmul_montgomery_reduce_16x
	load_f_coeffs_8x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3
        _fqmul_montgomery_reduce_4x vac0, vac1, vac2, vac3, V_F, V_F, V_F, V_F
        _fqmul_montgomery_reduce_4x vap0, vap1, vap2, vap3, V_F, V_F, V_F, V_F
	store_f_coeffs_8x vac0, vac1, vac2, vac3, vap0, vap1, vap2, vap3

	load_f_coeffs_8x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
        _fqmul_montgomery_reduce_4x vbc0, vbc1, vbc2, vbc3, V_F, V_F, V_F, V_F
        _fqmul_montgomery_reduce_4x vbp0, vbp1, vbp2, vbp3, V_F, V_F, V_F, V_F
	store_f_coeffs_8x vbc0, vbc1, vbc2, vbc3, vbp0, vbp1, vbp2, vbp3
.endm

/*
 * mld_invntt_ppc64le_asm - Inverse Number Theoretic Transform for ML-DSA
 *
 * Function signature:
 *   void mld_invntt_ppc64le_asm(int32_t *r, const int32_t *consts)
 *
 * Parameters:
 *   r3 (r): Pointer to coefficient array (256 int32_t elements)
 *   r4 (consts): Pointer to constants structures containing:
 *        - Q (modulus = 8380417)
 *        - QINV (Q^-1 mod 2^32 for Montgomery reduction)
 *        - Inverse zetas array (127 precomputed inverse twiddle factors)
 *        - F constant (41978 = mont^2/256 for final scaling)
 *
 * Description:
 *   Computes inverse NTT using Gentleman-Sande algorithm with 8 layers.
 *   Transforms coefficients from NTT domain back to normal domain.
 *
 *   Layer structure (increasing lengths):
 *     Layer 1: len=1   (128 groups, 2 coefficients each)
 *     Layer 2: len=2   (64 groups, 4 coefficients each)
 *     Layer 3: len=4   (32 groups, 8 coefficients each)
 *     Layer 4: len=8   (16 groups, 16 coefficients each)
 *     Layer 5: len=16  (8 groups, 32 coefficients each)
 *     Layer 6: len=32  (4 groups, 64 coefficients each)
 *     Layer 7: len=64  (2 groups, 128 coefficients each)
 *     Layer 8: len=128 (1 group, 256 coefficients)
 *
 *   Each layer processes coefficients in two "legs":
 *     Leg 1: r[j], r[j+next], r[j+2*next], r[j+3*next]
 *     Leg 2: r[j+len], r[j+len+next], r[j+len+2*next], r[j+len+3*next]
 *
 * Special layouts:
 *   - len=2: Uses 2-2-2-2 layout (pairs share same zeta)
 *     Example: coeff[a1,a2,a3,a4] uses zeta[z1,z1,z2,z2]
 *   - len=1: Uses 1-1-1-1 layout (alternating pattern)
 *   - Other lengths: Standard 4-element vector processing
 *
 * Vector processing:
 *   Processes 16 vectors (64 coefficients) per iteration
 */
.balign 16
.global MLD_ASM_NAMESPACE(invntt_ppc64le_asm)
MLD_ASM_FN_SYMBOL(invntt_ppc64le_asm)

        SAVE_REGS

        /* load Q and QINV */
        lvx     V_Q, 0, 4
        li      10, QINV_OFFSET
        lvx     QINV, 10, 4

        /* set zetas array */
        addi      14, 4, ZETA_INTT_OFFSET

        /*
         * Layer 1: len = 1 (Special 1-1-1-1 Layout)
         *
         * Special SIMD Layout (1-1-1-1):
         *   Memory: [a0, a1, a2, a3, a4, a5, a6, a7, ...]
         *   After transpose:
         *     Current vectors: [a0, a4, a2, a6], [a8, a12, a10, a14], ...
         *     Peer vectors:    [a1, a5, a3, a7], [a9, a13, a11, a15], ...
         */
        set_current_offsets_4x 0, 0x20, 0x40, 0x60
        set_peer_offsets_4x 0x10, 0x30, 0x50, 0x70

        _GS_butterfly_len1_16x 0, 128
        _GS_butterfly_len1_16x 256, 384
        _GS_butterfly_len1_16x 512, 640
        _GS_butterfly_len1_16x 768, 896

.align 4
        /*
         * Layer 2: len = 2 (Special 2-2-2-2 Layout)
         *
         * Special SIMD Layout (2-2-2-2):
         *   Memory: [a0, a1, a2, a3, a4, a5, a6, a7, ...]
         *   After transpose:
         *     Current vectors: [a0, a1, a4, a5], [a8, a9, a12, a13], ...
         *     Peer vectors:    [a2, a3, a6, a7], [a10, a11, a14, a15], ...
         */
        _GS_butterfly_len2_16x 0, 128
        _GS_butterfly_len2_16x 256, 384
        _GS_butterfly_len2_16x 512, 640
        _GS_butterfly_len2_16x 768, 896

.align 4
        /*
         * Layer 3: len = 4
         */
#define STRIDE4 0x10
        #set_current_offsets_4x 0, 0x20, 0x40, 0x60
        #set_peer_offsets_4x STRIDE4, STRIDE4+0x20, STRIDE4+0x40, STRIDE4+0x60

        _GS_butterfly_len4_16x 0, 128
        _GS_butterfly_len4_16x 256, 384
        _GS_butterfly_len4_16x 512, 640
        _GS_butterfly_len4_16x 768, 896

.align 4
        /*
         * Layer 4: len = 8
         */
#define STRIDE8 0x20
        set_current_offsets_4x 0, 0x10, 0x40, 0x50
        set_peer_offsets_4x STRIDE8, STRIDE8+0x10, STRIDE8+0x40, STRIDE8+0x50

        _GS_butterfly_len8_16x 0, 128
        _GS_butterfly_len8_16x 256, 384
        _GS_butterfly_len8_16x 512, 640
        _GS_butterfly_len8_16x 768, 896

.align 4
        /*
         * Layer 5: len = 16
         */
#define STRIDE16 0x40
        set_current_offsets_4x 0, 0x10, 0x20, 0x30
        set_peer_offsets_4x STRIDE16, STRIDE16+0x10, STRIDE16+0x20, STRIDE16+0x30

        _GS_butterfly_len16_16x 0, 128, 256, 384
        _GS_butterfly_len16_16x 512, 640, 768, 896

.align 4
        /*
         * Layer 6: len = 32
         */
#define STRIDE32 0x80
        #set_current_offsets_4x 0, 0x10, 0x20, 0x30
        set_peer_offsets_4x STRIDE32, STRIDE32+0x10, STRIDE32+0x20, STRIDE32+0x30

        load_next_zetas_4x
        _GS_butterfly_std_16x 0, 64, V_Z0, V_Z0, V_Z0, V_Z0
        _GS_butterfly_std_16x 256, 320, V_Z1, V_Z1, V_Z1, V_Z1
        _GS_butterfly_std_16x 512, 576, V_Z2, V_Z2, V_Z2, V_Z2
        _GS_butterfly_std_16x 768, 832, V_Z3, V_Z3, V_Z3, V_Z3

.align 4
        /*
         * Layer 7: len = 64
         */
#define STRIDE64 0x100
        #set_current_offsets_4x 0, 0x10, 0x20, 0x30
        set_peer_offsets_4x STRIDE64, STRIDE64+0x10, STRIDE64+0x20, STRIDE64+0x30

        lvx     V_ZETA, 0, 14
        addi    14, 14, 16
        _GS_butterfly_std_16x 0, 64, V_ZETA, V_ZETA, V_ZETA, V_ZETA
        _GS_butterfly_std_16x 128, 192, V_ZETA, V_ZETA, V_ZETA, V_ZETA

        lvx     V_ZETA, 0, 14
        addi    14, 14, 16
        _GS_butterfly_std_16x 512, 576, V_ZETA, V_ZETA, V_ZETA, V_ZETA
        _GS_butterfly_std_16x 640, 704, V_ZETA, V_ZETA, V_ZETA, V_ZETA

.align 4
        /*
         * Layer 8: len = 128
         */
#define STRIDE128 0x200
        #set_current_offsets_4x 0, 0x10, 0x20, 0x30
        set_peer_offsets_4x STRIDE128, STRIDE128+0x10, STRIDE128+0x20, STRIDE128+0x30

        lvx     V_ZETA, 0, 14
        addi    14, 14, 16

        _GS_butterfly_std_16x 0, 64, V_ZETA, V_ZETA, V_ZETA, V_ZETA
        _GS_butterfly_std_16x 128, 192, V_ZETA, V_ZETA, V_ZETA, V_ZETA
        _GS_butterfly_std_16x 256, 320, V_ZETA, V_ZETA, V_ZETA, V_ZETA
        _GS_butterfly_std_16x 384, 448, V_ZETA, V_ZETA, V_ZETA, V_ZETA

        /*
         * Final reduction step: Multiply all coefficients by F constant
         *
         * F = 41978 = mont^2/256 (Montgomery form of 1/256)
         * This completes the inverse NTT by scaling down by 1/N where N=256
         *
         * For each coefficient:
         *   a[j] = montgomery_reduce((int64_t)F * a[j])
         *
         * Processes all 256 coefficients in 4 iterations of 64 coefficients each
         */
        addi    10, 4, FCONST_OFFSET
        lvx     V_F, 0, 10

        mr      5, 3
        set_current_offsets_4x 0, 0x10, 0x20, 0x30
        set_peer_offsets_4x 0x40, 0x50, 0x60, 0x70

        poly_fqmul_montgomery_reduce_16x
        poly_fqmul_montgomery_reduce_16x
        poly_fqmul_montgomery_reduce_16x
        poly_fqmul_montgomery_reduce_16x

        RESTORE_REGS
        blr

/* To facilitate single-compilation-unit (SCU) builds, undefine all macros.
 * Don't modify by hand -- this is auto-generated by scripts/autogen. */
#undef vac0
#undef vac1
#undef vac2
#undef vac3
#undef vap0
#undef vap1
#undef vap2
#undef vap3
#undef vbc0
#undef vbc1
#undef vbc2
#undef vbc3
#undef vbp0
#undef vbp1
#undef vbp2
#undef vbp3
#undef QINV
#undef V_Q
#undef V_F
#undef V_ZETA
#undef V_Z0
#undef V_Z1
#undef V_Z2
#undef V_Z3
#undef STRIDE4
#undef STRIDE8
#undef STRIDE16
#undef STRIDE32
#undef STRIDE64
#undef STRIDE128

/* simpasm: footer-start */
#endif /* MLD_SYS_PPC64LE_POWER8_VECTOR && MLD_ARITH_BACKEND_PPC64LE_DEFAULT && \
          !MLD_CONFIG_MULTILEVEL_NO_SHARED */
