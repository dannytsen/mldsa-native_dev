(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* PowerPC64 (ELFv2) execution and proof automation.                         *)
(* ========================================================================= *)

let ppc_print_log = ref false;;

(* Keep the decoded instruction relation behind a named identity so proof
   conversions can unfold instruction execution separately from fetch and
   the PC update. *)

let ppc_execute = define
 `ppc_execute = \i:(ppcstate->ppcstate->bool). i`;;

(* One machine transition decodes the word at the current PC, advances PC by
   four bytes, and then applies the decoded instruction relation. Branch
   semantics recover the instruction address through `ppc_instruction_pc`. *)

let ppc = define
 `ppc s s' <=>
    ?instr. ppc_decode s (read PC s) instr /\
            (PC := word_add (read PC s) (word 4) ,,
             ppc_execute instr) s s'`;;

let PPC_THM =
  let pth = prove
   (`read PC s = word pc ==> ppc_decode s (word pc) instr ==>
     (ppc s s' <=> (PC := word (pc + 4) ,, instr) s s')`,
    REPEAT STRIP_TAC THEN REWRITE_TAC[ppc] THEN
    ASM_REWRITE_TAC[GSYM WORD_ADD; ppc_execute] THEN
    ASM_MESON_TAC[ppc_decode_unique]) in
  fun (execth2:thm option array) loaded_mc_th pc_th ->
    let th = MATCH_MP pth pc_th in
    let pc_ofs =
      let pc_expr = snd (dest_comb (snd (dest_eq (concl pc_th)))) in
      if is_var pc_expr then 0
      else
        try
          let _,ofs = dest_binary "+" pc_expr in
          dest_small_numeral ofs
        with Failure _ ->
          failwith
            ("PPC_THM: cannot decompose PC expression: " ^
             string_of_term (concl pc_th)) in
    let _ =
      if !ppc_print_log then
        let opt = option_get execth2.(pc_ofs) in
        let t = snd (strip_forall (concl opt)) in
        let t = snd (dest_imp t) in
        let term = snd (dest_comb t) in
        Printf.printf "Instruction at `pc + %d (%#x)`: `%s`\n"
          pc_ofs pc_ofs (string_of_term term) in
    MATCH_MP th (MATCH_MP (option_get execth2.(pc_ofs)) loaded_mc_th);;

let PPC_ENSURES_SUBLEMMA_TAC =
  ENSURES_SUBLEMMA_TAC o
  MATCH_MP aligned_bytes_loaded_update o CONJUNCT1;;

let PPC_ENSURES_SUBSUBLEMMA_TAC =
  ENSURES_SUBSUBLEMMA_TAC o
  map (MATCH_MP aligned_bytes_loaded_update o CONJUNCT1);;

let is_read_pc = is_read_named_component "PC";;

let is_read_events = is_read_named_component "events";;

let PPC_WORD_ADD_LCANCEL_EQ = WORD_RULE
 `!a x y:N word. word_add a x = word_add a y <=> x = y`;;

let PPC_NORMALIZE_PC_TH ths pc_th =
  let eq_ths = filter (fun th -> is_eq (concl th)) ths in
  CONV_RULE
   (RAND_CONV
    (PURE_REWRITE_CONV (eq_ths @ [PPC_WORD_ADD_LCANCEL_EQ]) THENC
     DEPTH_CONV WORD_EQ_CONV THENC
     REWRITE_CONV[]))
   pc_th;;

(* Convert one symbolic machine step to the explicit state update for the
   instruction at the current PC. *)

