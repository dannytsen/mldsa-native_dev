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

/*
 * WARNING: This file is auto-derived from the mldsa-native source file
 *   dev/ppc64le/src/mldsa_pointwise_acc_l7_ppc64le_asm.S using scripts/simpasm. Do not modify it directly.
 */

.text
.balign 4
.global MLD_ASM_NAMESPACE(pointwise_acc_l7_ppc64le_asm)
MLD_ASM_FN_SYMBOL(pointwise_acc_l7_ppc64le_asm)

        stdu 1, -128(1)
        mflr 0
        li 10, 32
        li 11, 48
        li 12, 64
        stxvd2x 52, 10, 1
        stxvd2x 53, 11, 1
        stxvd2x 54, 12, 1
        li 10, 80
        li 11, 96
        li 12, 112
        stxvd2x 55, 10, 1
        stxvd2x 56, 11, 1
        stxvd2x 57, 12, 1
        lxvd2x 33, 0, 6
        li 10, 16
        lxvd2x 32, 10, 6
        li 7, 16
        mtctr 7
        li 8, 16
        li 9, 32
        li 10, 48

mld_pointwise_acc_l7_ppc64le_loop:
        addi 7, 4, 0
        addi 11, 5, 0
        lxvd2x 34, 0, 7
        lxvd2x 35, 8, 7
        lxvd2x 36, 9, 7
        lxvd2x 37, 10, 7
        lxvd2x 38, 0, 11
        lxvd2x 39, 8, 11
        lxvd2x 40, 9, 11
        lxvd2x 41, 10, 11
        vmulesw 18, 2, 6
        vmulosw 19, 2, 6
        vmulesw 20, 3, 7
        vmulosw 21, 3, 7
        vmulesw 22, 4, 8
        vmulosw 23, 4, 8
        vmulesw 24, 5, 9
        vmulosw 25, 5, 9
        addi 7, 4, 1024
        addi 11, 5, 1024
        lxvd2x 34, 0, 7
        lxvd2x 35, 8, 7
        lxvd2x 36, 9, 7
        lxvd2x 37, 10, 7
        lxvd2x 38, 0, 11
        lxvd2x 39, 8, 11
        lxvd2x 40, 9, 11
        lxvd2x 41, 10, 11
        vmulesw 10, 2, 6
        vmulosw 11, 2, 6
        vmulesw 12, 3, 7
        vmulosw 13, 3, 7
        vmulesw 14, 4, 8
        vmulosw 15, 4, 8
        vmulesw 16, 5, 9
        vmulosw 17, 5, 9
        vaddudm 18, 10, 18
        vaddudm 19, 11, 19
        vaddudm 20, 12, 20
        vaddudm 21, 13, 21
        vaddudm 22, 14, 22
        vaddudm 23, 15, 23
        vaddudm 24, 16, 24
        vaddudm 25, 17, 25
        addi 7, 4, 2048
        addi 11, 5, 2048
        lxvd2x 34, 0, 7
        lxvd2x 35, 8, 7
        lxvd2x 36, 9, 7
        lxvd2x 37, 10, 7
        lxvd2x 38, 0, 11
        lxvd2x 39, 8, 11
        lxvd2x 40, 9, 11
        lxvd2x 41, 10, 11
        vmulesw 10, 2, 6
        vmulosw 11, 2, 6
        vmulesw 12, 3, 7
        vmulosw 13, 3, 7
        vmulesw 14, 4, 8
        vmulosw 15, 4, 8
        vmulesw 16, 5, 9
        vmulosw 17, 5, 9
        vaddudm 18, 10, 18
        vaddudm 19, 11, 19
        vaddudm 20, 12, 20
        vaddudm 21, 13, 21
        vaddudm 22, 14, 22
        vaddudm 23, 15, 23
        vaddudm 24, 16, 24
        vaddudm 25, 17, 25
        addi 7, 4, 3072
        addi 11, 5, 3072
        lxvd2x 34, 0, 7
        lxvd2x 35, 8, 7
        lxvd2x 36, 9, 7
        lxvd2x 37, 10, 7
        lxvd2x 38, 0, 11
        lxvd2x 39, 8, 11
        lxvd2x 40, 9, 11
        lxvd2x 41, 10, 11
        vmulesw 10, 2, 6
        vmulosw 11, 2, 6
        vmulesw 12, 3, 7
        vmulosw 13, 3, 7
        vmulesw 14, 4, 8
        vmulosw 15, 4, 8
        vmulesw 16, 5, 9
        vmulosw 17, 5, 9
        vaddudm 18, 10, 18
        vaddudm 19, 11, 19
        vaddudm 20, 12, 20
        vaddudm 21, 13, 21
        vaddudm 22, 14, 22
        vaddudm 23, 15, 23
        vaddudm 24, 16, 24
        vaddudm 25, 17, 25
        addi 7, 4, 4096
        addi 11, 5, 4096
        lxvd2x 34, 0, 7
        lxvd2x 35, 8, 7
        lxvd2x 36, 9, 7
        lxvd2x 37, 10, 7
        lxvd2x 38, 0, 11
        lxvd2x 39, 8, 11
        lxvd2x 40, 9, 11
        lxvd2x 41, 10, 11
        vmulesw 10, 2, 6
        vmulosw 11, 2, 6
        vmulesw 12, 3, 7
        vmulosw 13, 3, 7
        vmulesw 14, 4, 8
        vmulosw 15, 4, 8
        vmulesw 16, 5, 9
        vmulosw 17, 5, 9
        vaddudm 18, 10, 18
        vaddudm 19, 11, 19
        vaddudm 20, 12, 20
        vaddudm 21, 13, 21
        vaddudm 22, 14, 22
        vaddudm 23, 15, 23
        vaddudm 24, 16, 24
        vaddudm 25, 17, 25
        addi 7, 4, 5120
        addi 11, 5, 5120
        lxvd2x 34, 0, 7
        lxvd2x 35, 8, 7
        lxvd2x 36, 9, 7
        lxvd2x 37, 10, 7
        lxvd2x 38, 0, 11
        lxvd2x 39, 8, 11
        lxvd2x 40, 9, 11
        lxvd2x 41, 10, 11
        vmulesw 10, 2, 6
        vmulosw 11, 2, 6
        vmulesw 12, 3, 7
        vmulosw 13, 3, 7
        vmulesw 14, 4, 8
        vmulosw 15, 4, 8
        vmulesw 16, 5, 9
        vmulosw 17, 5, 9
        vaddudm 18, 10, 18
        vaddudm 19, 11, 19
        vaddudm 20, 12, 20
        vaddudm 21, 13, 21
        vaddudm 22, 14, 22
        vaddudm 23, 15, 23
        vaddudm 24, 16, 24
        vaddudm 25, 17, 25
        addi 7, 4, 6144
        addi 11, 5, 6144
        lxvd2x 34, 0, 7
        lxvd2x 35, 8, 7
        lxvd2x 36, 9, 7
        lxvd2x 37, 10, 7
        lxvd2x 38, 0, 11
        lxvd2x 39, 8, 11
        lxvd2x 40, 9, 11
        lxvd2x 41, 10, 11
        vmulesw 10, 2, 6
        vmulosw 11, 2, 6
        vmulesw 12, 3, 7
        vmulosw 13, 3, 7
        vmulesw 14, 4, 8
        vmulosw 15, 4, 8
        vmulesw 16, 5, 9
        vmulosw 17, 5, 9
        vaddudm 18, 10, 18
        vaddudm 19, 11, 19
        vaddudm 20, 12, 20
        vaddudm 21, 13, 21
        vaddudm 22, 14, 22
        vaddudm 23, 15, 23
        vaddudm 24, 16, 24
        vaddudm 25, 17, 25
        vmr 10, 18
        vmr 11, 19
        vmr 12, 20
        vmr 13, 21
        vmulosw 14, 10, 0
        vmulosw 15, 11, 0
        vmulosw 16, 12, 0
        vmulosw 17, 13, 0
        vmulosw 14, 14, 1
        vmulosw 15, 15, 1
        vmulosw 16, 16, 1
        vmulosw 17, 17, 1
        vsubudm 10, 10, 14
        vsubudm 11, 11, 15
        vsubudm 12, 12, 16
        vsubudm 13, 13, 17
        vmrgew 2, 10, 11
        vmrgew 3, 12, 13
        vmr 10, 22
        vmr 11, 23
        vmr 12, 24
        vmr 13, 25
        vmulosw 14, 10, 0
        vmulosw 15, 11, 0
        vmulosw 16, 12, 0
        vmulosw 17, 13, 0
        vmulosw 14, 14, 1
        vmulosw 15, 15, 1
        vmulosw 16, 16, 1
        vmulosw 17, 17, 1
        vsubudm 10, 10, 14
        vsubudm 11, 11, 15
        vsubudm 12, 12, 16
        vsubudm 13, 13, 17
        vmrgew 4, 10, 11
        vmrgew 5, 12, 13
        stxvd2x 34, 0, 3
        stxvd2x 35, 8, 3
        stxvd2x 36, 9, 3
        stxvd2x 37, 10, 3
        addi 3, 3, 64
        addi 4, 4, 64
        addi 5, 5, 64
        bdnz mld_pointwise_acc_l7_ppc64le_loop
        li 10, 32
        li 11, 48
        li 12, 64
        lxvd2x 52, 10, 1
        lxvd2x 53, 11, 1
        lxvd2x 54, 12, 1
        li 10, 80
        li 11, 96
        li 12, 112
        lxvd2x 55, 10, 1
        lxvd2x 56, 11, 1
        lxvd2x 57, 12, 1
        mtlr 0
        addi 1, 1, 128
        blr

MLD_ASM_FN_SIZE(pointwise_acc_l7_ppc64le_asm)

#endif /* MLD_SYS_PPC64LE_POWER8_VECTOR && MLD_ARITH_BACKEND_PPC64LE_DEFAULT && \
          !MLD_CONFIG_MULTILEVEL_NO_SHARED && \
          (MLD_CONFIG_MULTILEVEL_WITH_SHARED || MLDSA_L == 7) */

#if defined(__ELF__)
.section .note.GNU-stack,"",%progbits
#endif
