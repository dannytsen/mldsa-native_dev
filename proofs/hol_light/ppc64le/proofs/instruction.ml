(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* PowerPC64 (little-endian, ELFv2) state and instruction semantics.         *)
(* ========================================================================= *)

(* This backend follows the structure of the s2n-bignum RISC-V backend: the
   machine state is a record, and each instruction is a relation on states
   built from `:=` (component assignment) and `,,` (sequencing).

   Modelled state: PC, the counter register CTR, the link register LR,
   the 32 general-purpose registers, the 64 VSX registers (VS32..VS63 are the
   AltiVec registers v0..v31), memory and the ghost event list.  The
   condition register, XER and the floating-point status registers are not
   modelled: none of the supported instructions reads or writes them.

   Only the instructions that occur in the mldsa-native ppc64le assembly are
   modelled.  Vector loads and stores use `lxvd2x`/`stxvd2x` semantics for a
   little-endian target: doubleword 0 of the register (its most significant
   half) is the doubleword at the lower effective address.

   `blr` sets PC to LR exactly (as `ret` does in the ARM model); hardware
   ignores the two low bits of LR, which makes no difference for the aligned
   return addresses of real callers. *)

new_type_abbrev
 ("ppc_uarch_event",`:64 address_uarch_event`);;

let ppcstate_INDUCT,ppcstate_RECURSION,ppcstate_COMPONENTS =
  define_auto_record_type
   "ppcstate =
     { PC: int64;                       // program counter
       CTR: int64;                      // count register
       LR: int64;                       // link register
       gprs: 5 word -> int64;           // r0..r31
       vsregs: 6 word -> int128;        // vs0..vs63
       memory: 64 word -> byte;         // memory
       events: ppc_uarch_event list     // observable events
     }";;

loadt "common/code_loading.ml";;

(* ------------------------------------------------------------------------- *)
(* Tweak for aligned_bytes_loaded s (word pc) (APPEND program data).         *)
(* ------------------------------------------------------------------------- *)

let ALIGNED_BYTES_LOADED_APPEND_CLAUSE = prove
 (`aligned_bytes_loaded s (word pc) (APPEND prog data) /\
   read PC s = pcin /\
   rest <=>
   aligned_bytes_loaded s (word pc) prog /\
   read PC s = pcin /\
   bytes_loaded s (word(pc + LENGTH prog)) data /\
   rest`,
  REWRITE_TAC[aligned_bytes_loaded_append_alt; GSYM WORD_ADD; CONJ_ACI]);;

(* ------------------------------------------------------------------------- *)
(* Register views.                                                           *)
(* ------------------------------------------------------------------------- *)

let GPR = define
 `GPR n = gprs :> element (word n)`;;

let VSREG = define
 `VSREG n = vsregs :> element (word n)`;;

add_component_alias_thms
 (map (fun n -> let tm = mk_comb(`GPR`,mk_small_numeral n) in
                (GEN_REWRITE_CONV I [GPR] THENC NUM_REDUCE_CONV) tm)
      (0--31));;

add_component_alias_thms
 (map (fun n -> let tm = mk_comb(`VSREG`,mk_small_numeral n) in
                (GEN_REWRITE_CONV I [VSREG] THENC NUM_REDUCE_CONV) tm)
      (0--63));;

let R0 = define `R0 = GPR 0`
and R1 = define `R1 = GPR 1`
and R2 = define `R2 = GPR 2`
and R3 = define `R3 = GPR 3`
and R4 = define `R4 = GPR 4`
and R5 = define `R5 = GPR 5`
and R6 = define `R6 = GPR 6`
and R7 = define `R7 = GPR 7`
and R8 = define `R8 = GPR 8`
and R9 = define `R9 = GPR 9`
and R10 = define `R10 = GPR 10`
and R11 = define `R11 = GPR 11`
and R12 = define `R12 = GPR 12`
and R13 = define `R13 = GPR 13`
and R14 = define `R14 = GPR 14`
and R15 = define `R15 = GPR 15`
and R16 = define `R16 = GPR 16`
and R17 = define `R17 = GPR 17`
and R18 = define `R18 = GPR 18`
and R19 = define `R19 = GPR 19`
and R20 = define `R20 = GPR 20`
and R21 = define `R21 = GPR 21`
and R22 = define `R22 = GPR 22`
and R23 = define `R23 = GPR 23`
and R24 = define `R24 = GPR 24`
and R25 = define `R25 = GPR 25`
and R26 = define `R26 = GPR 26`
and R27 = define `R27 = GPR 27`
and R28 = define `R28 = GPR 28`
and R29 = define `R29 = GPR 29`
and R30 = define `R30 = GPR 30`
and R31 = define `R31 = GPR 31`;;

