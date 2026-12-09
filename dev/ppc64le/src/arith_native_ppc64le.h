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

#endif /* !MLD_NATIVE_PPC64LE_SRC_ARITH_NATIVE_PPC64LE_H */
