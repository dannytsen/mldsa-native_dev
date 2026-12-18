(* ========================================================================= *)
(* Machine state for 64-bit PowerPC (Little-Endian, ELFv2 ABI)              *)
(* ========================================================================= *)

(* General-purpose register identifiers r0..r31 *)
let ppc64_reg = define_type
  "ppc64_reg = R0 | R1 | R2 | R3 | R4 | R5 | R6 | R7
             | R8 | R9 | R10 | R11 | R12 | R13 | R14 | R15
             | R16 | R17 | R18 | R19 | R20 | R21 | R22 | R23
             | R24 | R25 | R26 | R27 | R28 | R29 | R30 | R31";;

let ppc64_reg_of_num = new_definition
  `ppc64_reg_of_num n =
     if n = 0 then R0 else if n = 1 then R1 else if n = 2 then R2 else if n = 3 then R3
     else if n = 4 then R4 else if n = 5 then R5 else if n = 6 then R6 else if n = 7 then R7
     else if n = 8 then R8 else if n = 9 then R9 else if n = 10 then R10 else if n = 11 then R11
     else if n = 12 then R12 else if n = 13 then R13 else if n = 14 then R14 else if n = 15 then R15
     else if n = 16 then R16 else if n = 17 then R17 else if n = 18 then R18 else if n = 19 then R19
     else if n = 20 then R20 else if n = 21 then R21 else if n = 22 then R22 else if n = 23 then R23
     else if n = 24 then R24 else if n = 25 then R25 else if n = 26 then R26 else if n = 27 then R27
     else if n = 28 then R28 else if n = 29 then R29 else if n = 30 then R30 else R31`;;

(* Vector register identifiers v0..v31 (VSX vs32..vs63) *)
let ppc64_vreg = define_type
  "ppc64_vreg = V0 | V1 | V2 | V3 | V4 | V5 | V6 | V7
              | V8 | V9 | V10 | V11 | V12 | V13 | V14 | V15
              | V16 | V17 | V18 | V19 | V20 | V21 | V22 | V23
              | V24 | V25 | V26 | V27 | V28 | V29 | V30 | V31";;

let ppc64_vreg_of_num = new_definition
  `ppc64_vreg_of_num n =
     if n = 0 then V0 else if n = 1 then V1 else if n = 2 then V2 else if n = 3 then V3
     else if n = 4 then V4 else if n = 5 then V5 else if n = 6 then V6 else if n = 7 then V7
     else if n = 8 then V8 else if n = 9 then V9 else if n = 10 then V10 else if n = 11 then V11
     else if n = 12 then V12 else if n = 13 then V13 else if n = 14 then V14 else if n = 15 then V15
     else if n = 16 then V16 else if n = 17 then V17 else if n = 18 then V18 else if n = 19 then V19
     else if n = 20 then V20 else if n = 21 then V21 else if n = 22 then V22 else if n = 23 then V23
     else if n = 24 then V24 else if n = 25 then V25 else if n = 26 then V26 else if n = 27 then V27
     else if n = 28 then V28 else if n = 29 then V29 else if n = 30 then V30 else V31`;;

(* Condition register fields CR0..CR7 *)
let ppc64_crfield = define_type
  "ppc64_crfield = CR0 | CR1 | CR2 | CR3 | CR4 | CR5 | CR6 | CR7";;

(* Microarchitectural trace events for constant-time safety *)
let ppc64_event = define_type
  "ppc64_event = PPC_MEM_READ ((64)word) num
               | PPC_MEM_WRITE ((64)word) num
               | PPC_BRANCH ((64)word)";;

(* Full architectural machine state *)
(* General purpose registers r0-r31: (ppc64_reg -> (64)word) *)
(* AltiVec / VSX vector registers:   (ppc64_vreg -> (128)word) *)
(* Condition register (CR):          (32)word *)
(* Program Counter (PC / CIA):       (64)word *)
(* Link Register (LR):               (64)word *)
(* Byte-addressed memory:            ((64)word -> byte) *)
(* Microarchitectural event log:     (ppc64_event list) *)
new_type_abbrev("ppc64state",
  `:((ppc64_reg -> (64)word) #
     (ppc64_vreg -> (128)word) #
     (32)word #
     (64)word #
     (64)word #
     ((64)word -> byte) #
     (ppc64_event list))`);;

