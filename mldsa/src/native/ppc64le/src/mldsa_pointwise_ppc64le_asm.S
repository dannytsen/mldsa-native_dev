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
  Name: pointwise_ppc64le_asm
  Description: ppc64le64 pointwise montgomery muplification
  Signature: void mld_pointwise_ppc64le_asm(int32_t *a, const int32_t *b, const int32_t *qdata)
  ABI:
    Architecture: powerpc64le
    CallingConvention: ELFv2
    Features: [POWER8_VECTOR]
    r3:
      type: buffer
      size_bytes: 1024
      permissions: read/write
      c_parameter: int32_t *a
      description: Input/output polynomial (256 x int32_t)
    r4:
      type: buffer
      size_bytes: 1024
      permissions: read-only
      c_parameter: const int32_t *b
      description: input polynomial (256 x int32_t)
    r5:
      type: buffer
      size_bytes: 2064
      permissions: read-only
      c_parameter: const int32_t *qdata
      description: Precomputed constants (516 x int32_t)
*/

#include "../../../common.h"
#if defined(MLD_SYS_PPC64LE_POWER8_VECTOR) && \
    defined(MLD_ARITH_BACKEND_PPC64LE_DEFAULT) && \
    !defined(MLD_CONFIG_MULTILEVEL_NO_SHARED)

/*
 * WARNING: This file is auto-derived from the mldsa-native source file
 *   dev/ppc64le/src/mldsa_pointwise_ppc64le_asm.S using scripts/simpasm. Do not modify it directly.
 */

.text
.balign 4
.global MLD_ASM_NAMESPACE(pointwise_ppc64le_asm)
MLD_ASM_FN_SYMBOL(pointwise_ppc64le_asm)

        lxvd2x 33, 0, 5
        li 10, 16
        lxvd2x 32, 10, 5
        li 8, 16
        mtctr 8
        li 10, 16
        li 11, 32
        li 12, 48

mld_pointwise_ppc64le_loop:
        lxvd2x 34, 0, 3
        lxvd2x 35, 10, 3
        lxvd2x 36, 11, 3
        lxvd2x 37, 12, 3
        lxvd2x 38, 0, 4
        lxvd2x 39, 10, 4
        lxvd2x 40, 11, 4
        lxvd2x 41, 12, 4
        vmulesw 10, 2, 6
        vmulosw 11, 2, 6
        vmulesw 12, 3, 7
        vmulosw 13, 3, 7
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
        vmulesw 10, 4, 8
        vmulosw 11, 4, 8
        vmulesw 12, 5, 9
        vmulosw 13, 5, 9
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
        stxvd2x 35, 10, 3
        stxvd2x 36, 11, 3
        stxvd2x 37, 12, 3
        addi 3, 3, 64
        addi 4, 4, 64
        bdnz mld_pointwise_ppc64le_loop
        blr

MLD_ASM_FN_SIZE(pointwise_ppc64le_asm)

#endif /* MLD_SYS_PPC64LE_POWER8_VECTOR && MLD_ARITH_BACKEND_PPC64LE_DEFAULT && \
          !MLD_CONFIG_MULTILEVEL_NO_SHARED */

#if defined(__ELF__)
.section .note.GNU-stack,"",%progbits
#endif
