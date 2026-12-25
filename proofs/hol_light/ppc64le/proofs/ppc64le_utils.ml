(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* Shared helpers for the ppc64le ML-DSA proofs.                             *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/base.ml";;
needs "mldsa_native/common/mldsa_specs.ml";;

(* Merge 4 x bytes32 reads into bytes128 reads *)
let MEMORY_128_FROM_32_TAC =
  let a_tm = `a:int64` and n_tm = `n:num` and i64_ty = `:int64`
  and pat = `read (memory :> bytes128(word_add a (word n))) s0` in
  fun v boff n ->
    let pat' = subst[mk_var(v,i64_ty),a_tm] pat in
    let f i =
      let itm = mk_small_numeral(boff + 16*i) in
      READ_MEMORY_MERGE_CONV 2 (subst[itm,n_tm] pat') in
    MP_TAC(end_itlist CONJ (map f (0--(n-1))));;

(* Simplify the SIMD cruft in a freshly derived 128-bit register fact. *)
let PPC_SIMD_SIMPLIFY_TAC unfold_defs =
  let simdable = can (term_match [] `read X (s:ppcstate):int128 = whatever`) in
  TRY(FIRST_X_ASSUM
   (ASSUME_TAC o
    CONV_RULE(RAND_CONV (SIMD_SIMPLIFY_CONV unfold_defs)) o
    check (simdable o concl)));;

(* ------------------------------------------------------------------------- *)
(* Pointwise Montgomery multiplication arithmetic.                           *)
(* ------------------------------------------------------------------------- *)

(* Low 32 bits of a 64-bit product of sign-extended words is the 32-bit
   product; this avoids bit-blasting a 64-bit multiplication. *)
let SX_MUL_LOW32 = prove
  (`!(a:int32) (b:int32).
      word_subword (word_mul (word_sx a :int64) (word_sx b :int64)) (0,32)
        : int32 = word_mul a b`,
   REPEAT GEN_TAC THEN
   REWRITE_TAC[WORD_BLAST `word_subword (x:int64) (0,32):int32 = word_zx x`] THEN
   SIMP_TAC[WORD_ZX_MUL; DIMINDEX_32; DIMINDEX_64; ARITH] THEN
   REWRITE_TAC[WORD_BLAST `word_zx(word_sx (a:int32):int64):int32 = a`]);;

(* The Montgomery reduction as the VMULOSW/VSUBUDM sequence computes it
   (64-bit multiplies of sign-extended 32-bit values) equals the shared
   32-bit-multiply formulation. *)
let PPC_MONTRED_EQ_ARM = prove
  (`!(p:int64).
      word_subword
        (word_sub p
          (word_mul (word_sx (word_subword
                       (word_mul (word_sx (word_subword p (0,32):int32) :int64)
                                 (word_sx (word 58728449:int32) :int64))
                       (0,32):int32) :int64)
                    (word_sx (word 8380417:int32) :int64)))
        (32,32) : int32 =
      arm_mldsa_pointwise_montred p`,
   GEN_TAC THEN REWRITE_TAC[arm_mldsa_pointwise_montred; SX_MUL_LOW32]);;

let MONTRED64 =
  CONV_RULE (DEPTH_CONV WORD_RED_CONV) (SPEC_ALL PPC_MONTRED_EQ_ARM);;

(* One lane of the pointwise product: the reduction is congruent to the
   product times the Montgomery inverse and is bounded by q. *)
let PPC_POINTWISE_LANE = prove
  (`!(x:num->int32) (y:num->int32) i.
      abs(ival (x i)) <= &94279697 /\ abs(ival (y i)) <= &94279697
      ==> (ival (mldsa_pointwise_montred
                  (word_mul (word_sx (x i):int64) (word_sx (y i):int64))) ==
           mldsa_pointwise (ival o x) (ival o y) i) (mod &8380417) /\
          abs(ival (mldsa_pointwise_montred
                  (word_mul (word_sx (x i):int64) (word_sx (y i):int64))))
            <= &8380416`,
   REPEAT GEN_TAC THEN STRIP_TAC THEN
   REWRITE_TAC[mldsa_pointwise; o_THM] THEN
   MP_TAC(ISPECL [`(x:num->int32) i`; `(y:num->int32) i`]
          IVAL_WORD_MUL_SX32_64) THEN
   ASM_REWRITE_TAC[] THEN DISCH_TAC THEN
   SUBGOAL_THEN
     `--(&8888661266411809:int) <=
        ival(word_mul (word_sx ((x:num->int32) i):int64)
                      (word_sx ((y:num->int32) i):int64)) /\
      ival(word_mul (word_sx ((x:num->int32) i):int64)
                    (word_sx ((y:num->int32) i):int64)) <= &8888661266411809`
     STRIP_ASSUME_TAC THENL
   [ASM_REWRITE_TAC[GSYM INT_ABS_BOUNDS; INT_ABS_MUL] THEN
    MATCH_MP_TAC INT_LE_TRANS THEN EXISTS_TAC `&94279697 * &94279697:int` THEN
    CONJ_TAC THENL
    [MATCH_MP_TAC INT_LE_MUL2 THEN ASM_REWRITE_TAC[INT_ABS_POS];
     CONV_TAC INT_REDUCE_CONV];
    ALL_TAC] THEN
   MP_TAC(SPECL
     [`word_mul (word_sx ((x:num->int32) i):int64)
                (word_sx ((y:num->int32) i):int64)`;
      `ival((x:num->int32) i) * ival((y:num->int32) i)`;
      `--(&8888661266411809:int)`;
      `&8888661266411809:int`]
     CONGBOUND_MLDSA_POINTWISE_MONTRED) THEN
   ASM_REWRITE_TAC[INTEGER_RULE `(a:int == a) (mod n)`] THEN
   ANTS_TAC THENL [CONV_TAC INT_REDUCE_CONV; ALL_TAC] THEN
   CONV_TAC(DEPTH_CONV DIMINDEX_CONV) THEN
   CONV_TAC NUM_REDUCE_CONV THEN CONV_TAC INT_REDUCE_CONV THEN
   STRIP_TAC THEN CONJ_TAC THENL
   [SUBGOAL_THEN
      `ival((x:num->int32) i) * ival((y:num->int32) i) *
       &(inverse_mod 8380417 4294967296):int =
       &(inverse_mod 8380417 4294967296) * ival(x i) * ival(y i)`
      SUBST1_TAC THENL [INT_ARITH_TAC; ALL_TAC] THEN
    ASM_REWRITE_TAC[INT_CONG_RREM];
    ASM_INT_ARITH_TAC]);;