let VS0 = define `VS0 = VSREG 0`
and VS1 = define `VS1 = VSREG 1`
and VS2 = define `VS2 = VSREG 2`
and VS3 = define `VS3 = VSREG 3`
and VS4 = define `VS4 = VSREG 4`
and VS5 = define `VS5 = VSREG 5`
and VS6 = define `VS6 = VSREG 6`
and VS7 = define `VS7 = VSREG 7`
and VS8 = define `VS8 = VSREG 8`
and VS9 = define `VS9 = VSREG 9`
and VS10 = define `VS10 = VSREG 10`
and VS11 = define `VS11 = VSREG 11`
and VS12 = define `VS12 = VSREG 12`
and VS13 = define `VS13 = VSREG 13`
and VS14 = define `VS14 = VSREG 14`
and VS15 = define `VS15 = VSREG 15`
and VS16 = define `VS16 = VSREG 16`
and VS17 = define `VS17 = VSREG 17`
and VS18 = define `VS18 = VSREG 18`
and VS19 = define `VS19 = VSREG 19`
and VS20 = define `VS20 = VSREG 20`
and VS21 = define `VS21 = VSREG 21`
and VS22 = define `VS22 = VSREG 22`
and VS23 = define `VS23 = VSREG 23`
and VS24 = define `VS24 = VSREG 24`
and VS25 = define `VS25 = VSREG 25`
and VS26 = define `VS26 = VSREG 26`
and VS27 = define `VS27 = VSREG 27`
and VS28 = define `VS28 = VSREG 28`
and VS29 = define `VS29 = VSREG 29`
and VS30 = define `VS30 = VSREG 30`
and VS31 = define `VS31 = VSREG 31`
and VS32 = define `VS32 = VSREG 32`
and VS33 = define `VS33 = VSREG 33`
and VS34 = define `VS34 = VSREG 34`
and VS35 = define `VS35 = VSREG 35`
and VS36 = define `VS36 = VSREG 36`
and VS37 = define `VS37 = VSREG 37`
and VS38 = define `VS38 = VSREG 38`
and VS39 = define `VS39 = VSREG 39`
and VS40 = define `VS40 = VSREG 40`
and VS41 = define `VS41 = VSREG 41`
and VS42 = define `VS42 = VSREG 42`
and VS43 = define `VS43 = VSREG 43`
and VS44 = define `VS44 = VSREG 44`
and VS45 = define `VS45 = VSREG 45`
and VS46 = define `VS46 = VSREG 46`
and VS47 = define `VS47 = VSREG 47`
and VS48 = define `VS48 = VSREG 48`
and VS49 = define `VS49 = VSREG 49`
and VS50 = define `VS50 = VSREG 50`
and VS51 = define `VS51 = VSREG 51`
and VS52 = define `VS52 = VSREG 52`
and VS53 = define `VS53 = VSREG 53`
and VS54 = define `VS54 = VSREG 54`
and VS55 = define `VS55 = VSREG 55`
and VS56 = define `VS56 = VSREG 56`
and VS57 = define `VS57 = VSREG 57`
and VS58 = define `VS58 = VSREG 58`
and VS59 = define `VS59 = VSREG 59`
and VS60 = define `VS60 = VSREG 60`
and VS61 = define `VS61 = VSREG 61`
and VS62 = define `VS62 = VSREG 62`
and VS63 = define `VS63 = VSREG 63`;;

add_component_alias_thms
 [R0; R1; R2; R3; R4; R5; R6; R7; R8; R9; R10; R11; R12; R13; R14; R15; R16; R17; R18; R19; R20; R21; R22; R23; R24; R25; R26; R27; R28; R29; R30; R31];;

add_component_alias_thms
 [VS0; VS1; VS2; VS3; VS4; VS5; VS6; VS7; VS8; VS9; VS10; VS11; VS12; VS13; VS14; VS15; VS16; VS17; VS18; VS19; VS20; VS21; VS22; VS23; VS24; VS25; VS26; VS27; VS28; VS29; VS30; VS31; VS32; VS33; VS34; VS35; VS36; VS37; VS38; VS39; VS40; VS41; VS42; VS43; VS44; VS45; VS46; VS47; VS48; VS49; VS50; VS51; VS52; VS53; VS54; VS55; VS56; VS57; VS58; VS59; VS60; VS61; VS62; VS63];;

