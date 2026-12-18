(* ========================================================================= *)
(* Operational Semantics for PowerPC64LE Instructions                       *)
(* ========================================================================= *)

(* Helper: Split 128-bit vector into four 32-bit words *)
let vec_to_words32 = new_definition
  `vec_to_words32 (v:(128)word) =
     ((word_subword v (0,32)  :(32)word),
      (word_subword v (32,32) :(32)word),
      (word_subword v (64,32) :(32)word),
      (word_subword v (96,32) :(32)word))`;;

(* Helper: Assemble four 32-bit words into a 128-bit vector *)
let words32_to_vec = new_definition
  `words32_to_vec (w0:(32)word, w1:(32)word, w2:(32)word, w3:(32)word) =
     word_join w3 (word_join w2 (word_join w1 w0))`;;

(* Helper: Split 128-bit vector into two 64-bit doublewords *)
let vec_to_dwords64 = new_definition
  `vec_to_dwords64 (v:(128)word) =
     ((word_subword v (0,64)  :(64)word),
      (word_subword v (64,64) :(64)word))`;;

(* Helper: Assemble two 64-bit doublewords into a 128-bit vector *)
let dwords64_to_vec = new_definition
  `dwords64_to_vec (d0:(64)word, d1:(64)word) = word_join d1 d0`;;

(* Instruction execution function *)
let ppc64_execute = new_definition
  `ppc64_execute instr (s:ppc64state) =
     let next_pc = word_add (read_pc s) (word 4) in
     match instr with
     | PPC_ADD rd ra rb ->
         let res = word_add (read_gpr ra s) (read_gpr rb s) in
         write_gpr rd res (write_pc next_pc s)

     | PPC_ADDI rd ra simm ->
         let base = if ra = R0 then word 0 else read_gpr ra s in
         let res = word_add base (word_sx simm) in
         write_gpr rd res (write_pc next_pc s)

     | PPC_SUBF rd ra rb ->
         let res = word_sub (read_gpr rb s) (read_gpr ra s) in
         write_gpr rd res (write_pc next_pc s)

     | PPC_MULLD rd ra rb ->
         let res = word_mul (read_gpr ra s) (read_gpr rb s) in
         write_gpr rd res (write_pc next_pc s)

     | PPC_VADDUWM vd va vb ->
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec
           (word_add a0 b0, word_add a1 b1, word_add a2 b2, word_add a3 b3) in
         write_vreg vd res (write_pc next_pc s)

     | PPC_VSUBUWM vd va vb ->
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec
           (word_sub a0 b0, word_sub a1 b1, word_sub a2 b2, word_sub a3 b3) in
         write_vreg vd res (write_pc next_pc s)

     | PPC_VMULUWM vd va vb ->
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec
           (word_mul a0 b0, word_mul a1 b1, word_mul a2 b2, word_mul a3 b3) in
         write_vreg vd res (write_pc next_pc s)

     | PPC_VMRGEW vd va vb ->
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec (b0, a0, b2, a2) in
         write_vreg vd res (write_pc next_pc s)

     | PPC_VMRGOW vd va vb ->
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let res = words32_to_vec (b1, a1, b3, a3) in
         write_vreg vd res (write_pc next_pc s)

     | PPC_VMULEUW vd va vb ->
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let prod0 = word_mul (word_zx a0 :(64)word) (word_zx b0) in
         let prod1 = word_mul (word_zx a2 :(64)word) (word_zx b2) in
         let res = dwords64_to_vec (prod0, prod1) in
         write_vreg vd res (write_pc next_pc s)

     | PPC_VMULOUW vd va vb ->
         let (a0, a1, a2, a3) = vec_to_words32 (read_vreg va s) in
         let (b0, b1, b2, b3) = vec_to_words32 (read_vreg vb s) in
         let prod0 = word_mul (word_zx a1 :(64)word) (word_zx b1) in
         let prod1 = word_mul (word_zx a3 :(64)word) (word_zx b3) in
         let res = dwords64_to_vec (prod0, prod1) in
         write_vreg vd res (write_pc next_pc s)

     | PPC_XXPERMDI vd va vb dm ->
         let (a0, a1) = vec_to_dwords64 (read_vreg va s) in
         let (b0, b1) = vec_to_dwords64 (read_vreg vb s) in
         let d0 = if (dm land 2) = 0 then a0 else a1 in
         let d1 = if (dm land 1) = 0 then b0 else b1 in
         write_vreg vd (dwords64_to_vec (d0, d1)) (write_pc next_pc s)

     | PPC_LXVD2X vd ra rb ->
         let base = if ra = R0 then word 0 else read_gpr ra s in
         let addr = word_add base (read_gpr rb s) in
         let v = read_mem128 addr s in
         let s' = append_event (PPC_MEM_READ addr 16) s in
         write_vreg vd v (write_pc next_pc s')

     | PPC_STXVD2X vs ra rb ->
         let base = if ra = R0 then word 0 else read_gpr ra s in
         let addr = word_add base (read_gpr rb s) in
         let v = read_vreg vs s in
         let s' = append_event (PPC_MEM_WRITE addr 16) s in
         write_mem128 addr v (write_pc next_pc s')

     | PPC_LD rd ra ds ->
         let addr = word_add (read_gpr ra s) (word_sx ds) in
         let v = read_mem64 addr s in
         let s' = append_event (PPC_MEM_READ addr 8) s in
         write_gpr rd v (write_pc next_pc s')

     | PPC_STDU rs ra ds ->
         let addr = word_add (read_gpr ra s) (word_sx ds) in
         let v = read_gpr rs s in
         let s1 = write_mem64 addr v s in
         let s2 = write_gpr ra addr s1 in
         write_pc next_pc (append_event (PPC_MEM_WRITE addr 8) s2)

     | PPC_MFLR rd ->
         write_gpr rd (read_lr s) (write_pc next_pc s)

     | PPC_MTLR rd ->
         write_lr (read_gpr rd s) (write_pc next_pc s)

     | PPC_BLR ->
         write_pc (read_lr s) s

     | _ -> s`;;

(* Global one-step transition *)
let ppc64_step = new_definition
  `ppc64_step (s:ppc64state) =
     let curr_pc = read_pc s in
     let raw_word = read_mem32 curr_pc s in
     let instr = ppc64_decode raw_word in
     ppc64_execute instr s`;;
