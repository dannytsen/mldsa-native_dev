/*
 * Copyright (c) The mlkem-native project authors
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */

/*
 * Copyright IBM Corp. 2025, 2026
 *
 * ===================================================================================
 * Written by Danny Tsen <dtsen@us.ibm.com>
 */

/*yaml
  Name: pointwise_acc_l7_ppc64le_asm
  Description: ppc64le64 pointwise multiply-accumulate of length-7 polynomial vectors
  Signature: void mld_pointwise_acc_l7_ppc64le_asm(int32_t *c, const int32_t a[7][256], const int32_t b[7][256], const int32_t *qdata)
  ABI:
    Architecture: powerpc64le
    CallingConvention: ELFv2
    Features: [POWER8_VECTOR]
    r3:
      type: buffer
      size_bytes: 1024
      permissions: write-only
      c_parameter: int32_t *c
      description: output polynomial (256 x int32_t)
    r4:
      type: buffer
      size_bytes: 7168
      permissions: read-only
      c_parameter: const int32_t a[7][256]
      description: Input polynomial vector a (7 x 256 x int32_t)
    r5:
      type: buffer
      size_bytes: 7168
      permissions: read-only
      c_parameter: const int32_t b[7][256]
      description: Input polynomial vector b (7 x 256 x int32_t)
    r6:
      type: buffer
      size_bytes: 2064
      permissions: read-only
      c_parameter: const int32_t *qdata
      description: Precomputed constants (516 x int32_t)
*/

#include "../../../common.h"
#if defined(MLD_SYS_PPC64LE_POWER8_VECTOR) && \
    defined(MLD_ARITH_BACKEND_PPC64LE_DEFAULT) && \
    !defined(MLD_CONFIG_MULTILEVEL_NO_SHARED) && \
    (defined(MLD_CONFIG_MULTILEVEL_WITH_SHARED) || MLDSA_L == 7)
/* simpasm: header-end */

#include "consts.h"

#define QINV    0
#define V_Q     1

.machine "any"
.text

/*
 * Stack frame (128 bytes): 0..31 is the ELFv2 header (back chain, CR, LR,
 * TOC); v20-v25 are saved at 32..127.
 */
.macro SAVE_REGS
        stdu    1, -128(1)
        mflr    0
        li      10, 32
        li      11, 48
        li      12, 64
        stxvd2x 32+20, 10, 1
        stxvd2x 32+21, 11, 1
        stxvd2x 32+22, 12, 1
        li      10, 80
        li      11, 96
        li      12, 112
        stxvd2x 32+23, 10, 1
        stxvd2x 32+24, 11, 1
        stxvd2x 32+25, 12, 1
.endm

.macro RESTORE_REGS
        li      10, 32
        li      11, 48
        li      12, 64
        lxvd2x  32+20, 10, 1
        lxvd2x  32+21, 11, 1
        lxvd2x  32+22, 12, 1
        li      10, 80
        li      11, 96
        li      12, 112
        lxvd2x  32+23, 10, 1
        lxvd2x  32+24, 11, 1
        lxvd2x  32+25, 12, 1

        mtlr    0
        addi    1, 1, 128
.endm

/*
 * r8, r9, r10 hold the constants 16, 32, 48 (set once before the loop).
 * r7 / r11 are scratch pointers to the current plane of a / b.
 */
.macro Load_poly_points off
        addi    7, 4, \off
        addi    11, 5, \off
        lxvd2x  32+2, 0, 7
        lxvd2x  32+3, 8, 7
        lxvd2x  32+4, 9, 7
        lxvd2x  32+5, 10, 7

        lxvd2x  32+6, 0, 11
        lxvd2x  32+7, 8, 11
        lxvd2x  32+8, 9, 11
        lxvd2x  32+9, 10, 11
.endm

.macro Store_poly_points
        stxvd2x  32+2, 0, 3
        stxvd2x  32+3, 8, 3
        stxvd2x  32+4, 9, 3
        stxvd2x  32+5, 10, 3
        addi    3, 3, 64
        addi    4, 4, 64
        addi    5, 5, 64
.endm

/*
 * _montgomery_reduce_2x - Pre-Power10 Montgomery reduction
 */
