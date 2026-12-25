(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* ML-DSA Pointwise Accumulation (L=4) for PPC64LE.                         *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/ppc64le_utils.ml";;

(**** print_literal_from_elf "ppc64le/mldsa/mldsa_pointwise_acc_l4_ppc64le_asm.o";; ****)

let mldsa_pointwise_acc_l4_mc = define_assert_from_elf
  "mldsa_pointwise_acc_l4_mc" "ppc64le/mldsa/mldsa_pointwise_acc_l4_ppc64le_asm.o"
(*** BYTECODE START ***)
[
  0xf821ff81;  (* PPC_STDU R1 R1 (word 0xff80) *)
  0x7c0802a6;  (* PPC_MFLR R0 *)
  0x39400020;  (* PPC_ADDI R10 R0 (word 0x0020) *)
  0x39600030;  (* PPC_ADDI R11 R0 (word 0x0030) *)
  0x39800040;  (* PPC_ADDI R12 R0 (word 0x0040) *)
  0x7e8a0f99;  (* PPC_STXVDX VS52 R10 R1 *)
  0x7eab0f99;  (* PPC_STXVDX VS53 R11 R1 *)
  0x7ecc0f99;  (* PPC_STXVDX VS54 R12 R1 *)
  0x39400050;  (* PPC_ADDI R10 R0 (word 0x0050) *)
  0x39600060;  (* PPC_ADDI R11 R0 (word 0x0060) *)
  0x39800070;  (* PPC_ADDI R12 R0 (word 0x0070) *)
  0x7eea0f99;  (* PPC_STXVDX VS55 R10 R1 *)
  0x7f0b0f99;  (* PPC_STXVDX VS56 R11 R1 *)
  0x7f2c0f99;  (* PPC_STXVDX VS57 R12 R1 *)
  0x7c203699;  (* PPC_LXVDX VS33 R0 R6 *)
  0x39400010;  (* PPC_ADDI R10 R0 (word 0x0010) *)
  0x7c0a3699;  (* PPC_LXVDX VS32 R10 R6 *)
  0x38e00010;  (* PPC_ADDI R7 R0 (word 0x0010) *)
  0x7ce903a6;  (* PPC_MTCTR R7 *)
  0x39000010;  (* PPC_ADDI R8 R0 (word 0x0010) *)
  0x39200020;  (* PPC_ADDI R9 R0 (word 0x0020) *)
  0x39400030;  (* PPC_ADDI R10 R0 (word 0x0030) *)
  0x38e40000;  (* PPC_ADDI R7 R4 (word 0x0000) *)
  0x39650000;  (* PPC_ADDI R11 R5 (word 0x0000) *)
  0x7c403e99;  (* PPC_LXVDX VS34 R0 R7 *)
  0x7c683e99;  (* PPC_LXVDX VS35 R8 R7 *)
  0x7c893e99;  (* PPC_LXVDX VS36 R9 R7 *)
  0x7caa3e99;  (* PPC_LXVDX VS37 R10 R7 *)
  0x7cc05e99;  (* PPC_LXVDX VS38 R0 R11 *)
  0x7ce85e99;  (* PPC_LXVDX VS39 R8 R11 *)
  0x7d095e99;  (* PPC_LXVDX VS40 R9 R11 *)
  0x7d2a5e99;  (* PPC_LXVDX VS41 R10 R11 *)
  0x12423388;  (* PPC_VMULESW VS50 VS34 VS38 *)
  0x12623188;  (* PPC_VMULOSW VS51 VS34 VS38 *)
  0x12833b88;  (* PPC_VMULESW VS52 VS35 VS39 *)
  0x12a33988;  (* PPC_VMULOSW VS53 VS35 VS39 *)
  0x12c44388;  (* PPC_VMULESW VS54 VS36 VS40 *)
  0x12e44188;  (* PPC_VMULOSW VS55 VS36 VS40 *)
  0x13054b88;  (* PPC_VMULESW VS56 VS37 VS41 *)
  0x13254988;  (* PPC_VMULOSW VS57 VS37 VS41 *)
  0x38e40400;  (* PPC_ADDI R7 R4 (word 0x0400) *)
  0x39650400;  (* PPC_ADDI R11 R5 (word 0x0400) *)
  0x7c403e99;  (* PPC_LXVDX VS34 R0 R7 *)
  0x7c683e99;  (* PPC_LXVDX VS35 R8 R7 *)
  0x7c893e99;  (* PPC_LXVDX VS36 R9 R7 *)
  0x7caa3e99;  (* PPC_LXVDX VS37 R10 R7 *)
  0x7cc05e99;  (* PPC_LXVDX VS38 R0 R11 *)
  0x7ce85e99;  (* PPC_LXVDX VS39 R8 R11 *)
  0x7d095e99;  (* PPC_LXVDX VS40 R9 R11 *)
  0x7d2a5e99;  (* PPC_LXVDX VS41 R10 R11 *)
  0x11423388;  (* PPC_VMULESW VS42 VS34 VS38 *)
  0x11623188;  (* PPC_VMULOSW VS43 VS34 VS38 *)
  0x11833b88;  (* PPC_VMULESW VS44 VS35 VS39 *)
  0x11a33988;  (* PPC_VMULOSW VS45 VS35 VS39 *)
  0x11c44388;  (* PPC_VMULESW VS46 VS36 VS40 *)
  0x11e44188;  (* PPC_VMULOSW VS47 VS36 VS40 *)
  0x12054b88;  (* PPC_VMULESW VS48 VS37 VS41 *)
  0x12254988;  (* PPC_VMULOSW VS49 VS37 VS41 *)
  0x124a90c0;  (* PPC_VADDUDM VS50 VS42 VS50 *)
  0x126b98c0;  (* PPC_VADDUDM VS51 VS43 VS51 *)
  0x128ca0c0;  (* PPC_VADDUDM VS52 VS44 VS52 *)
  0x12ada8c0;  (* PPC_VADDUDM VS53 VS45 VS53 *)
  0x12ceb0c0;  (* PPC_VADDUDM VS54 VS46 VS54 *)
  0x12efb8c0;  (* PPC_VADDUDM VS55 VS47 VS55 *)
  0x1310c0c0;  (* PPC_VADDUDM VS56 VS48 VS56 *)
  0x1331c8c0;  (* PPC_VADDUDM VS57 VS49 VS57 *)
  0x38e40800;  (* PPC_ADDI R7 R4 (word 0x0800) *)
  0x39650800;  (* PPC_ADDI R11 R5 (word 0x0800) *)
  0x7c403e99;  (* PPC_LXVDX VS34 R0 R7 *)
  0x7c683e99;  (* PPC_LXVDX VS35 R8 R7 *)
  0x7c893e99;  (* PPC_LXVDX VS36 R9 R7 *)
  0x7caa3e99;  (* PPC_LXVDX VS37 R10 R7 *)
  0x7cc05e99;  (* PPC_LXVDX VS38 R0 R11 *)
  0x7ce85e99;  (* PPC_LXVDX VS39 R8 R11 *)
  0x7d095e99;  (* PPC_LXVDX VS40 R9 R11 *)
  0x7d2a5e99;  (* PPC_LXVDX VS41 R10 R11 *)
  0x11423388;  (* PPC_VMULESW VS42 VS34 VS38 *)
  0x11623188;  (* PPC_VMULOSW VS43 VS34 VS38 *)
  0x11833b88;  (* PPC_VMULESW VS44 VS35 VS39 *)
  0x11a33988;  (* PPC_VMULOSW VS45 VS35 VS39 *)
  0x11c44388;  (* PPC_VMULESW VS46 VS36 VS40 *)
  0x11e44188;  (* PPC_VMULOSW VS47 VS36 VS40 *)
  0x12054b88;  (* PPC_VMULESW VS48 VS37 VS41 *)
  0x12254988;  (* PPC_VMULOSW VS49 VS37 VS41 *)
  0x124a90c0;  (* PPC_VADDUDM VS50 VS42 VS50 *)
  0x126b98c0;  (* PPC_VADDUDM VS51 VS43 VS51 *)
  0x128ca0c0;  (* PPC_VADDUDM VS52 VS44 VS52 *)
  0x12ada8c0;  (* PPC_VADDUDM VS53 VS45 VS53 *)
  0x12ceb0c0;  (* PPC_VADDUDM VS54 VS46 VS54 *)
  0x12efb8c0;  (* PPC_VADDUDM VS55 VS47 VS55 *)
  0x1310c0c0;  (* PPC_VADDUDM VS56 VS48 VS56 *)
  0x1331c8c0;  (* PPC_VADDUDM VS57 VS49 VS57 *)
  0x38e40c00;  (* PPC_ADDI R7 R4 (word 0x0c00) *)
  0x39650c00;  (* PPC_ADDI R11 R5 (word 0x0c00) *)
  0x7c403e99;  (* PPC_LXVDX VS34 R0 R7 *)
  0x7c683e99;  (* PPC_LXVDX VS35 R8 R7 *)
  0x7c893e99;  (* PPC_LXVDX VS36 R9 R7 *)
  0x7caa3e99;  (* PPC_LXVDX VS37 R10 R7 *)
  0x7cc05e99;  (* PPC_LXVDX VS38 R0 R11 *)
  0x7ce85e99;  (* PPC_LXVDX VS39 R8 R11 *)
  0x7d095e99;  (* PPC_LXVDX VS40 R9 R11 *)
  0x7d2a5e99;  (* PPC_LXVDX VS41 R10 R11 *)
  0x11423388;  (* PPC_VMULESW VS42 VS34 VS38 *)
  0x11623188;  (* PPC_VMULOSW VS43 VS34 VS38 *)
  0x11833b88;  (* PPC_VMULESW VS44 VS35 VS39 *)
  0x11a33988;  (* PPC_VMULOSW VS45 VS35 VS39 *)
  0x11c44388;  (* PPC_VMULESW VS46 VS36 VS40 *)
  0x11e44188;  (* PPC_VMULOSW VS47 VS36 VS40 *)
  0x12054b88;  (* PPC_VMULESW VS48 VS37 VS41 *)
  0x12254988;  (* PPC_VMULOSW VS49 VS37 VS41 *)
  0x124a90c0;  (* PPC_VADDUDM VS50 VS42 VS50 *)
  0x126b98c0;  (* PPC_VADDUDM VS51 VS43 VS51 *)
  0x128ca0c0;  (* PPC_VADDUDM VS52 VS44 VS52 *)
  0x12ada8c0;  (* PPC_VADDUDM VS53 VS45 VS53 *)
  0x12ceb0c0;  (* PPC_VADDUDM VS54 VS46 VS54 *)
  0x12efb8c0;  (* PPC_VADDUDM VS55 VS47 VS55 *)
  0x1310c0c0;  (* PPC_VADDUDM VS56 VS48 VS56 *)
  0x1331c8c0;  (* PPC_VADDUDM VS57 VS49 VS57 *)
  0x11529484;  (* PPC_VOR VS42 VS50 VS50 *)
  0x11739c84;  (* PPC_VOR VS43 VS51 VS51 *)
  0x1194a484;  (* PPC_VOR VS44 VS52 VS52 *)
  0x11b5ac84;  (* PPC_VOR VS45 VS53 VS53 *)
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
  0x1156b484;  (* PPC_VOR VS42 VS54 VS54 *)
  0x1177bc84;  (* PPC_VOR VS43 VS55 VS55 *)
  0x1198c484;  (* PPC_VOR VS44 VS56 VS56 *)
  0x11b9cc84;  (* PPC_VOR VS45 VS57 VS57 *)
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
  0x7c681f99;  (* PPC_STXVDX VS35 R8 R3 *)
  0x7c891f99;  (* PPC_STXVDX VS36 R9 R3 *)
  0x7caa1f99;  (* PPC_STXVDX VS37 R10 R3 *)
  0x38630040;  (* PPC_ADDI R3 R3 (word 0x0040) *)
  0x38840040;  (* PPC_ADDI R4 R4 (word 0x0040) *)
  0x38a50040;  (* PPC_ADDI R5 R5 (word 0x0040) *)
  0x4200fdd4;  (* PPC_BDNZ (word 0xfdd4) *)
  0x39400020;  (* PPC_ADDI R10 R0 (word 0x0020) *)
  0x39600030;  (* PPC_ADDI R11 R0 (word 0x0030) *)
  0x39800040;  (* PPC_ADDI R12 R0 (word 0x0040) *)
  0x7e8a0e99;  (* PPC_LXVDX VS52 R10 R1 *)
  0x7eab0e99;  (* PPC_LXVDX VS53 R11 R1 *)
  0x7ecc0e99;  (* PPC_LXVDX VS54 R12 R1 *)
  0x39400050;  (* PPC_ADDI R10 R0 (word 0x0050) *)
  0x39600060;  (* PPC_ADDI R11 R0 (word 0x0060) *)
  0x39800070;  (* PPC_ADDI R12 R0 (word 0x0070) *)
  0x7eea0e99;  (* PPC_LXVDX VS55 R10 R1 *)
  0x7f0b0e99;  (* PPC_LXVDX VS56 R11 R1 *)
  0x7f2c0e99;  (* PPC_LXVDX VS57 R12 R1 *)
  0x7c0803a6;  (* PPC_MTLR R0 *)
  0x38210080;  (* PPC_ADDI R1 R1 (word 0x0080) *)
  0x4e800020  (* PPC_BLR *)
];;
(*** BYTECODE END ***)

let MLDSA_POINTWISE_ACC_L4_EXEC = PPC_MK_EXEC_RULE mldsa_pointwise_acc_l4_mc;;

(* ========================================================================= *)
(* Subroutine correctness (statement only; proof pending)                    *)
(* ========================================================================= *)

let MLDSA_POINTWISE_ACC_L4_SUBROUTINE_CORRECT = prove
 (`!c a b qdata pc stackpointer returnaddress.
      aligned 32 c /\ aligned 32 a /\ aligned 32 b /\ aligned 32 qdata /\
      aligned 16 stackpointer /\
      ALLPAIRS nonoverlapping
       [(c,1024); (word_sub stackpointer (word 128),128)]
       [(word pc,LENGTH mldsa_pointwise_acc_l4_mc); (a,4096); (b,4096); (qdata,32)]
      ==> ensures ppc
           (\s. aligned_bytes_loaded s (word pc) mldsa_pointwise_acc_l4_mc /\
                read PC s = word pc /\
                read SP s = stackpointer /\
                read LR s = returnaddress /\
                C_ARGUMENTS [c; a; b; qdata] s /\
                (!i. i < 4 ==>
                  read(memory :> bytes32(word_add qdata (word(4 * i)))) s =
                  word 8380417) /\
                (!i. i < 4 ==>
                  read(memory :> bytes32(word_add qdata (word(16 + 4 * i)))) s =
                  word 58728449))
           (\s. read PC s = returnaddress)
           (MAYCHANGE_REGS_PERMITTED_BY_ABI ,,
            MAYCHANGE [memory :> bytes(c,1024);
                       memory :> bytes(word_sub stackpointer (word 128),128)])`,
  CHEAT_TAC);;

(* ========================================================================= *)
(* Constant-time and memory safety proof.                                    *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/consttime.ml";;
needs "mldsa_native/ppc64le/proofs/subroutine_signatures.ml";;

let full_spec,public_vars = mk_safety_spec
    ~keep_maychanges:false
    (assoc "mldsa_pointwise_acc_l4" subroutine_signatures)
    MLDSA_POINTWISE_ACC_L4_SUBROUTINE_CORRECT
    MLDSA_POINTWISE_ACC_L4_EXEC;;

(* TODO: replace CHEAT_TAC by
   PROVE_SAFETY_SPEC_TAC ~public_vars:public_vars MLDSA_POINTWISE_ACC_L4_EXEC *)
let MLDSA_POINTWISE_ACC_L4_SUBROUTINE_SAFE = prove
 (full_spec,
  CHEAT_TAC);;
