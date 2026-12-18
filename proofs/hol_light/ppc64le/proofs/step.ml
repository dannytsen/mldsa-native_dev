(* ========================================================================= *)
(* Instruction Step Theorems and Symbolic Execution Engine for PPC64LE       *)
(* ========================================================================= *)

(* Step theorem for ADD *)
let PPC64_STEP_ADD_THM = prove(
  `!s pc rd ra rb.
     read_pc s = word pc /\
     ppc64_decode (read_mem32 (word pc) s) = PPC_ADD rd ra rb
     ==> ppc64_step s =
         write_gpr rd (word_add (read_gpr ra s) (read_gpr rb s))
                      (write_pc (word_add (word pc) (word 4)) s)`,
  REWRITE_TAC [ppc64_step; ppc64_execute] THEN MESON_TAC[]);;

(* Step theorem for ADDI *)
let PPC64_STEP_ADDI_THM = prove(
  `!s pc rd ra simm.
     read_pc s = word pc /\
     ppc64_decode (read_mem32 (word pc) s) = PPC_ADDI rd ra simm
     ==> ppc64_step s =
         let base = if ra = R0 then word 0 else read_gpr ra s in
         write_gpr rd (word_add base (word_sx simm))
                      (write_pc (word_add (word pc) (word 4)) s)`,
  REWRITE_TAC [ppc64_step; ppc64_execute] THEN MESON_TAC[]);;

(* Step theorem for VADDUWM *)
let PPC64_STEP_VADDUWM_THM = prove(
  `!s pc vd va vb.
     read_pc s = word pc /\
     ppc64_decode (read_mem32 (word pc) s) = PPC_VADDUWM vd va vb
     ==> ppc64_step s =
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec
           (word_add a0 b0, word_add a1 b1, word_add a2 b2, word_add a3 b3) in
         write_vreg vd res (write_pc (word_add (word pc) (word 4)) s)`,
  REWRITE_TAC [ppc64_step; ppc64_execute] THEN MESON_TAC[]);;

(* Step theorem for VSUBUWM *)
let PPC64_STEP_VSUBUWM_THM = prove(
  `!s pc vd va vb.
     read_pc s = word pc /\
     ppc64_decode (read_mem32 (word pc) s) = PPC_VSUBUWM vd va vb
     ==> ppc64_step s =
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec
           (word_sub a0 b0, word_sub a1 b1, word_sub a2 b2, word_sub a3 b3) in
         write_vreg vd res (write_pc (word_add (word pc) (word 4)) s)`,
  REWRITE_TAC [ppc64_step; ppc64_execute] THEN MESON_TAC[]);;

(* Step theorem for VMULUWM *)
let PPC64_STEP_VMULUWM_THM = prove(
  `!s pc vd va vb.
     read_pc s = word pc /\
     ppc64_decode (read_mem32 (word pc) s) = PPC_VMULUWM vd va vb
     ==> ppc64_step s =
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec
           (word_mul a0 b0, word_mul a1 b1, word_mul a2 b2, word_mul a3 b3) in
         write_vreg vd res (write_pc (word_add (word pc) (word 4)) s)`,
  REWRITE_TAC [ppc64_step; ppc64_execute] THEN MESON_TAC[]);;

(* Step theorem for VMRGEW *)
let PPC64_STEP_VMRGEW_THM = prove(
  `!s pc vd va vb.
     read_pc s = word pc /\
     ppc64_decode (read_mem32 (word pc) s) = PPC_VMRGEW vd va vb
     ==> ppc64_step s =
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec (b0, a0, b2, a2) in
         write_vreg vd res (write_pc (word_add (word pc) (word 4)) s)`,
  REWRITE_TAC [ppc64_step; ppc64_execute] THEN MESON_TAC[]);;

(* Step theorem for VMRGOW *)
let PPC64_STEP_VMRGOW_THM = prove(
  `!s pc vd va vb.
     read_pc s = word pc /\
     ppc64_decode (read_mem32 (word pc) s) = PPC_VMRGOW vd va vb
     ==> ppc64_step s =
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec (b1, a1, b3, a3) in
         write_vreg vd res (write_pc (word_add (word pc) (word 4)) s)`,
  REWRITE_TAC [ppc64_step; ppc64_execute] THEN MESON_TAC[]);;

(* Registry of all step theorems *)
let ppc64_step_theorems = [
  PPC64_STEP_ADD_THM;
  PPC64_STEP_ADDI_THM;
  PPC64_STEP_VADDUWM_THM;
  PPC64_STEP_VSUBUWM_THM;
  PPC64_STEP_VMULUWM_THM;
  PPC64_STEP_VMRGEW_THM;
  PPC64_STEP_VMRGOW_THM;
];;

(* Single-instruction symbolic stepper *)
let PPC64_STEP_TAC : tactic =
  fun (asl, w) ->
    (FIRST_X_ASSUM (fun th ->
       MP_TAC (MATCH_MP (hd ppc64_step_theorems) th)) THEN
     REWRITE_TAC [write_gpr; write_vreg; write_pc; read_gpr; read_vreg] THEN
     CONV_TAC (DEPTH_CONV WORD_NUM_RED_CONV)) (asl, w);;

(* N-instruction symbolic stepper *)
let rec PPC64_STEPS_TAC (n:int) : tactic =
  if n <= 0 then ALL_TAC
  else PPC64_STEP_TAC THEN PPC64_STEPS_TAC (n - 1);;
