/*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */

/*
 * WARNING: This file is auto-generated from scripts/autogen
 *          in the mldsa-native repository.
 *          Do not modify it directly.
 */


#ifndef MLD_TEST_ABICHECK_CHECKS_PPC64LE_ALL_H
#define MLD_TEST_ABICHECK_CHECKS_PPC64LE_ALL_H

#include <stddef.h>
#include "../abicheck_common.h"

#if defined(MLD_SYS_PPC64LE)

#if defined(MLD_SYS_PPC64LE_POWER8_VECTOR)
int check_invntt_ppc64le_asm(void);
int check_ntt_ppc64le_asm(void);
int check_pointwise_acc_l4_ppc64le_asm(void);
int check_pointwise_acc_l5_ppc64le_asm(void);
int check_pointwise_acc_l7_ppc64le_asm(void);
int check_pointwise_ppc64le_asm(void);
#endif /* MLD_SYS_PPC64LE_POWER8_VECTOR */

static const abicheck_entry_t all_checks[] = {
#if defined(MLD_SYS_PPC64LE_POWER8_VECTOR)
    {"invntt_ppc64le_asm", check_invntt_ppc64le_asm},
    {"ntt_ppc64le_asm", check_ntt_ppc64le_asm},
    {"pointwise_acc_l4_ppc64le_asm", check_pointwise_acc_l4_ppc64le_asm},
    {"pointwise_acc_l5_ppc64le_asm", check_pointwise_acc_l5_ppc64le_asm},
    {"pointwise_acc_l7_ppc64le_asm", check_pointwise_acc_l7_ppc64le_asm},
    {"pointwise_ppc64le_asm", check_pointwise_ppc64le_asm},
#endif           /* MLD_SYS_PPC64LE_POWER8_VECTOR */
    {NULL, NULL} /* Sentinel */
};

#endif /* MLD_SYS_PPC64LE */

#endif /* !MLD_TEST_ABICHECK_CHECKS_PPC64LE_ALL_H */
