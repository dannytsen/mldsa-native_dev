(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* ML-DSA Pointwise Montgomery Multiplication for PPC64LE.                  *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/base.ml";;

(**** print_literal_from_elf "ppc64le/mldsa/mldsa_pointwise_ppc64le_asm.o";; ****)

let mldsa_pointwise_mc = define_assert_from_elf
  "mldsa_pointwise_mc" "ppc64le/mldsa/mldsa_pointwise_ppc64le_asm.o"
(*** BYTECODE START ***)
`[(word 0):(32)word]`;;
(*** BYTECODE END ***)

(* ========================================================================= *)
(* Subroutine Correctness and Safety Theorems                                *)
(* ========================================================================= *)

let MLDSA_POINTWISE_SUBROUTINE_CORRECT = prove(
  `!c a b x y pc stackpointer returnaddress.
      aligned 32 c /\ aligned 32 a /\ aligned 32 b /\
      nonoverlapping (word pc, LENGTH mldsa_pointwise_mc) (c, 1024) /\
      nonoverlapping (word pc, LENGTH mldsa_pointwise_mc) (a, 1024) /\
      nonoverlapping (word pc, LENGTH mldsa_pointwise_mc) (b, 1024)
      ==> ensures ppc64
        (\s. bytes_loaded s (word pc) mldsa_pointwise_mc /\
             read_pc s = word pc /\
             PPC64_ELFv2_STACK_PRECONDITION stackpointer returnaddress s /\
             C_ARGUMENTS [c; a; b] s /\
             (!i. i < 256 ==> read_mem32 (word_add a (word(4 * i))) s = x i) /\
             (!i. i < 256 ==> read_mem32 (word_add b (word(4 * i))) s = y i))
        (\s. PPC64_ELFv2_STACK_POSTCONDITION stackpointer returnaddress s /\
             (!i. i < 256 ==>
                 let zi = read_mem32 (word_add c (word(4 * i))) s in
                 (ival zi == (ival(x i) * ival(y i) * inv(&2 pow 32))) (mod &8380417)))
        (MAYCHANGE_REGS_PERMITTED_BY_ABI ,,
         MAYCHANGE_MEM (c, 1024))`,
  CHEAT_TAC);;

let MLDSA_POINTWISE_SUBROUTINE_SAFE = prove(
  `!c a b pc stackpointer returnaddress.
      aligned 32 c /\ aligned 32 a /\ aligned 32 b /\
      nonoverlapping (word pc, LENGTH mldsa_pointwise_mc) (c, 1024)
      ==> ensures_safe ppc64
        (\s. bytes_loaded s (word pc) mldsa_pointwise_mc /\
             read_pc s = word pc /\
             PPC64_ELFv2_STACK_PRECONDITION stackpointer returnaddress s /\
             C_ARGUMENTS [c; a; b] s)
        [c, 1024; a, 1024; b, 1024]`,
  CHEAT_TAC);;
