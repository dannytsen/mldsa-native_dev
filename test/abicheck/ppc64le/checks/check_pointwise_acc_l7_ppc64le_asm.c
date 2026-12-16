/*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */

/*
 * WARNING: This file is auto-generated from scripts/autogen
 *          in the mldsa-native repository.
 *          Do not modify it directly.
 */

#include <stdio.h>

#include "../abicheck_ppc64le.h"
#include "../checks_ppc64le_all.h"

#if defined(MLD_SYS_PPC64LE) && defined(MLD_SYS_PPC64LE_POWER8_VECTOR)

#include "../../../notrandombytes/notrandombytes.h"

typedef struct ppc64le_register_state reg_state;

void mld_pointwise_acc_l7_ppc64le_asm(int32_t *c, const int32_t a[7][256],
                                      const int32_t b[7][256],
                                      const int32_t *qdata);

int check_pointwise_acc_l7_ppc64le_asm(void)
{
  int test_iter;
  reg_state input_state, output_state;
  int violations;
  MLD_ALIGN uint8_t buf_r3[1024]; /* output polynomial (256 x int32_t) */
  MLD_ALIGN uint8_t
      buf_r4[7168]; /* Input polynomial vector a (7 x 256 x int32_t) */
  MLD_ALIGN uint8_t
      buf_r5[7168]; /* Input polynomial vector b (7 x 256 x int32_t) */
  MLD_ALIGN uint8_t buf_r6[2064]; /* Precomputed constants (516 x int32_t) */

  if (!mld_sys_check_capability(MLD_SYS_CAP_PPC64LE_POWER8_VECTOR))
  {
    fprintf(stderr,
            "ABI check pointwise_acc_l7_ppc64le_asm: host lacks AltiVec/VSX "
            "and POWER8 vector extensions (Power ISA 2.07), skipping\n");
    return MLD_ABICHECK_SKIPPED;
  }

  for (test_iter = 0; test_iter < MLD_ABICHECK_NUM_TESTS; test_iter++)
  {
    /* Initialize random register state */
    init_ppc64le_register_state(&input_state);

    randombytes(buf_r3, 1024);
    randombytes(buf_r4, 7168);
    randombytes(buf_r5, 7168);
    randombytes(buf_r6, 2064);

    /* Set up register state for function arguments */
    input_state.gpr_arg[0] = (uint64_t)buf_r3;
    input_state.gpr_arg[1] = (uint64_t)buf_r4;
    input_state.gpr_arg[2] = (uint64_t)buf_r5;
    input_state.gpr_arg[3] = (uint64_t)buf_r6;

    /* Call function through ABI test stub */
    call_stub_ppc64le(&input_state, &output_state,
                      (void (*)(void))mld_pointwise_acc_l7_ppc64le_asm);

    /* Check ABI compliance */
    violations = check_ppc64le_elfv2_compliance(&input_state, &output_state,
                                                MLD_ABICHECK_VERBOSE);
    if (violations > 0)
    {
      fprintf(stderr,
              "ABI test FAILED for pointwise_acc_l7_ppc64le_asm (iteration "
              "%d): %d violations\n",
              test_iter + 1, violations);
      return MLD_ABICHECK_FAILED;
    }
  }

  return MLD_ABICHECK_PASSED;
}

#endif /* MLD_SYS_PPC64LE && MLD_SYS_PPC64LE_POWER8_VECTOR */