let PPC_CONV (decode_ths:thm option array) (ths:thm list) tm =
  let pc_th =
    try
      find
        (fun th ->
          let c = concl th in
          is_eq c && is_read_pc (fst (dest_eq c)))
        ths
    with Failure _ ->
      failwith "PPC_CONV: cannot find `read PC .. = ..`" in
  let pc_th = PPC_NORMALIZE_PC_TH ths pc_th in
  let aligned_bytes_loaded_mc_ths =
    let the_mc =
      option_bind decode_ths.(0)
        (fun th ->
          let t = concl th in
          let loaded = fst (dest_imp (snd (strip_forall t))) in
          let mc = last (snd (strip_comb loaded)) in
          if is_const mc then Some mc else None) in
    let loaded_tm = `aligned_bytes_loaded` in
    let res =
      filter
        (fun th ->
          let c,args = strip_comb (concl th) in
          c = loaded_tm &&
          (the_mc = None || last args = option_get the_mc))
        ths in
    if res = [] then
      failwith "PPC_CONV: cannot find aligned code-loading assumption"
    else
      res in
  let eth =
    try
      tryfind
        (fun loaded_mc_th ->
          GEN_REWRITE_CONV I
            [PPC_THM decode_ths loaded_mc_th pc_th] tm)
        aligned_bytes_loaded_mc_ths
    with Failure _ ->
      failwith "PPC_CONV: cannot match code loading to the current PC" in
  (K eth THENC
   REWRITE_CONV
    [ppc_execute; ppc_ADDI; ppc_ORI; ppc_OR; ppc_MFLR; ppc_MTLR; ppc_MTCTR;
     ppc_LD; ppc_STD; ppc_STDU; ppc_LVX; ppc_LXVDX; ppc_STXVDX;
     ppc_VOR; ppc_VADDUWM; ppc_VSUBUWM; ppc_VADDUDM; ppc_VSUBUDM;
     ppc_VMULESW; ppc_VMULOSW; ppc_VMRGEW; ppc_VMRGOW; ppc_XXPERMDI;
     ppc_BDNZ; ppc_BLR;
     ppc_ea; ppc_ea_d; ppc_instruction_pc; ppc_branch_target;
     ppc_event_load; ppc_event_store; ppc_event_jump;
     lane32; pack32; dword64; pack64; SEQ] THENC
   REWRITE_CONV[LET_DEF; LET_END_DEF] THENC
   TOP_DEPTH_CONV BETA_CONV THENC
   REWRITE_CONV[SEQ] THENC
   GEN_REWRITE_CONV TOP_DEPTH_CONV [assign] THENC
   REWRITE_CONV[] THENC
   TOP_DEPTH_CONV COMPONENT_READ_OVER_WRITE_CONV THENC
   REWRITE_CONV[PPC_ZERO_REGISTER; READ_RVALUE; WRITE_RVALUE; WORD_ADD_0] THENC
   WORD_REDUCE_CONV THENC
   ONCE_REWRITE_CONV[WORD_SUB_ADD] THENC
   ONCE_DEPTH_CONV
    (REWR_CONV (GSYM ADD_ASSOC) THENC RAND_CONV NUM_REDUCE_CONV) THENC
   ONCE_DEPTH_CONV
    (GEN_REWRITE_CONV I [GSYM WORD_ADD] THENC
     GEN_REWRITE_CONV (RAND_CONV o TOP_DEPTH_CONV) [GSYM ADD_ASSOC] THENC
     RAND_CONV NUM_REDUCE_CONV) THENC
   TOP_DEPTH_CONV COMPONENT_WRITE_OVER_WRITE_CONV THENC
   GEN_REWRITE_CONV (SUB_COMPONENTS_CONV o TOP_DEPTH_CONV) ths THENC
   GEN_REWRITE_CONV TOP_DEPTH_CONV [WORD_VAL] THENC
   ONCE_DEPTH_CONV WORD_PC_PLUS_CONV THENC
   ONCE_DEPTH_CONV NORMALIZE_RELATIVE_ADDRESS_CONV THENC
   ONCE_DEPTH_CONV NORMALIZE_RELATIVE_ADDRESS_CONV) tm;;

let PPC_BASIC_STEP_TAC =
  GEN_BASIC_STEP_TAC "PPC" `ppc` `:ppcstate` PPC_CONV ALL_TAC;;

