(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* Pointwise multiplication of polynomials in NTT domain for ML-DSA.         *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/ppc64le_utils.ml";;

(*** print_literal_from_elf "ppc64le/mldsa/mldsa_pointwise_ppc64le_asm.o";;
 ***)

let mldsa_pointwise_mc = define_assert_from_elf
  "mldsa_pointwise_mc" "ppc64le/mldsa/mldsa_pointwise_ppc64le_asm.o"
(*** BYTECODE START ***)
[
  0x7c202e99;  (* PPC_LXVDX VS33 R0 R5 *)
  0x39400010;  (* PPC_ADDI R10 R0 (word 0x0010) *)
  0x7c0a2e99;  (* PPC_LXVDX VS32 R10 R5 *)
  0x39000010;  (* PPC_ADDI R8 R0 (word 0x0010) *)
  0x7d0903a6;  (* PPC_MTCTR R8 *)
  0x39400010;  (* PPC_ADDI R10 R0 (word 0x0010) *)
  0x39600020;  (* PPC_ADDI R11 R0 (word 0x0020) *)
  0x39800030;  (* PPC_ADDI R12 R0 (word 0x0030) *)
  0x7c401e99;  (* PPC_LXVDX VS34 R0 R3 *)
  0x7c6a1e99;  (* PPC_LXVDX VS35 R10 R3 *)
  0x7c8b1e99;  (* PPC_LXVDX VS36 R11 R3 *)
  0x7cac1e99;  (* PPC_LXVDX VS37 R12 R3 *)
  0x7cc02699;  (* PPC_LXVDX VS38 R0 R4 *)
  0x7cea2699;  (* PPC_LXVDX VS39 R10 R4 *)
  0x7d0b2699;  (* PPC_LXVDX VS40 R11 R4 *)
  0x7d2c2699;  (* PPC_LXVDX VS41 R12 R4 *)
  0x11423388;  (* PPC_VMULESW VS42 VS34 VS38 *)
  0x11623188;  (* PPC_VMULOSW VS43 VS34 VS38 *)
  0x11833b88;  (* PPC_VMULESW VS44 VS35 VS39 *)
  0x11a33988;  (* PPC_VMULOSW VS45 VS35 VS39 *)
  0x11ca0188;  (* PPC_VMULOSW VS46 VS42 VS32 *)
  0x11eb0188;  (* PPC_VMULOSW VS47 VS43 VS32 *)
  0x120c0188;  (* PPC_VMULOSW VS48 VS44 VS32 *)
  0x122d0188;  (* PPC_VMULOSW VS49 VS45 VS32 *)
  0x11ce0988;  (* PPC_VMULOSW VS46 VS46 VS33 *)
  0x11ef0988;  (* PPC_VMULOSW VS47 VS47 VS33 *)
  0x12100988;  (* PPC_VMULOSW VS48 VS48 VS33 *)
  0x12310988;  (* PPC_VMULOSW VS49 VS49 VS33 *)
  0x114a74c0;  (* PPC_VSUBUDM VS42 VS42 VS46 *)
  0x116b7cc0;  (* PPC_VSUBUDM VS43 VS43 VS47 *)
  0x118c84c0;  (* PPC_VSUBUDM VS44 VS44 VS48 *)
  0x11ad8cc0;  (* PPC_VSUBUDM VS45 VS45 VS49 *)
  0x104a5f8c;  (* PPC_VMRGEW VS34 VS42 VS43 *)
  0x106c6f8c;  (* PPC_VMRGEW VS35 VS44 VS45 *)
  0x11444388;  (* PPC_VMULESW VS42 VS36 VS40 *)
  0x11644188;  (* PPC_VMULOSW VS43 VS36 VS40 *)
  0x11854b88;  (* PPC_VMULESW VS44 VS37 VS41 *)
  0x11a54988;  (* PPC_VMULOSW VS45 VS37 VS41 *)
  0x11ca0188;  (* PPC_VMULOSW VS46 VS42 VS32 *)
  0x11eb0188;  (* PPC_VMULOSW VS47 VS43 VS32 *)
  0x120c0188;  (* PPC_VMULOSW VS48 VS44 VS32 *)
  0x122d0188;  (* PPC_VMULOSW VS49 VS45 VS32 *)
  0x11ce0988;  (* PPC_VMULOSW VS46 VS46 VS33 *)
  0x11ef0988;  (* PPC_VMULOSW VS47 VS47 VS33 *)
  0x12100988;  (* PPC_VMULOSW VS48 VS48 VS33 *)
  0x12310988;  (* PPC_VMULOSW VS49 VS49 VS33 *)
  0x114a74c0;  (* PPC_VSUBUDM VS42 VS42 VS46 *)
  0x116b7cc0;  (* PPC_VSUBUDM VS43 VS43 VS47 *)
  0x118c84c0;  (* PPC_VSUBUDM VS44 VS44 VS48 *)
  0x11ad8cc0;  (* PPC_VSUBUDM VS45 VS45 VS49 *)
  0x108a5f8c;  (* PPC_VMRGEW VS36 VS42 VS43 *)
  0x10ac6f8c;  (* PPC_VMRGEW VS37 VS44 VS45 *)
  0x7c401f99;  (* PPC_STXVDX VS34 R0 R3 *)
  0x7c6a1f99;  (* PPC_STXVDX VS35 R10 R3 *)
  0x7c8b1f99;  (* PPC_STXVDX VS36 R11 R3 *)
  0x7cac1f99;  (* PPC_STXVDX VS37 R12 R3 *)
  0x38630040;  (* PPC_ADDI R3 R3 (word 0x0040) *)
  0x38840040;  (* PPC_ADDI R4 R4 (word 0x0040) *)
  0x4200ff38;  (* PPC_BDNZ (word 0xff38) *)
  0x4e800020  (* PPC_BLR *)
];;
(*** BYTECODE END ***)

let MLDSA_POINTWISE_EXEC = PPC_MK_EXEC_RULE mldsa_pointwise_mc;;

(* ========================================================================= *)
(* Correctness proof                                                         *)
(* ========================================================================= *)

let MLDSA_POINTWISE_CORRECT = prove
 (`!a b qdata x y pc.
    nonoverlapping (word pc, LENGTH mldsa_pointwise_mc) (a, 1024) /\
    nonoverlapping (a, 1024) (b, 1024) /\
    nonoverlapping (a, 1024) (qdata, 32)
    ==> ensures ppc
          (\s. aligned_bytes_loaded s (word pc) mldsa_pointwise_mc /\
               read PC s = word pc /\
               C_ARGUMENTS [a; b; qdata] s /\
               (!i. i < 4 ==>
                 read(memory :> bytes32(word_add qdata (word(4 * i)))) s =
                 word 8380417) /\
               (!i. i < 4 ==>
                 read(memory :> bytes32(word_add qdata (word(16 + 4 * i)))) s =
                 word 58728449) /\
               (!i. i < 256 ==> abs(ival(x i)) <= &94279697) /\
               (!i. i < 256 ==> abs(ival(y i)) <= &94279697) /\
               (!i. i < 256 ==>
                 read(memory :> bytes32(word_add a (word(4 * i)))) s = x i) /\
               (!i. i < 256 ==>
                 read(memory :> bytes32(word_add b (word(4 * i)))) s = y i))
          (\s. read PC s = word(pc + 0xEC) /\
               (!i. i < 256 ==>
                 let zi = read(memory :> bytes32(word_add a (word(4 * i)))) s in
                 (ival zi == mldsa_pointwise (ival o x) (ival o y) i)
                   (mod &8380417) /\
                 abs(ival zi) <= &8380416))
          (MAYCHANGE_REGS_PERMITTED_BY_ABI ,,
           MAYCHANGE [memory :> bytes(a, 1024)])`,

  (* Setup *)
  MAP_EVERY X_GEN_TAC
    [`a:int64`; `b:int64`; `qdata:int64`;
     `x:num->int32`; `y:num->int32`; `pc:num`] THEN
  REWRITE_TAC[MAYCHANGE_REGS_PERMITTED_BY_ABI; C_ARGUMENTS;
              NONOVERLAPPING_CLAUSES; ALL;
              fst MLDSA_POINTWISE_EXEC] THEN
  DISCH_THEN(REPEAT_TCL CONJUNCTS_THEN ASSUME_TAC) THEN
  GLOBALIZE_PRECONDITION_TAC THEN
  CONV_TAC(RATOR_CONV(LAND_CONV(ONCE_DEPTH_CONV EXPAND_CASES_CONV))) THEN
  CONV_TAC NUM_REDUCE_CONV THEN
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[MODIFIABLE_GPRS; MODIFIABLE_VSRS] THEN

  (* Initialize and merge memory *)
  ENSURES_INIT_TAC "s0" THEN
  MEMORY_128_FROM_32_TAC "a" 0 64 THEN
  ASM_REWRITE_TAC[WORD_ADD_0] THEN CONV_TAC WORD_REDUCE_CONV THEN
  STRIP_TAC THEN
  MEMORY_128_FROM_32_TAC "b" 0 64 THEN
  ASM_REWRITE_TAC[WORD_ADD_0] THEN CONV_TAC WORD_REDUCE_CONV THEN
  STRIP_TAC THEN
  MEMORY_128_FROM_32_TAC "qdata" 0 2 THEN
  ASM_REWRITE_TAC[WORD_ADD_0] THEN CONV_TAC WORD_REDUCE_CONV THEN
  STRIP_TAC THEN
  DISCARD_MATCHING_ASSUMPTIONS [`read (memory :> bytes32 a) s = x`] THEN

  (* Simulate all 824 instructions (the 16-iteration loop is unrolled) *)
  (let step = PPC_STEPS_TAC MLDSA_POINTWISE_EXEC
   and simplify = PPC_SIMD_SIMPLIFY_TAC[] in
   MAP_EVERY (fun n -> step [n] THEN simplify) (1--824)) THEN
  ENSURES_FINAL_STATE_TAC THEN ASM_REWRITE_TAC[] THEN

  (* Split bytes128 -> bytes32 for output memory *)
  REPEAT(FIRST_X_ASSUM(STRIP_ASSUME_TAC o
    CONV_RULE (SIMD_SIMPLIFY_CONV []) o
    CONV_RULE(READ_MEMORY_SPLIT_CONV 2) o
    check (can (term_match [] `read qqq s:int128 = xxx`) o concl))) THEN

  (* Expand output cases, substitute, simplify subwords *)
  CONV_TAC(TOP_DEPTH_CONV EXPAND_CASES_CONV) THEN
  CONV_TAC(DEPTH_CONV NUM_MULT_CONV THENC DEPTH_CONV NUM_ADD_CONV) THEN
  REWRITE_TAC[WORD_ADD_0] THEN
  ASM_REWRITE_TAC[WORD_ADD_0] THEN ASM_REWRITE_TAC[] THEN
  CONV_TAC(TOP_DEPTH_CONV let_CONV) THEN

  (* Rewrite to the standard montred, then use the per-lane lemma *)
  REWRITE_TAC[MONTRED64; ARM_MLDSA_MONTRED_EQ] THEN
  SUBGOAL_THEN
   `!i. i < 256 ==>
     abs(ival((x:num->int32) i)) <= &94279697 /\
     abs(ival((y:num->int32) i)) <= &94279697`
   ASSUME_TAC THENL [ASM_MESON_TAC[]; ALL_TAC] THEN
  SUBGOAL_THEN
   `!i. i < 256 ==>
     (ival (mldsa_pointwise_montred
             (word_mul (word_sx ((x:num->int32) i):int64)
                       (word_sx ((y:num->int32) i):int64))) ==
      mldsa_pointwise (ival o x) (ival o y) i) (mod &8380417) /\
     abs (ival (mldsa_pointwise_montred
             (word_mul (word_sx (x i):int64) (word_sx (y i):int64))))
       <= &8380416`
   MP_TAC THENL
   [REPEAT STRIP_TAC THEN
    MP_TAC(SPECL [`x:num->int32`; `y:num->int32`; `i:num`]
                 PPC_POINTWISE_LANE) THEN
    ASM_SIMP_TAC[];
    ALL_TAC] THEN
  CONV_TAC(ONCE_DEPTH_CONV EXPAND_CASES_CONV) THEN
  CONV_TAC NUM_REDUCE_CONV THEN
  STRIP_TAC THEN ASM_REWRITE_TAC[]);;

(* ========================================================================= *)
(* Subroutine form                                                           *)
(* ========================================================================= *)

let MLDSA_POINTWISE_SUBROUTINE_CORRECT = prove
 (`!a b qdata x y pc returnaddress.
    nonoverlapping (word pc, LENGTH mldsa_pointwise_mc) (a, 1024) /\
    nonoverlapping (a, 1024) (b, 1024) /\
    nonoverlapping (a, 1024) (qdata, 32)
    ==> ensures ppc
          (\s. aligned_bytes_loaded s (word pc) mldsa_pointwise_mc /\
               read PC s = word pc /\
               read LR s = returnaddress /\
               C_ARGUMENTS [a; b; qdata] s /\
               (!i. i < 4 ==>
                 read(memory :> bytes32(word_add qdata (word(4 * i)))) s =
                 word 8380417) /\
               (!i. i < 4 ==>
                 read(memory :> bytes32(word_add qdata (word(16 + 4 * i)))) s =
                 word 58728449) /\
               (!i. i < 256 ==> abs(ival(x i)) <= &94279697) /\
               (!i. i < 256 ==> abs(ival(y i)) <= &94279697) /\
               (!i. i < 256 ==>
                 read(memory :> bytes32(word_add a (word(4 * i)))) s = x i) /\
               (!i. i < 256 ==>
                 read(memory :> bytes32(word_add b (word(4 * i)))) s = y i))
          (\s. read PC s = returnaddress /\
               (!i. i < 256 ==>
                 let zi = read(memory :> bytes32(word_add a (word(4 * i)))) s in
                 (ival zi == mldsa_pointwise (ival o x) (ival o y) i)
                   (mod &8380417) /\
                 abs(ival zi) <= &8380416))
          (MAYCHANGE_REGS_PERMITTED_BY_ABI ,,
           MAYCHANGE [memory :> bytes(a, 1024)])`,
  REWRITE_TAC[fst MLDSA_POINTWISE_EXEC] THEN
  PPC_ADD_RETURN_NOSTACK_TAC MLDSA_POINTWISE_EXEC
    (REWRITE_RULE[fst MLDSA_POINTWISE_EXEC] MLDSA_POINTWISE_CORRECT));;

(* ========================================================================= *)
(* Constant-time and memory safety proof.                                    *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/consttime.ml";;
needs "mldsa_native/ppc64le/proofs/subroutine_signatures.ml";;

let full_spec,public_vars = mk_safety_spec
    ~keep_maychanges:false
    (assoc "mldsa_pointwise" subroutine_signatures)
    MLDSA_POINTWISE_SUBROUTINE_CORRECT
    MLDSA_POINTWISE_EXEC;;

let MLDSA_POINTWISE_SUBROUTINE_SAFE = time prove
 (full_spec,
  PROVE_SAFETY_SPEC_TAC ~public_vars:public_vars MLDSA_POINTWISE_EXEC);;
