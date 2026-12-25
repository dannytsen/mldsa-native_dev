(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* PowerPC64 instruction decoder, decode theorems and ELF loading.           *)
(* ========================================================================= *)

(* Bit numbering in the PowerPC manuals is big-endian (bit 0 is the most
   significant); the bitmatch patterns below list fields from the most
   significant bit down, so they read like the instruction diagrams. *)

let decode = new_definition
 `decode (w:int32) =
    bitmatch w:int32 with
    | [0b001110:6; rt:5; ra:5; imm:16] ->
        SOME (ppc_ADDI (ppc_gpr rt) (ppc_gprz ra) (word_sx imm))
    | [0b011000:6; rs:5; ra:5; imm:16] ->
        SOME (ppc_ORI (ppc_gpr ra) (ppc_gpr rs) (word_zx imm))
    | [0b011111:6; rs:5; ra:5; rb:5; 0b0110111100:10; 0b0:1] ->
        SOME (ppc_OR (ppc_gpr ra) (ppc_gpr rs) (ppc_gpr rb))
    | [0b011111:6; vt:5; ra:5; rb:5; 0b0001100111:10; 0b0:1] ->
        SOME (ppc_LVX (ppc_vr vt) (ppc_gprz ra) (ppc_gpr rb))
    | [0b011111:6; t:5; ra:5; rb:5; 0b1101001100:10; tx:1] ->
        SOME (ppc_LXVDX (ppc_vsr (word_join tx t:6 word))
                        (ppc_gprz ra) (ppc_gpr rb))
    | [0b011111:6; s:5; ra:5; rb:5; 0b1111001100:10; sx:1] ->
        SOME (ppc_STXVDX (ppc_vsr (word_join sx s:6 word))
                         (ppc_gprz ra) (ppc_gpr rb))
    | [0b011111:6; rt:5; 0b0100000000:10; 0b0101010011:10; 0b0:1] ->
        SOME (ppc_MFLR (ppc_gpr rt))
    | [0b011111:6; rs:5; 0b0100000000:10; 0b0111010011:10; 0b0:1] ->
        SOME (ppc_MTLR (ppc_gpr rs))
    | [0b011111:6; rs:5; 0b0100100000:10; 0b0111010011:10; 0b0:1] ->
        SOME (ppc_MTCTR (ppc_gpr rs))
    | [0b000100:6; vt:5; va:5; vb:5; 0b00010000000:11] ->
        SOME (ppc_VADDUWM (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b000100:6; vt:5; va:5; vb:5; 0b00011000000:11] ->
        SOME (ppc_VADDUDM (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b000100:6; vt:5; va:5; vb:5; 0b10010000000:11] ->
        SOME (ppc_VSUBUWM (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b000100:6; vt:5; va:5; vb:5; 0b10011000000:11] ->
        SOME (ppc_VSUBUDM (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b000100:6; vt:5; va:5; vb:5; 0b10010000100:11] ->
        SOME (ppc_VOR (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b000100:6; vt:5; va:5; vb:5; 0b11110001100:11] ->
        SOME (ppc_VMRGEW (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b000100:6; vt:5; va:5; vb:5; 0b11010001100:11] ->
        SOME (ppc_VMRGOW (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b000100:6; vt:5; va:5; vb:5; 0b01110001000:11] ->
        SOME (ppc_VMULESW (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b000100:6; vt:5; va:5; vb:5; 0b00110001000:11] ->
        SOME (ppc_VMULOSW (ppc_vr vt) (ppc_vr va) (ppc_vr vb))
    | [0b111100:6; t:5; a:5; b:5; 0b0:1; dm:2; 0b01010:5;
       ax:1; bx:1; tx:1] ->
        SOME (ppc_XXPERMDI (ppc_vsr (word_join tx t:6 word))
                           (ppc_vsr (word_join ax a:6 word))
                           (ppc_vsr (word_join bx b:6 word)) dm)
    | [0b111010:6; rt:5; ra:5; ds:14; 0b00:2] ->
        SOME (ppc_LD (ppc_gpr rt) (ppc_gprz ra)
                (word_sx (word_join ds (word 0:2 word):16 word)))
    | [0b111110:6; rs:5; ra:5; ds:14; 0b00:2] ->
        SOME (ppc_STD (ppc_gpr rs) (ppc_gprz ra)
                (word_sx (word_join ds (word 0:2 word):16 word)))
    | [0b111110:6; rs:5; ra:5; ds:14; 0b01:2] ->
        SOME (ppc_STDU (ppc_gpr rs) (ppc_gpr ra)
                (word_sx (word_join ds (word 0:2 word):16 word)))
    | [0b010000:6; 0b10000:5; bi:5; bd:14; 0b0:1; 0b0:1] ->
        SOME (ppc_BDNZ (word_sx (word_join bd (word 0:2 word):16 word)))
    | [0b010011:6; 0b10100:5; 0b00000:5; 0b00000:5; 0b0000010000:10; 0b0:1] ->
        SOME ppc_BLR
    | _ -> NONE`;;