.macro _montgomery_reduce_2x  _a1, _a2
        /* Montgomery reduction: t = (a * QINV) mod 2^32 (lower 32 bits) */
        vmulosw 14, 10, QINV         # Even elements: (a * QINV) mod 2^32
        vmulosw 15, 11, QINV         # Odd elements: (a * QINV) mod 2^32
        vmulosw 16, 12, QINV
        vmulosw 17, 13, QINV

        /* Compute t * Q (lower 32 bits of 64-bit product) */
        vmulosw 14, 14, V_Q
        vmulosw 15, 15, V_Q
        vmulosw 16, 16, V_Q
        vmulosw 17, 17, V_Q

        /* Subtract to get final result: (a - t*Q) >> 32 */
        vsubudm 10, 10, 14           # 64-bit subtraction for even elements
        vsubudm 11, 11, 15           # 64-bit subtraction for odd elements
        vsubudm 12, 12, 16
        vsubudm 13, 13, 17

        /* Merge even and odd results back together */
        vmrgew  \_a1, 10, 11
        vmrgew  \_a2, 12, 13
.endm

/*
 * _montgomery_reduce_4x - Montgomery reduction for 4 vectors
 *
 */
.macro _montgomery_reduce_4x
        vmr 10, 18
        vmr 11, 19
        vmr 12, 20
        vmr 13, 21
        _montgomery_reduce_2x  2, 3
        vmr 10, 22
        vmr 11, 23
        vmr 12, 24
        vmr 13, 25
        _montgomery_reduce_2x  4, 5
.endm

.macro _pointwise_mul off, e1, o1, e2, o2, e3, o3, e4, o4
        Load_poly_points \off
        vmulesw \e1, 2, 6      # v10 = even elements
        vmulosw \o1, 2, 6      # v11 = odd elements
        vmulesw \e2, 3, 7      # v12 = even elements
        vmulosw \o2, 3, 7      # v13 = odd elements
        vmulesw \e3, 4, 8      # v14 = even elements
        vmulosw \o3, 4, 8      # v15 = odd elements
        vmulesw \e4, 5, 9      # v16 = even elements
        vmulosw \o4, 5, 9      # v17 = odd elements
.endm

.macro _acc_l7
        vaddudm 18, 10, 18
        vaddudm 19, 11, 19
        vaddudm 20, 12, 20
        vaddudm 21, 13, 21
        vaddudm 22, 14, 22
        vaddudm 23, 15, 23
        vaddudm 24, 16, 24
        vaddudm 25, 17, 25
.endm

/*
 * pointwise_mul_l7_load_store -
 *   load, mul and store 4 vectors.
 */
.macro pointwise_mul_l7_load_store
        /* base vectors for acc */
        _pointwise_mul 0, 18, 19, 20, 21, 22, 23, 24, 25

        _pointwise_mul 1024, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 2048, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 3072, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 4096, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 5120, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 6144, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _montgomery_reduce_4x
        Store_poly_points
.endm

/*
 * mld_pointwise_acc_l7_ppc64le_asm(int32_t *c, const int32_t a[7][256],
 *                                  const int32_t b[7][256], const int32_t *qdata)
 *
 * Pointwise multiplication with accumulation across multiple polynomial vectors
 */
.balign 16
.global MLD_ASM_NAMESPACE(pointwise_acc_l7_ppc64le_asm)
MLD_ASM_FN_SYMBOL(pointwise_acc_l7_ppc64le_asm)

        SAVE_REGS

        /* load Q and QINV */
        lxvd2x  32+V_Q, 0, 6
        li      10, QINV_OFFSET
        lxvd2x  32+QINV, 10, 6

        li      7, 16
        mtctr   7

        /* constant byte offsets used by Load/Store_poly_points */
        li      8, 16
        li      9, 32
        li      10, 48

mld_pointwise_acc_l7_ppc64le_loop:
        /* base vectors for acc */
        _pointwise_mul 0, 18, 19, 20, 21, 22, 23, 24, 25

        _pointwise_mul 1024, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 2048, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 3072, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 4096, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 5120, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _pointwise_mul 6144, 10, 11, 12, 13, 14, 15, 16, 17
        _acc_l7

        _montgomery_reduce_4x
        Store_poly_points

        bdnz    mld_pointwise_acc_l7_ppc64le_loop

        RESTORE_REGS
        blr

/* To facilitate single-compilation-unit (SCU) builds, undefine all macros.
 * Don't modify by hand -- this is auto-generated by scripts/autogen. */
#undef QINV
#undef V_Q

/* simpasm: footer-start */
#endif /* MLD_SYS_PPC64LE_POWER8_VECTOR && MLD_ARITH_BACKEND_PPC64LE_DEFAULT && \
          !MLD_CONFIG_MULTILEVEL_NO_SHARED && \
          (MLD_CONFIG_MULTILEVEL_WITH_SHARED || MLDSA_L == 7) */
