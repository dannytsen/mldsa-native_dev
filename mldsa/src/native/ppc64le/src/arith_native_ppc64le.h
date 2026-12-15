/*
 * Copyright (c) The mlkem-native project authors
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */
#ifndef MLD_NATIVE_PPC64LE_SRC_ARITH_NATIVE_PPC64LE_H
#define MLD_NATIVE_PPC64LE_SRC_ARITH_NATIVE_PPC64LE_H
#include "../../../common.h"
#include "consts.h"

#define mld_ntt_ppc64le_asm MLD_NAMESPACE(ntt_ppc64le_asm)
void mld_ntt_ppc64le_asm(int32_t *r, const int32_t *qdata)
/* This must be kept in sync with the HOL-Light specification
 * in proofs/hol_light/ppc64le/proofs/mldsa_ntt_ppc64le_asm.ml */
__contract__(
  requires(memory_no_alias(r, sizeof(int32_t) * MLDSA_N))
  /* check-magic: 8380417 == MLDSA_Q */
  requires(array_abs_bound(r, 0, MLDSA_N, 8380417))
  requires(qdata == mld_ppc_ntt_qdata)
  assigns(memory_slice(r, sizeof(int32_t) * MLDSA_N))
  /* check-magic: off */
  ensures(array_abs_bound(r, 0, MLDSA_N, 42035262))
  /* check-magic: on */
);

#define mld_invntt_ppc64le_asm MLD_NAMESPACE(invntt_ppc64le_asm)
void mld_invntt_ppc64le_asm(int32_t *r, const int32_t *qdata)
/* This must be kept in sync with the HOL-Light specification
 * in proofs/hol_light/ppc64le/proofs/mldsa_intt_ppc64le_asm.ml */
__contract__(
  requires(memory_no_alias(r, sizeof(int32_t) * MLDSA_N))
  requires(array_abs_bound(r, 0, MLDSA_N, 8380417))
  requires(qdata == mld_ppc_intt_qdata)
  assigns(memory_slice(r, sizeof(int32_t) * MLDSA_N))
  /* check-magic: off */
  ensures(array_abs_bound(r, 0, MLDSA_N, 6285313))
  /* check-magic: on */
);

#define mld_pointwise_ppc64le_asm MLD_NAMESPACE(pointwise_ppc64le_asm)
void mld_pointwise_ppc64le_asm(int32_t *a, const int32_t *b,
                               const int32_t *qdata)
/* This must be kept in sync with the HOL-Light specification
 * in proofs/hol_light/ppc64le/proofs/mldsa_pointwise_ppc64le_asm.ml */
__contract__(
  requires(memory_no_alias(a, sizeof(int32_t) * MLDSA_N))
  requires(memory_no_alias(b, sizeof(int32_t) * MLDSA_N))
  /* Input bound MLD_NTT_BOUND = 9 * MLD_FQMUL_BOUND, the guaranteed bound of
   * any forward NTT implementation. Hardcoded here to keep this header free
   * of poly.h. */
  /* check-magic: 94279698 == 9 * ((5 * MLDSA_Q + 3) / 4) */
  requires(array_abs_bound(a, 0, MLDSA_N, 94279698))
  requires(array_abs_bound(b, 0, MLDSA_N, 94279698))
  requires(qdata == mld_ppc_ntt_qdata)
  assigns(memory_slice(a, sizeof(int32_t) * MLDSA_N))
  ensures(array_abs_bound(a, 0, MLDSA_N, 8380417))
);

#define mld_pointwise_acc_l4_ppc64le_asm \
  MLD_NAMESPACE(pointwise_acc_l4_ppc64le_asm)
void mld_pointwise_acc_l4_ppc64le_asm(int32_t c[MLDSA_N],
                                      const int32_t a[4][MLDSA_N],
                                      const int32_t b[4][MLDSA_N],
                                      const int32_t *qdata)