let PPC_STEP_TAC (mc_length_th,decode_ths) subths sname
      (store_inst_term_to:term ref option)
      (strip_component_tac:thm_tactic) =
  GEN_STEP_TAC PPC_BASIC_STEP_TAC ALL_TAC aligned_bytes_loaded_update
    (fun th thl ->
      if !ppc_print_log then begin
        Printf.printf "State update: `%s`\n" (string_of_thm th);
        List.iter
          (fun th' ->
            Printf.printf "New component: `%s`\n" (string_of_thm th'))
          thl
      end)
    (mc_length_th,decode_ths) subths sname
    store_inst_term_to strip_component_tac;;

let PPC_VERBOSE_STEP_TAC =
  GEN_VERBOSE_STEP_TAC PPC_STEP_TAC;;

let DISCARD_STATE_TAC =
  GEN_DISCARD_STATE_TAC `:ppcstate`;;

let DISCARD_OLDSTATE_TAC =
  GEN_DISCARD_OLDSTATE_TAC `:ppcstate` ppc_print_log;;

let PPC_SINGLE_STEP_TAC =
  GEN_SINGLE_STEP_TAC PPC_VERBOSE_STEP_TAC DISCARD_OLDSTATE_TAC;;

let PPC_STEPS_TAC =
  GEN_STEPS_TAC PPC_SINGLE_STEP_TAC;;

(* ------------------------------------------------------------------------- *)
(* Simulate through a core correctness theorem.                             *)
(* ------------------------------------------------------------------------- *)

let (PPC_BIGSTEP_TAC:(thm*thm option array)->string->tactic) =
  GEN_BIGSTEP_TAC
    "PPC" aligned_bytes_loaded_update DISCARD_OLDSTATE_TAC;;

(* ------------------------------------------------------------------------- *)
(* ELFv2 ABI helpers.                                                        *)
(* ------------------------------------------------------------------------- *)

(* The stack pointer is r1. *)

let SP = define `SP = R1`;;

add_component_alias_thms [SP];;

let SOME_FLAGS = new_definition
 `SOME_FLAGS:((ppcstate,bool)component)list = []`;;

(* Integer arguments are passed in r3..r10. *)

let C_ARGUMENTS = define
 `(C_ARGUMENTS [a1;a2;a3;a4;a5;a6;a7;a8] s <=>
        read R3 s = a1 /\ read R4 s = a2 /\ read R5 s = a3 /\
        read R6 s = a4 /\ read R7 s = a5 /\ read R8 s = a6 /\
        read R9 s = a7 /\ read R10 s = a8) /\
  (C_ARGUMENTS [a1;a2;a3;a4;a5;a6;a7] s <=>
        read R3 s = a1 /\ read R4 s = a2 /\ read R5 s = a3 /\
        read R6 s = a4 /\ read R7 s = a5 /\ read R8 s = a6 /\
        read R9 s = a7) /\
  (C_ARGUMENTS [a1;a2;a3;a4;a5;a6] s <=>
        read R3 s = a1 /\ read R4 s = a2 /\ read R5 s = a3 /\
        read R6 s = a4 /\ read R7 s = a5 /\ read R8 s = a6) /\
  (C_ARGUMENTS [a1;a2;a3;a4;a5] s <=>
        read R3 s = a1 /\ read R4 s = a2 /\ read R5 s = a3 /\
        read R6 s = a4 /\ read R7 s = a5) /\
  (C_ARGUMENTS [a1;a2;a3;a4] s <=>
        read R3 s = a1 /\ read R4 s = a2 /\ read R5 s = a3 /\
        read R6 s = a4) /\
  (C_ARGUMENTS [a1;a2;a3] s <=>
        read R3 s = a1 /\ read R4 s = a2 /\ read R5 s = a3) /\
  (C_ARGUMENTS [a1;a2] s <=>
        read R3 s = a1 /\ read R4 s = a2) /\
  (C_ARGUMENTS [a1] s <=>
        read R3 s = a1) /\
  (C_ARGUMENTS [] s <=>
        T)`;;

let C_RETURN = define
 `C_RETURN = read R3`;;

(* Volatile registers: r0, r3..r12, vs0..vs51 (vs32..vs51 are v0..v19) and
   CTR.  LR is not listed (as X30 on ARM): `blr` leaves it unchanged, so a
   callee returns with LR intact.  Everything else (r1, r2, r14..r31,
   vs52..vs63) is preserved. *)

let MODIFIABLE_GPRS = define
 `MODIFIABLE_GPRS =
   [R0; R3; R4; R5; R6; R7; R8; R9; R10; R11; R12]`;;

let MODIFIABLE_VSRS = define
 `MODIFIABLE_VSRS =
   [VS0; VS1; VS2; VS3; VS4; VS5; VS6; VS7; VS8; VS9; VS10; VS11; VS12;
    VS13; VS14; VS15; VS16; VS17; VS18; VS19; VS20; VS21; VS22; VS23;
    VS24; VS25; VS26; VS27; VS28; VS29; VS30; VS31; VS32; VS33; VS34;
    VS35; VS36; VS37; VS38; VS39; VS40; VS41; VS42; VS43; VS44; VS45;
    VS46; VS47; VS48; VS49; VS50; VS51]`;;

let MAYCHANGE_REGS_PERMITTED_BY_ABI = REWRITE_RULE
  [MODIFIABLE_GPRS; MODIFIABLE_VSRS]
  (new_definition `MAYCHANGE_REGS_PERMITTED_BY_ABI =
      MAYCHANGE [PC; CTR] ,, MAYCHANGE MODIFIABLE_GPRS ,,
      MAYCHANGE MODIFIABLE_VSRS ,, MAYCHANGE [events]`);;

(* ------------------------------------------------------------------------- *)
(* Promote core correctness theorems to ELFv2 subroutine theorems.          *)
(* ------------------------------------------------------------------------- *)

let PPC_CHECK_FORALLVARS_TAC:tactic =
  GEN_CHECK_FORALLVARS_TAC
    [`read LR s`; `read events s`; `read SP s`];;

let PPC_SWAP_FORALL = SWAP_FORALL_THM
and PPC_SWAP_FORALL3 = SUBROUTINE_SWAP_FORALL3
and PPC_APPEND_LEMMA = SUBROUTINE_APPEND_FORALL
and PPC_MONO2_LEMMA = SUBROUTINE_MONO_FORALL2
and PPC_MONO3_LEMMA = SUBROUTINE_MONO_FORALL3
and PPC_APPEND_E2_NIL = SUBROUTINE_APPEND_PREFIX_NIL;;

(* Promote a core theorem whose postcondition stops immediately before the
   final `blr`: execute `blr` and widen the frame to the registers the ABI
   permits a callee to change. *)

let PPC_ADD_RETURN_NOSTACK_TAC =
  fun execth coreth ->
    let is_coreth_safety = is_exists (concl coreth) in

    (fun (asl,w) ->
      if is_coreth_safety <> is_exists w then
        failwith "coreth must be `exists ..` iff the conclusion is"
      else ALL_TAC (asl,w)) THEN

    (if is_coreth_safety then
      ASSUME_CALLEE_SAFETY_TAC coreth "" THEN
      META_EXISTS_TAC THEN
      PPC_CHECK_FORALLVARS_TAC THEN
      FIRST_X_ASSUM
        (fun th -> MP_TAC (ONCE_REWRITE_RULE[PPC_APPEND_LEMMA] th)) THEN
      REPEAT
       (CONV_TAC (LAND_CONV (ONCE_REWRITE_CONV[PPC_SWAP_FORALL])) THEN
        MATCH_MP_TAC PPC_MONO2_LEMMA THEN GEN_TAC)
     else
      PPC_CHECK_FORALLVARS_TAC THEN
      MP_TAC coreth THEN
      REPEAT(MATCH_MP_TAC MONO_FORALL THEN GEN_TAC)) THEN

    REWRITE_TAC[MAYCHANGE_REGS_PERMITTED_BY_ABI; MODIFIABLE_GPRS;
                MODIFIABLE_VSRS] THEN
    REWRITE_TAC[NONOVERLAPPING_CLAUSES; ALLPAIRS; ALL] THEN
    REWRITE_TAC[C_ARGUMENTS; C_RETURN; SOME_FLAGS;
                MAYCHANGE_REGS_PERMITTED_BY_ABI; MODIFIABLE_GPRS;
                MODIFIABLE_VSRS] THEN
    DISCH_THEN(fun th ->
      REPEAT GEN_TAC THEN
      TRY(DISCH_THEN(REPEAT_TCL CONJUNCTS_THEN ASSUME_TAC)) THEN
      MP_TAC th) THEN
    ASM_REWRITE_TAC[] THEN
    (if is_coreth_safety then
      ONCE_REWRITE_TAC[GSYM LEFT_EXISTS_IMP_THM] THEN META_EXISTS_TAC
     else ALL_TAC) THEN
    TRY(ANTS_TAC THENL
     [REPEAT CONJ_TAC THEN
      ((ASM_REWRITE_TAC[] THEN NO_TAC) ORELSE
       (ALIGNED_WORD_TAC THEN NO_TAC) ORELSE
       (TRY DISJ2_TAC THEN NONOVERLAPPING_TAC));
      ALL_TAC]) THEN
    DISCH_THEN(fun th ->
      REWRITE_TAC(!simulation_precanon_thms) THEN
      ENSURES_INIT_TAC "s0" THEN MP_TAC th) THEN
    PPC_BIGSTEP_TAC execth "s1" THEN
    (if is_coreth_safety then
      TRY
       (TRY(GEN_REWRITE_TAC I [PPC_APPEND_E2_NIL]) THEN
        TRY(CONV_TAC (LAND_CONV CONS_TO_APPEND_CONV)) THEN
        BINOP_TAC THENL [UNIFY_REFL_TAC; REFL_TAC] THEN NO_TAC)
     else ALL_TAC) THEN
    PPC_STEPS_TAC execth [2] THEN
    ENSURES_FINAL_STATE_TAC THEN
    ASM_REWRITE_TAC[];;
