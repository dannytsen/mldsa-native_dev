(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* ML-DSA inverse number-theoretic transform for PPC64LE.                   *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/base.ml";;

(**** print_literal_from_elf "ppc64le/mldsa/mldsa_intt_ppc64le_asm.o";; ****)

let mldsa_intt_mc = define_assert_from_elf
  "mldsa_intt_mc" "ppc64le/mldsa/mldsa_intt_ppc64le_asm.o"
(*** BYTECODE START ***)
`[(word 0):(32)word]`;;
(*** BYTECODE END ***)

(* ========================================================================= *)
(* Subroutine Correctness and Safety Theorems                                *)
(* ========================================================================= *)

let MLDSA_INTT_SUBROUTINE_CORRECT = prove(
  `!r qdata x pc stackpointer returnaddress.
      aligned 32 r /\ aligned 32 qdata /\
      nonoverlapping (word pc, LENGTH mldsa_intt_mc) (r, 1024) /\
      nonoverlapping (word pc, LENGTH mldsa_intt_mc) (qdata, 2064) /\
      nonoverlapping (r, 1024) (qdata, 2064) /\
      nonoverlapping (stackpointer, 352) (r, 1024)
      ==> ensures ppc64
        (\s. bytes_loaded s (word pc) mldsa_intt_mc /\
             read_pc s = word pc /\
             PPC64_ELFv2_STACK_PRECONDITION stackpointer returnaddress s /\
             C_ARGUMENTS [r; qdata] s /\
             (!i. i < 256 ==> abs(ival(x i)) <= &8380416) /\
             (!i. i < 256 ==> read_mem32 (word_add r (word(4 * i))) s = x i))
        (\s. PPC64_ELFv2_STACK_POSTCONDITION stackpointer returnaddress s /\
             (!i. i < 256 ==>
                 let yi = read_mem32 (word_add r (word(4 * i))) s in
                 (ival yi == mldsa_inverse_ntt (ival o x) i) (mod &8380417) /\
                 abs(ival yi) <= &8380416))
        (MAYCHANGE_REGS_PERMITTED_BY_ABI ,,
         MAYCHANGE_MEM (r, 1024) ,,
         MAYCHANGE_MEM (word_sub stackpointer (word 352), 352))`,
  CHEAT_TAC);;

let MLDSA_INTT_SUBROUTINE_SAFE = prove(
  `!r qdata pc stackpointer returnaddress.
      aligned 32 r /\ aligned 32 qdata /\
      nonoverlapping (word pc, LENGTH mldsa_intt_mc) (r, 1024) /\
      nonoverlapping (word pc, LENGTH mldsa_intt_mc) (qdata, 2064) /\
      nonoverlapping (r, 1024) (qdata, 2064) /\
      nonoverlapping (stackpointer, 352) (r, 1024)
      ==> ensures_safe ppc64
        (\s. bytes_loaded s (word pc) mldsa_intt_mc /\
             read_pc s = word pc /\
             PPC64_ELFv2_STACK_PRECONDITION stackpointer returnaddress s /\
             C_ARGUMENTS [r; qdata] s)
        [r, 1024; qdata, 2064; word_sub stackpointer (word 352), 352]`,
  CHEAT_TAC);;