/* This must be kept in sync with the HOL-Light specification
 * in proofs/hol_light/ppc64le/proofs/mldsa_pointwise_acc_l4_ppc64le_asm.ml */
__contract__(
  requires(memory_no_alias(c, sizeof(int32_t) * MLDSA_N))
  requires(memory_no_alias(a, sizeof(int32_t) * 4 * MLDSA_N))
  requires(memory_no_alias(b, sizeof(int32_t) * 4 * MLDSA_N))
  requires(forall(l0, 0, 4, array_abs_bound(a[l0], 0, MLDSA_N, 8380417)))
  /* check-magic: 94279698 == 9 * ((5 * MLDSA_Q + 3) / 4) */
  requires(forall(l1, 0, 4, array_abs_bound(b[l1], 0, MLDSA_N, 94279698)))
  requires(qdata == mld_ppc_ntt_qdata)
  assigns(memory_slice(c, sizeof(int32_t) * MLDSA_N))
  ensures(array_abs_bound(c, 0, MLDSA_N, 8380417))
);

#define mld_pointwise_acc_l5_ppc64le_asm \
  MLD_NAMESPACE(pointwise_acc_l5_ppc64le_asm)
void mld_pointwise_acc_l5_ppc64le_asm(int32_t c[MLDSA_N],
                                      const int32_t a[5][MLDSA_N],
                                      const int32_t b[5][MLDSA_N],
                                      const int32_t *qdata)
/* This must be kept in sync with the HOL-Light specification
 * in proofs/hol_light/ppc64le/proofs/mldsa_pointwise_acc_l5_ppc64le_asm.ml */
__contract__(
  requires(memory_no_alias(c, sizeof(int32_t) * MLDSA_N))
  requires(memory_no_alias(a, sizeof(int32_t) * 5 * MLDSA_N))
  requires(memory_no_alias(b, sizeof(int32_t) * 5 * MLDSA_N))
  requires(forall(l0, 0, 5, array_abs_bound(a[l0], 0, MLDSA_N, 8380417)))
  /* check-magic: 94279698 == 9 * ((5 * MLDSA_Q + 3) / 4) */
  requires(forall(l1, 0, 5, array_abs_bound(b[l1], 0, MLDSA_N, 94279698)))
  requires(qdata == mld_ppc_ntt_qdata)
  assigns(memory_slice(c, sizeof(int32_t) * MLDSA_N))
  ensures(array_abs_bound(c, 0, MLDSA_N, 8380417))
);

#define mld_pointwise_acc_l7_ppc64le_asm \
  MLD_NAMESPACE(pointwise_acc_l7_ppc64le_asm)
void mld_pointwise_acc_l7_ppc64le_asm(int32_t c[MLDSA_N],
                                      const int32_t a[7][MLDSA_N],
                                      const int32_t b[7][MLDSA_N],
                                      const int32_t *qdata)
/* This must be kept in sync with the HOL-Light specification
 * in proofs/hol_light/ppc64le/proofs/mldsa_pointwise_acc_l7_ppc64le_asm.ml */
__contract__(
  requires(memory_no_alias(c, sizeof(int32_t) * MLDSA_N))
  requires(memory_no_alias(a, sizeof(int32_t) * 7 * MLDSA_N))
  requires(memory_no_alias(b, sizeof(int32_t) * 7 * MLDSA_N))
  requires(forall(l0, 0, 7, array_abs_bound(a[l0], 0, MLDSA_N, 8380417)))
  /* check-magic: 94279698 == 9 * ((5 * MLDSA_Q + 3) / 4) */
  requires(forall(l1, 0, 7, array_abs_bound(b[l1], 0, MLDSA_N, 94279698)))
  requires(qdata == mld_ppc_ntt_qdata)
  assigns(memory_slice(c, sizeof(int32_t) * MLDSA_N))
  ensures(array_abs_bound(c, 0, MLDSA_N, 8380417))
);

#endif /* !MLD_NATIVE_PPC64LE_SRC_ARITH_NATIVE_PPC64LE_H */
