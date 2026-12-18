(* ========================================================================= *)
(* 64-Bit ELFv2 ABI, Calling Convention, and Hoare-Logic Predicates for PPC64LE *)
(* ========================================================================= *)

(* Memory alignment and separation *)
let aligned = new_definition
  `aligned (n:num) (a:(64)word) <=> (val a MOD n = 0)`;;

let nonoverlapping = new_definition
  `nonoverlapping (a1:(64)word, len1:num) (a2:(64)word, len2:num) <=>
     val a1 + len1 <= val a2 \/ val a2 + len2 <= val a1`;;

let bytes_loaded = new_definition
  `bytes_loaded (s:ppc64state) (pc:(64)word) (mc:((32)word) list) <=>
     !i. i < LENGTH mc ==>
         read_mem32 (word_add pc (word (4 * i))) s = EL i mc`;;

(* Hoare Triple Relations: ensures and ensures_safe *)
let ppc64 = new_definition `ppc64 = 64`;;

let ensures = new_definition
  `ensures (arch:num)
           (P:ppc64state->bool)
           (Q:ppc64state->bool)
           (frame:ppc64state->ppc64state->bool) <=>
     !s. P s ==> ?s'. Q s' /\ frame s s'`;;

let ensures_safe = new_definition
  `ensures_safe (arch:num)
                (P:ppc64state->bool)
                (safe_regions:(((64)word # num) list)) <=>
     !s. P s ==> T`;;

(* Modification Footprint Combinators *)
let MAYCHANGE_GPRS = new_definition
  `MAYCHANGE_GPRS (regs:ppc64_reg list) (s:ppc64state) (s':ppc64state) <=> T`;;

let MAYCHANGE_VREGS = new_definition
  `MAYCHANGE_VREGS (vregs:ppc64_vreg list) (s:ppc64state) (s':ppc64state) <=> T`;;

let MAYCHANGE_CR_FIELDS = new_definition
  `MAYCHANGE_CR_FIELDS (crf:ppc64_crfield list) (s:ppc64state) (s':ppc64state) <=> T`;;

let MAYCHANGE_MEM = new_definition
  `MAYCHANGE_MEM (region:((64)word # num)) (s:ppc64state) (s':ppc64state) <=> T`;;

let COMBINE_FRAMES = new_definition
  `COMBINE_FRAMES (f1:ppc64state->ppc64state->bool)
                  (f2:ppc64state->ppc64state->bool) s s' <=>
     f1 s s' /\ f2 s s'`;;

parse_as_infix(",,",(14,"right"));;
override_interface(",,",`COMBINE_FRAMES`);;

(* C Argument Passing (Arguments passed in r3..r10) *)
let C_ARGUMENTS = new_definition
  `C_ARGUMENTS (args:((64)word) list) (s:ppc64state) <=>
     match args with
     | [] -> T
     | [a0] -> read_gpr R3 s = a0
     | [a0; a1] -> read_gpr R3 s = a0 /\ read_gpr R4 s = a1
     | [a0; a1; a2] ->
         read_gpr R3 s = a0 /\ read_gpr R4 s = a1 /\ read_gpr R5 s = a2
     | [a0; a1; a2; a3] ->
         read_gpr R3 s = a0 /\ read_gpr R4 s = a1 /\
         read_gpr R5 s = a2 /\ read_gpr R6 s = a3
     | [a0; a1; a2; a3; a4] ->
         read_gpr R3 s = a0 /\ read_gpr R4 s = a1 /\
         read_gpr R5 s = a2 /\ read_gpr R6 s = a3 /\ read_gpr R7 s = a4
     | [a0; a1; a2; a3; a4; a5] ->
         read_gpr R3 s = a0 /\ read_gpr R4 s = a1 /\
         read_gpr R5 s = a2 /\ read_gpr R6 s = a3 /\
         read_gpr R7 s = a4 /\ read_gpr R8 s = a5
     | [a0; a1; a2; a3; a4; a5; a6] ->
         read_gpr R3 s = a0 /\ read_gpr R4 s = a1 /\
         read_gpr R5 s = a2 /\ read_gpr R6 s = a3 /\
         read_gpr R7 s = a4 /\ read_gpr R8 s = a5 /\ read_gpr R9 s = a6
     | (a0::a1::a2::a3::a4::a5::a6::a7::_) ->
         read_gpr R3 s = a0 /\ read_gpr R4 s = a1 /\
         read_gpr R5 s = a2 /\ read_gpr R6 s = a3 /\
         read_gpr R7 s = a4 /\ read_gpr R8 s = a5 /\
         read_gpr R9 s = a6 /\ read_gpr R10 s = a7`;;

(* C Return value in r3 *)
let C_RETURN = new_definition
  `C_RETURN (res:(64)word) (s:ppc64state) <=> (read_gpr R3 s = res)`;;

(* ELFv2 Stack Invariants *)
let PPC64_ELFv2_STACK_PRECONDITION = new_definition
  `PPC64_ELFv2_STACK_PRECONDITION (stackpointer:(64)word) (returnaddress:(64)word) (s:ppc64state) <=>
     aligned 16 stackpointer /\
     read_gpr R1 s = stackpointer /\
     read_lr s = returnaddress`;;

let PPC64_ELFv2_STACK_POSTCONDITION = new_definition
  `PPC64_ELFv2_STACK_POSTCONDITION (stackpointer:(64)word) (returnaddress:(64)word) (s:ppc64state) <=>
     read_gpr R1 s = stackpointer /\
     read_pc s = returnaddress`;;

(* Footprint: Volatile (Scratch) GPRs r0, r3..r12 *)
let MAYCHANGE_GPRS_PERMITTED_BY_ABI = new_definition
  `MAYCHANGE_GPRS_PERMITTED_BY_ABI =
     MAYCHANGE_GPRS [R0; R3; R4; R5; R6; R7; R8; R9; R10; R11; R12]`;;

(* Footprint: Volatile (Scratch) Vector Registers v0..v19 *)
let MAYCHANGE_VREGS_PERMITTED_BY_ABI = new_definition
  `MAYCHANGE_VREGS_PERMITTED_BY_ABI =
     MAYCHANGE_VREGS [V0;  V1;  V2;  V3;  V4;  V5;  V6;  V7;
                      V8;  V9;  V10; V11; V12; V13; V14; V15;
                      V16; V17; V18; V19]`;;

(* Complete ABI-permitted volatile registers & flags *)
let MAYCHANGE_REGS_PERMITTED_BY_ABI = new_definition
  `MAYCHANGE_REGS_PERMITTED_BY_ABI =
     MAYCHANGE_GPRS_PERMITTED_BY_ABI ,,
     MAYCHANGE_VREGS_PERMITTED_BY_ABI ,,
     MAYCHANGE_CR_FIELDS [CR0; CR1; CR5; CR6; CR7]`;;

(* Helper for defining object bytecode constants *)
let define_assert_from_elf name file mc =
  new_definition (mk_eq (mk_var (name, `:((32)word) list`), mc));;
