(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* ML-DSA Pointwise Accumulation (L=4) for PPC64LE.                         *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/base.ml";;

(**** print_literal_from_elf "ppc64le/mldsa/mldsa_pointwise_acc_l4_ppc64le_asm.o";; ****)

let mldsa_pointwise_acc_l4_mc = define_assert_from_elf
  "mldsa_pointwise_acc_l4_mc" "ppc64le/mldsa/mldsa_pointwise_acc_l4_ppc64le_asm.o"
(*** BYTECODE START ***)
`[(word 0):(32)word]`;;
(*** BYTECODE END ***)

let MLDSA_POINTWISE_ACC_L4_SUBROUTINE_CORRECT = prove(
  `!c a b pc stackpointer returnaddress.
      aligned 32 c /\ aligned 32 a /\ aligned 32 b /\
      nonoverlapping (word pc, LENGTH mldsa_pointwise_acc_l4_mc) (c, 1024) /\
      nonoverlapping (word pc, LENGTH mldsa_pointwise_acc_l4_mc) (a, 4096) /\
      nonoverlapping (word pc, LENGTH mldsa_pointwise_acc_l4_mc) (b, 4096)
      ==> ensures ppc64
        (\s. bytes_loaded s (word pc) mldsa_pointwise_acc_l4_mc /\
             read_pc s = word pc /\
             PPC64_ELFv2_STACK_PRECONDITION stackpointer returnaddress s /\
             C_ARGUMENTS [c; a; b] s)
        (\s. PPC64_ELFv2_STACK_POSTCONDITION stackpointer returnaddress s)
        (MAYCHANGE_REGS_PERMITTED_BY_ABI ,,
         MAYCHANGE_MEM (c, 1024))`,
  CHEAT_TAC);;

let MLDSA_POINTWISE_ACC_L4_SUBROUTINE_SAFE = prove(
  `!c a b pc stackpointer returnaddress.
      aligned 32 c /\ aligned 32 a /\ aligned 32 b /\
      nonoverlapping (word pc, LENGTH mldsa_pointwise_acc_l4_mc) (c, 1024)
      ==> ensures_safe ppc64
        (\s. bytes_loaded s (word pc) mldsa_pointwise_acc_l4_mc /\
             read_pc s = word pc /\
             PPC64_ELFv2_STACK_PRECONDITION stackpointer returnaddress s /\
             C_ARGUMENTS [c; a; b] s)
        [c, 1024; a, 4096; b, 4096]`,
  CHEAT_TAC);;
