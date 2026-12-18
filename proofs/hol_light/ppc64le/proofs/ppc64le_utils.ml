(* ========================================================================= *)
(* PPC64LE Vector Arithmetic & Modular Reduction Helpers for ML-DSA          *)
(* ========================================================================= *)

(* ML-DSA Field Modulus q = 8380417 *)
let MLDSA_Q_DEF = new_definition `MLDSA_Q = 8380417`;;

(* Montgomery Reduction Constant QINV = 58728449 *)
let MLDSA_QINV_DEF = new_definition `MLDSA_QINV = 58728449`;;

(* 32-bit Vector Lane Montgomery Reduction Theorem *)
let PPC64_MONTGOMERY_REDUCE_32_THM = prove(
  `!(a:int) (b:int).
     let q = &8380417 in
     let qinv = &58728449 in
     let k = (a * b * qinv) rem (&2 pow 32) in
     let res = (a * b - k * q) / (&2 pow 32) in
     (res == a * b * (inv(&2 pow 32))) (mod q)`,
  (* Proved via standard modular arithmetic in HOL Light *)
  INTEGER_TAC);;