open Compute;;

(* Prove the result of decoding one concrete 32-bit instruction word. The
   input must have the form `decode (word n)`; the conversion fails when the
   encoding is unsupported. *)

let PURE_DECODE_CONV =
  let decode_rw =
    let rw = bool_compset() in
    set_skip rw `COND:bool->A->A->A` (Some 1);
    set_skip rw `_MATCH:A->(A->B->bool)->B` (Some 1);
    set_skip rw `_BITMATCH:(N)word->(num->B->bool)->B` (Some 1);
    word_compute_add_convs rw;
    num_compute_add_convs rw;
    add_conv (`_MATCH:A->(A->B->bool)->B`, 2, MATCH_CONV) rw;
    add_thms [ppc_gpr; ppc_gprz; ppc_vsr; ppc_vr] rw;
    (let Some (conceal_th, opaque_const, opaque_arity, _, opaque_conv) =
        conceal_bitmatch (concl decode) in
     add_thms [GEN_REWRITE_RULE I [conceal_th] decode] rw;
     add_conv (opaque_const, opaque_arity, opaque_conv) rw);
    rw in
  let base_conv = WEAK_CBV_CONV decode_rw in
  fun t ->
    try
      let th = base_conv t in
      let c = concl th in
      let r,_ = dest_comb (rhs c) in
      if is_const r && name_of r = "SOME" then th else failwith ""
    with Failure _ -> failwith ("PURE_DECODE_CONV: " ^ string_of_term t);;

let DECODE_CONV = PURE_DECODE_CONV;;

(* One explicit test per supported instruction form. Loading fails if a
   conversion result differs from the stated instruction. *)

let PPC_DECODE_TESTS =
  let cases =
   [`decode (word 0x39400010)`, `SOME (ppc_ADDI R10 ZEROREG (word 16))`;
    `decode (word 0x7c202e99)`, `SOME (ppc_LXVDX VS33 ZEROREG R5)`;
    `decode (word 0x7d0903a6)`, `SOME (ppc_MTCTR R8)`;
    `decode (word 0x4200ff38)`, `SOME (ppc_BDNZ (word 0xffffffffffffff38))`;
    `decode (word 0x4e800020)`, `SOME ppc_BLR`;
    `decode (word 0xf0811351)`, `SOME (ppc_XXPERMDI VS36 VS1 VS2 (word 3))`] in
  map (fun (tm,expected) ->
         let th = DECODE_CONV tm in
         if rhs(concl th) = expected then th
         else failwith ("PPC_DECODE_TESTS: " ^ string_of_term tm ^ " gave " ^
                        string_of_term(rhs(concl th))))
      cases;;

loadt "common/decode32.ml";;

let ppc_decode = new_definition
 `ppc_decode s pc inst <=> decode32 decode s pc inst`;;

let PPC_DECODE_CONS = prove
 (`!s pc l i inst l'.
      aligned_bytes_loaded s (word pc) l ==>
      read_int32 l = SOME (i,l') ==>
      decode i = SOME inst ==>
      ppc_decode s (word pc) inst /\
      aligned_bytes_loaded s (word (pc + 4)) l'`,
  REWRITE_TAC[ppc_decode] THEN MATCH_ACCEPT_TAC DECODE32_CONS);;

let ppc_decode_unique = prove
 (`!s pc x y. ppc_decode s pc x ==> ppc_decode s pc y ==> x = y`,
  REWRITE_TAC[ppc_decode] THEN MESON_TAC[decode32_unique]);;