(* Component lenses for state projection *)
let gprs = new_definition `gprs ((g, v, cr, pc, lr, m, e):ppc64state) = g`;;
let vregs = new_definition `vregs ((g, v, cr, pc, lr, m, e):ppc64state) = v`;;
let cr_reg = new_definition `cr_reg ((g, v, cr, pc, lr, m, e):ppc64state) = cr`;;
let pc_reg = new_definition `pc_reg ((g, v, cr, pc, lr, m, e):ppc64state) = pc`;;
let lr_reg = new_definition `lr_reg ((g, v, cr, pc, lr, m, e):ppc64state) = lr`;;
let mem_reg = new_definition `mem_reg ((g, v, cr, pc, lr, m, e):ppc64state) = m`;;
let ppc64_events = new_definition `ppc64_events ((g, v, cr, pc, lr, m, e):ppc64state) = e`;;

(* State readers *)
let read_gpr = new_definition `read_gpr r (s:ppc64state) = (gprs s) r`;;
let read_vreg = new_definition `read_vreg v (s:ppc64state) = (vregs s) v`;;
let read_cr = new_definition `read_cr (s:ppc64state) = cr_reg s`;;
let read_pc = new_definition `read_pc (s:ppc64state) = pc_reg s`;;
let read_lr = new_definition `read_lr (s:ppc64state) = lr_reg s`;;

(* State writers *)
let write_gpr = new_definition
  `write_gpr r (w:(64)word) ((g, v, cr, pc, lr, m, e):ppc64state) : ppc64state =
     ((\x. if x = r then w else g x), v, cr, pc, lr, m, e)`;;

let write_vreg = new_definition
  `write_vreg vr (w:(128)word) ((g, v, cr, pc, lr, m, e):ppc64state) : ppc64state =
     (g, (\x. if x = vr then w else v x), cr, pc, lr, m, e)`;;

let write_cr = new_definition
  `write_cr (w:(32)word) ((g, v, cr, pc, lr, m, e):ppc64state) : ppc64state =
     (g, v, w, pc, lr, m, e)`;;

let write_pc = new_definition
  `write_pc (w:(64)word) ((g, v, cr, pc, lr, m, e):ppc64state) : ppc64state =
     (g, v, cr, w, lr, m, e)`;;

let write_lr = new_definition
  `write_lr (w:(64)word) ((g, v, cr, pc, lr, m, e):ppc64state) : ppc64state =
     (g, v, cr, pc, w, m, e)`;;

let append_event = new_definition
  `append_event ev ((g, v, cr, pc, lr, m, e):ppc64state) : ppc64state =
     (g, v, cr, pc, lr, m, APPEND e [ev])`;;

(* Memory Readers & Writers (Little-Endian) *)
let read_mem8 = new_definition
  `read_mem8 (addr:(64)word) (s:ppc64state) = (mem_reg s) addr`;;

let read_mem32 = new_definition
  `read_mem32 (addr:(64)word) (s:ppc64state) =
     word_join (mem_reg s (word_add addr (word 3)))
    (word_join (mem_reg s (word_add addr (word 2)))
    (word_join (mem_reg s (word_add addr (word 1)))
               (mem_reg s addr)))`;;

let read_mem64 = new_definition
  `read_mem64 (addr:(64)word) (s:ppc64state) =
     word_join (read_mem32 (word_add addr (word 4)) s) (read_mem32 addr s)`;;

let read_mem128 = new_definition
  `read_mem128 (addr:(64)word) (s:ppc64state) =
     word_join (read_mem64 (word_add addr (word 8)) s) (read_mem64 addr s)`;;

let write_mem8 = new_definition
  `write_mem8 (addr:(64)word) (b:byte) ((g, v, cr, pc, lr, m, e):ppc64state) : ppc64state =
     (g, v, cr, pc, lr, (\a. if a = addr then b else m a), e)`;;

let write_mem64 = new_definition
  `write_mem64 (addr:(64)word) (w:(64)word) (s:ppc64state) : ppc64state =
     write_mem8 (word_add addr (word 7)) (word_subword w (56,8))
    (write_mem8 (word_add addr (word 6)) (word_subword w (48,8))
    (write_mem8 (word_add addr (word 5)) (word_subword w (40,8))
    (write_mem8 (word_add addr (word 4)) (word_subword w (32,8))
    (write_mem8 (word_add addr (word 3)) (word_subword w (24,8))
    (write_mem8 (word_add addr (word 2)) (word_subword w (16,8))
    (write_mem8 (word_add addr (word 1)) (word_subword w (8,8))
    (write_mem8 addr (word_subword w (0,8)) s)))))))`;;

let write_mem128 = new_definition
  `write_mem128 (addr:(64)word) (w:(128)word) (s:ppc64state) : ppc64state =
     write_mem64 (word_add addr (word 8)) (word_subword w (64,64))
    (write_mem64 addr (word_subword w (0,64)) s)`;;