(* In the base-register slot of addi/lxvd2x/lvx/ld/std, register 0 reads as
   the constant zero. *)

let ZEROREG = define
 `ZEROREG:(ppcstate,int64)component = rvalue (word 0)`;;

let PPC_ZERO_REGISTER = prove
 (`ZEROREG = rvalue (word 0)`,
  REWRITE_TAC[ZEROREG]);;

(* Map instruction register fields to components. *)

let ppc_gpr = define
 `ppc_gpr (n:5 word) =
    if n = word 0 then R0 else
    if n = word 1 then R1 else
    if n = word 2 then R2 else
    if n = word 3 then R3 else
    if n = word 4 then R4 else
    if n = word 5 then R5 else
    if n = word 6 then R6 else
    if n = word 7 then R7 else
    if n = word 8 then R8 else
    if n = word 9 then R9 else
    if n = word 10 then R10 else
    if n = word 11 then R11 else
    if n = word 12 then R12 else
    if n = word 13 then R13 else
    if n = word 14 then R14 else
    if n = word 15 then R15 else
    if n = word 16 then R16 else
    if n = word 17 then R17 else
    if n = word 18 then R18 else
    if n = word 19 then R19 else
    if n = word 20 then R20 else
    if n = word 21 then R21 else
    if n = word 22 then R22 else
    if n = word 23 then R23 else
    if n = word 24 then R24 else
    if n = word 25 then R25 else
    if n = word 26 then R26 else
    if n = word 27 then R27 else
    if n = word 28 then R28 else
    if n = word 29 then R29 else
    if n = word 30 then R30 else
    R31`;;

let ppc_gprz = define
 `ppc_gprz (n:5 word) = if n = word 0 then ZEROREG else ppc_gpr n`;;

let ppc_vsr = define
 `ppc_vsr (n:6 word) =
    if n = word 0 then VS0 else
    if n = word 1 then VS1 else
    if n = word 2 then VS2 else
    if n = word 3 then VS3 else
    if n = word 4 then VS4 else
    if n = word 5 then VS5 else
    if n = word 6 then VS6 else
    if n = word 7 then VS7 else
    if n = word 8 then VS8 else
    if n = word 9 then VS9 else
    if n = word 10 then VS10 else
    if n = word 11 then VS11 else
    if n = word 12 then VS12 else
    if n = word 13 then VS13 else
    if n = word 14 then VS14 else
    if n = word 15 then VS15 else
    if n = word 16 then VS16 else
    if n = word 17 then VS17 else
    if n = word 18 then VS18 else
    if n = word 19 then VS19 else
    if n = word 20 then VS20 else
    if n = word 21 then VS21 else
    if n = word 22 then VS22 else
    if n = word 23 then VS23 else
    if n = word 24 then VS24 else
    if n = word 25 then VS25 else
    if n = word 26 then VS26 else
    if n = word 27 then VS27 else
    if n = word 28 then VS28 else
    if n = word 29 then VS29 else
    if n = word 30 then VS30 else
    if n = word 31 then VS31 else
    if n = word 32 then VS32 else
    if n = word 33 then VS33 else
    if n = word 34 then VS34 else
    if n = word 35 then VS35 else
    if n = word 36 then VS36 else
    if n = word 37 then VS37 else
    if n = word 38 then VS38 else
    if n = word 39 then VS39 else
    if n = word 40 then VS40 else
    if n = word 41 then VS41 else
    if n = word 42 then VS42 else
    if n = word 43 then VS43 else
    if n = word 44 then VS44 else
    if n = word 45 then VS45 else
    if n = word 46 then VS46 else
    if n = word 47 then VS47 else
    if n = word 48 then VS48 else
    if n = word 49 then VS49 else
    if n = word 50 then VS50 else
    if n = word 51 then VS51 else
    if n = word 52 then VS52 else
    if n = word 53 then VS53 else
    if n = word 54 then VS54 else
    if n = word 55 then VS55 else
    if n = word 56 then VS56 else
    if n = word 57 then VS57 else
    if n = word 58 then VS58 else
    if n = word 59 then VS59 else
    if n = word 60 then VS60 else
    if n = word 61 then VS61 else
    if n = word 62 then VS62 else
    VS63`;;

(* AltiVec register vN is VSX register 32 + N. *)

let ppc_vr = define
 `ppc_vr (n:5 word) = ppc_vsr (word_join (word 1:1 word) n:6 word)`;;