(* Turn a concrete byte-list definition into one decode theorem per
   instruction: for the word at byte offset n,

     !s pc. aligned_bytes_loaded s (word pc) code
            ==> ppc_decode s (word (pc + n)) instruction                    *)

let PPC_DECODES_THM =
  let pth = (UNDISCH_ALL o prove)
   (`i = i' ==> pc + 4 = pc' ==>
     aligned_bytes_loaded s (word pc) l ==>
     read_int32 l = SOME (a,l') ==> decode a = SOME i ==>
     ppc_decode s (word pc) i' /\
     aligned_bytes_loaded s (word pc') l'`,
    REPEAT(DISCH_THEN(SUBST1_TAC o SYM)) THEN
    MATCH_ACCEPT_TAC PPC_DECODE_CONS)
  and pth_pc = (UNDISCH o ARITH_RULE) `n + 4 = p ==> (pc + n) + 4 = pc + p`
  and r32,dec,n4 = `read_int32`,`decode`,`4`
  and ei,ei' =
    `i:ppcstate->ppcstate->bool`,`i':ppcstate->ppcstate->bool`
  and pl,el,el' = `(+):num->num->num`,`l:byte list`,`l':byte list`
  and ea,en,ep,epc,epc' =
    `a:int32`,`n:num`,`p:num`,`pc:num`,`pc':num` in
  let rec go th: (thm*term) list =
    let pc,l = (rand o rand F_F I) (dest_comb (concl th)) in
    let th1 = READ_WORD_CONV (mk_comb (r32,l)) in
    let a,l' = dest_pair (rand (rhs (concl th1))) in
    let th2 = DECODE_CONV (mk_comb (dec,a)) in
    let i = rand (rhs (concl th2)) in
    let ith = REFL i in
    let th4,pcofs = match pc with
    | Comb(Comb(Const("+",_),pc),a) ->
      let th = NUM_ADD_CONV (mk_comb (mk_comb (pl,a),n4)) in
      PROVE_HYP th (INST [pc,epc; a,en; rhs (concl th),ep] pth_pc),a
    | _ -> REFL (mk_comb (mk_comb (pl,pc),n4)),`0` in
    let pc' = rhs (concl th4) in
    let th' = itlist PROVE_HYP [ith; th4; th; th1; th2]
      (INST [i,ei; i,ei'; pc,epc; pc',epc'; l,el; a,ea; l',el'] pth) in
    match l' with
    | Const("NIL",_) -> [CONJUNCT1 th',pcofs]
    | _ ->
        let dth,bth = CONJ_PAIR th' in
        (dth,pcofs)::go bth in
  fun th ->
    let decodes:(thm*term) list =
      (go o
       (fun dth -> EQ_MP dth (ASSUME (lhs (concl dth)))) o
       AP_TERM `aligned_bytes_loaded s (word pc)`) th in
    map
      (fun th,pcofs ->
        ((GENL [`s:ppcstate`; `pc:num`] o DISCH_ALL) th,pcofs))
      decodes;;

(* Build the code-length theorem and an array containing the decode theorem
   for each instruction at its byte offset. *)

let PPC_MK_EXEC_RULE th0:thm * thm option array =
  GEN_MK_EXEC_RULE
    [LENGTH_BYTELIST_OF_NUM; LENGTH; LENGTH_APPEND]
    PPC_DECODES_THM th0;;

(* ------------------------------------------------------------------------- *)
(* ELF64 little-endian object loading.                                       *)
(* ------------------------------------------------------------------------- *)

let elf_machine_ppc64 = 21;;

let load_elf_contents_ppc path =
  let file = load_file path in
  let text,_,relocations = load_elf64_raw elf_machine_ppc64 file in
  if relocations <> [] then failwith "PowerPC object has relocations"
  else if Bytes.length text mod 4 <> 0 then
    failwith "PowerPC .text size is not a multiple of four"
  else text;;

(* Define the checked byte list only after `assert_word_list` has confirmed
   that the supplied 32-bit words are exactly its little-endian contents. *)

let define_assert_word_list name tm ls =
  define_word_list name (assert_word_list tm ls);;

let define_from_elf name file =
  define_word_list name (term_of_bytes (load_elf_contents_ppc file));;

let define_assert_from_elf name file =
  define_assert_word_list name (term_of_bytes (load_elf_contents_ppc file));;
