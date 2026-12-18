(* ========================================================================= *)
(* Instruction AST and 32-bit Binary Decoder for PowerPC64LE                 *)
(* ========================================================================= *)

(* Instruction AST covering scalar and AltiVec/VSX instructions *)
let ppc64_instruction = define_type
  "ppc64_instruction =
     (* Scalar arithmetic and logic *)
       PPC_ADD     ppc64_reg ppc64_reg ppc64_reg
     | PPC_ADDI    ppc64_reg ppc64_reg ((16)word)
     | PPC_SUBF    ppc64_reg ppc64_reg ppc64_reg
     | PPC_MULLD   ppc64_reg ppc64_reg ppc64_reg
     | PPC_SRDI    ppc64_reg ppc64_reg num
     | PPC_SLDI    ppc64_reg ppc64_reg num

     (* Memory access *)
     | PPC_LD      ppc64_reg ppc64_reg ((16)word)
     | PPC_STD     ppc64_reg ppc64_reg ((16)word)
     | PPC_STDU    ppc64_reg ppc64_reg ((16)word)
     | PPC_LXVD2X  ppc64_vreg ppc64_reg ppc64_reg
     | PPC_STXVD2X ppc64_vreg ppc64_reg ppc64_reg

     (* Vector AltiVec / VSX SIMD operations *)
     | PPC_VADDUWM ppc64_vreg ppc64_vreg ppc64_vreg
     | PPC_VSUBUWM ppc64_vreg ppc64_vreg ppc64_vreg
     | PPC_VMULUWM ppc64_vreg ppc64_vreg ppc64_vreg
     | PPC_VMULEUW ppc64_vreg ppc64_vreg ppc64_vreg
     | PPC_VMULOUW ppc64_vreg ppc64_vreg ppc64_vreg
     | PPC_VMRGEW  ppc64_vreg ppc64_vreg ppc64_vreg
     | PPC_VMRGOW  ppc64_vreg ppc64_vreg ppc64_vreg
     | PPC_VSPLTW  ppc64_vreg ppc64_vreg num
     | PPC_XXPERMDI ppc64_vreg ppc64_vreg ppc64_vreg num

     (* Special register & control flow *)
     | PPC_MFLR    ppc64_reg
     | PPC_MTLR    ppc64_reg
     | PPC_BLR
     | PPC_B       ((24)word)
     | PPC_INVALID";;

(* 32-bit Machine Code Decoder *)
let ppc64_decode = new_definition
  `ppc64_decode (w:(32)word) =
     let op   = val (word_ushr w 26) in
     let rt_d = ppc64_reg_of_num  (val (word_and (word_ushr w 21) (word 31))) in
     let ra   = ppc64_reg_of_num  (val (word_and (word_ushr w 16) (word 31))) in
     let rb   = ppc64_reg_of_num  (val (word_and (word_ushr w 11) (word 31))) in
     let vt_d = ppc64_vreg_of_num (val (word_and (word_ushr w 21) (word 31))) in
     let va   = ppc64_vreg_of_num (val (word_and (word_ushr w 16) (word 31))) in
     let vb   = ppc64_vreg_of_num (val (word_and (word_ushr w 11) (word 31))) in

     (* Opcode 31: Primary XO-form and X-form extensions *)
     if op = 31 then
       let xo = val (word_and (word_ushr w 1) (word 1023)) in
       if xo = 266 then PPC_ADD rt_d ra rb
       else if xo = 40  then PPC_SUBF rt_d ra rb
       else if xo = 233 then PPC_MULLD rt_d ra rb
       else if xo = 841 then PPC_LXVD2X vt_d ra rb
       else if xo = 969 then PPC_STXVD2X vt_d ra rb
       else if xo = 339 then
         let spr = val (word_and (word_ushr w 11) (word 1023)) in
         if spr = 256 then PPC_MFLR rt_d else PPC_INVALID
       else if xo = 467 then
         let spr = val (word_and (word_ushr w 11) (word 1023)) in
         if spr = 256 then PPC_MTLR rt_d else PPC_INVALID
       else PPC_INVALID

     (* Opcode 4: Vector (AltiVec / VSX) *)
     else if op = 4 then
       let vxo = val (word_and w (word 2047)) in
       if vxo = 64   then PPC_VADDUWM vt_d va vb
       else if vxo = 1088 then PPC_VSUBUWM vt_d va vb
       else if vxo = 136  then PPC_VMULUWM vt_d va vb
       else if vxo = 8    then PPC_VMULEUW vt_d va vb
       else if vxo = 138  then PPC_VMULOUW vt_d va vb
       else if vxo = 1932 then PPC_VMRGEW vt_d va vb
       else if vxo = 1676 then PPC_VMRGOW vt_d va vb
       else if vxo = 780  then PPC_VSPLTW vt_d va (val (word_and (word_ushr w 11) (word 3)))
       else PPC_INVALID

     (* Opcode 60: VSX Permute Doubleword *)
     else if op = 60 then
       let dm = val (word_and (word_ushr w 8) (word 3)) in
       PPC_XXPERMDI vt_d va vb dm

     (* Opcode 14: ADDI / LI *)
     else if op = 14 then
       PPC_ADDI rt_d ra (word_zx (word_and w (word 65535)))

     (* Opcode 58: LD / STD / STDU *)
     else if op = 58 then
       let ds = word_and w (word 65532) in
       let xo = val (word_and w (word 3)) in
       if xo = 0 then PPC_LD rt_d ra (word_zx ds)
       else if xo = 1 then PPC_STDU rt_d ra (word_zx ds)
       else PPC_INVALID

     (* Opcode 19: Branch to Link Register (BLR) *)
     else if op = 19 then PPC_BLR
     else PPC_INVALID`;;