(* ------------------------------------------------------------------------- *)
(* Lane helpers (little-endian lane numbering of the 128-bit value).         *)
(* ------------------------------------------------------------------------- *)

let lane32 = new_definition
  `lane32 (v:int128) (i:num) : int32 = word_subword v (32 * i, 32)`;;

let pack32 = new_definition
  `pack32 (w0:int32) (w1:int32) (w2:int32) (w3:int32) : int128 =
     word_join (word_join w3 w2 : int64) (word_join w1 w0 : int64)`;;

let dword64 = new_definition
  `dword64 (v:int128) (i:num) : int64 = word_subword v (64 * i, 64)`;;

let pack64 = new_definition
  `pack64 (d0:int64) (d1:int64) : int128 = word_join d1 d0`;;

(* ------------------------------------------------------------------------- *)
(* Auxiliary definitions.                                                    *)
(* ------------------------------------------------------------------------- *)

(* Instruction semantics run after fetch has advanced PC by four bytes. *)

let ppc_instruction_pc = new_definition
 `ppc_instruction_pc s = word_sub (read PC s) (word 4)`;;

let ppc_branch_target = new_definition
 `ppc_branch_target (imm:int64) s : int64 =
    word_add (ppc_instruction_pc s) imm`;;

(* Effective address of an indexed or displacement access.  For the indexed
   forms RA is the (optional) index and RB the base in all our uses, so the
   sum is formed as base + index; this keeps addresses in the `a + offset`
   shape that the non-overlap reasoning expects.  Addition commutes, so the
   architectural value is unchanged. *)

let ppc_ea = new_definition
 `ppc_ea (ra:(ppcstate,int64)component) (rb:(ppcstate,int64)component) s :
    int64 =
    word_add (read rb s) (read ra s)`;;

let ppc_ea_d = new_definition
 `ppc_ea_d (ra:(ppcstate,int64)component) (imm:int64) s : int64 =
    word_add (read ra s) imm`;;

let ppc_event_load = new_definition
 `ppc_event_load (addr:int64) sz s =
    events := CONS (EventLoad (addr,sz)) (read events s)`;;

let ppc_event_store = new_definition
 `ppc_event_store (addr:int64) sz s =
    events := CONS (EventStore (addr,sz)) (read events s)`;;

let ppc_event_jump = new_definition
 `ppc_event_jump (src:int64) (dst:int64) taken s =
    events := CONS (EventJump (src,dst,taken)) (read events s)`;;

(* ------------------------------------------------------------------------- *)
(* Instruction semantics.                                                    *)
(* ------------------------------------------------------------------------- *)

let ppc_ADDI = define
 `ppc_ADDI rt ra (imm:int64) =
    \s:ppcstate.
        let d:int64 = word_add (read ra s) imm in
        (rt := d) s`;;

let ppc_ORI = define
 `ppc_ORI ra rs (imm:int64) =
    \s:ppcstate.
        let d:int64 = word_or (read rs s) imm in
        (ra := d) s`;;

let ppc_OR = define
 `ppc_OR ra rs rb =
    \s:ppcstate.
        let d:int64 = word_or (read rs s) (read rb s) in
        (ra := d) s`;;

let ppc_MFLR = define
 `ppc_MFLR rt = \s:ppcstate. (rt := read LR s) s`;;

let ppc_MTLR = define
 `ppc_MTLR rs = \s:ppcstate. (LR := read rs s) s`;;

let ppc_MTCTR = define
 `ppc_MTCTR rs = \s:ppcstate. (CTR := read rs s) s`;;

let ppc_LD = define
 `ppc_LD rt ra (imm:int64) =
    \s:ppcstate.
        let addr = ppc_ea_d ra imm s in
        (rt := read (memory :> bytes64 addr) s ,,
         ppc_event_load addr 8 s) s`;;

let ppc_STD = define
 `ppc_STD rs ra (imm:int64) =
    \s:ppcstate.
        let addr = ppc_ea_d ra imm s in
        ((memory :> bytes64 addr) := read rs s ,,
         ppc_event_store addr 8 s) s`;;

let ppc_STDU = define
 `ppc_STDU rs ra (imm:int64) =
    \s:ppcstate.
        let addr = ppc_ea_d ra imm s in
        ((memory :> bytes64 addr) := read rs s ,,
         ra := addr ,,
         ppc_event_store addr 8 s) s`;;

