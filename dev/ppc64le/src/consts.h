/*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */

/*
 * WARNING: This file is auto-generated from scripts/autogen
 *          in the mldsa-native repository.
 *          Do not modify it directly.
 */

#ifndef MLD_NATIVE_PPC64LE_SRC_CONSTS_H
#define MLD_NATIVE_PPC64LE_SRC_CONSTS_H
#include "../../../common.h"
#define Q_OFFSET 0
#define QINV_OFFSET 16
#define FCONST_OFFSET 32
#define ZETA_NTT_OFFSET 32
#define ZETA_INTT_OFFSET 48

#ifndef __ASSEMBLER__
#define mld_ppc_ntt_qdata MLD_NAMESPACE(ppc_ntt_qdata)
MLD_INTERNAL_DATA_DECLARATION const int32_t mld_ppc_ntt_qdata[516];
#define mld_ppc_intt_qdata MLD_NAMESPACE(ppc_intt_qdata)
MLD_INTERNAL_DATA_DECLARATION const int32_t mld_ppc_intt_qdata[520];
#endif /* !__ASSEMBLER__ */

#endif /* !MLD_NATIVE_PPC64LE_SRC_CONSTS_H */