let ppc_LVX = define
 `ppc_LVX vt ra rb =
    \s:ppcstate.
        let addr:int64 =
          word_and (ppc_ea ra rb s) (word_not (word 15)) in
        (vt := read (memory :> bytes128 addr) s ,,
         ppc_event_load addr 16 s) s`;;

let ppc_LXVDX = define
 `ppc_LXVDX vt ra rb =
    \s:ppcstate.
        let addr = ppc_ea ra rb s in
        let m:int128 = read (memory :> bytes128 addr) s in
        (vt := pack64 (dword64 m 1) (dword64 m 0) ,,
         ppc_event_load addr 16 s) s`;;

let ppc_STXVDX = define
 `ppc_STXVDX vs ra rb =
    \s:ppcstate.
        let addr = ppc_ea ra rb s
        and v = read vs s in
        ((memory :> bytes128 addr) := pack64 (dword64 v 1) (dword64 v 0) ,,
         ppc_event_store addr 16 s) s`;;

let ppc_VOR = define
 `ppc_VOR vd va vb =
    \s:ppcstate.
        let d:int128 = word_or (read va s) (read vb s) in
        (vd := d) s`;;

let ppc_VADDUWM = define
 `ppc_VADDUWM vd va vb =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        (vd := pack32 (word_add (lane32 a 0) (lane32 b 0))
                      (word_add (lane32 a 1) (lane32 b 1))
                      (word_add (lane32 a 2) (lane32 b 2))
                      (word_add (lane32 a 3) (lane32 b 3))) s`;;

let ppc_VSUBUWM = define
 `ppc_VSUBUWM vd va vb =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        (vd := pack32 (word_sub (lane32 a 0) (lane32 b 0))
                      (word_sub (lane32 a 1) (lane32 b 1))
                      (word_sub (lane32 a 2) (lane32 b 2))
                      (word_sub (lane32 a 3) (lane32 b 3))) s`;;

let ppc_VADDUDM = define
 `ppc_VADDUDM vd va vb =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        (vd := pack64 (word_add (dword64 a 0) (dword64 b 0))
                      (word_add (dword64 a 1) (dword64 b 1))) s`;;

let ppc_VSUBUDM = define
 `ppc_VSUBUDM vd va vb =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        (vd := pack64 (word_sub (dword64 a 0) (dword64 b 0))
                      (word_sub (dword64 a 1) (dword64 b 1))) s`;;

let ppc_VMULESW = define
 `ppc_VMULESW vd va vb =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        (vd := pack64
           (word_mul (word_sx (lane32 a 1):int64) (word_sx (lane32 b 1)))
           (word_mul (word_sx (lane32 a 3):int64) (word_sx (lane32 b 3)))) s`;;

let ppc_VMULOSW = define
 `ppc_VMULOSW vd va vb =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        (vd := pack64
           (word_mul (word_sx (lane32 a 0):int64) (word_sx (lane32 b 0)))
           (word_mul (word_sx (lane32 a 2):int64) (word_sx (lane32 b 2)))) s`;;

let ppc_VMRGEW = define
 `ppc_VMRGEW vd va vb =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        (vd := pack32 (lane32 b 1) (lane32 a 1)
                      (lane32 b 3) (lane32 a 3)) s`;;

let ppc_VMRGOW = define
 `ppc_VMRGOW vd va vb =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        (vd := pack32 (lane32 b 0) (lane32 a 0)
                      (lane32 b 2) (lane32 a 2)) s`;;

let ppc_XXPERMDI = define
 `ppc_XXPERMDI vd va vb (dm:2 word) =
    \s:ppcstate.
        let a = read va s and b = read vb s in
        let d0 = if bit 0 dm then dword64 b 0 else dword64 b 1
        and d1 = if bit 1 dm then dword64 a 0 else dword64 a 1 in
        (vd := pack64 d0 d1) s`;;

(* Branch instructions.  PC has already been advanced by four. *)

let ppc_BDNZ = define
 `ppc_BDNZ (imm:int64) =
    \s:ppcstate.
        let src = ppc_instruction_pc s
        and ctr:int64 = word_sub (read CTR s) (word 1) in
        let taken = ~(ctr = word 0) in
        let dst = if taken then ppc_branch_target imm s else read PC s in
        (CTR := ctr ,,
         PC := dst ,,
         ppc_event_jump src dst taken s) s`;;

let ppc_BLR = define
 `ppc_BLR =
    \s:ppcstate.
        let src = ppc_instruction_pc s
        and dst = read LR s in
        (PC := dst ,,
         ppc_event_jump src dst T s) s`;;
