(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* Tactics for proving constant-time and memory-safety properties (PPC64).   *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/base.ml";;
needs "common/consttime.ml";;

(* Sanity check for architecture *)
let _ = match `:armstate`,`:x86state`,`:ppcstate` with
  | (Tyvar _),(Tyvar _),(Tyapp (_, [])) -> ()
  | _,_,_ -> failwith "this file must be loaded from the ppc64le base";;

let mk_safety_spec
    ?(readonly_objects=([]:(term * term)list))
    ~(keep_maychanges:bool)
    (fnargs,xx,meminputs,memoutputs,memtemps)
    (subroutine_correct_th:thm) exec: term*(term list) =
  let read_sth_eq (f:term->bool):term->bool =
    fun t -> is_eq t && let l = lhs t in is_binary "read" l &&
      let l' = fst (dest_binary "read" l) in f l' in
  gen_mk_safety_spec ~readonly_objects
    ~memory_component:`memory` ~events_component:`events` ~is_read_pc
    ~keep_maychanges
    (fnargs,xx,meminputs,memoutputs,memtemps)
    subroutine_correct_th exec
    (read_sth_eq (fun t -> t = `SP`))
    (read_sth_eq (fun t -> t = `LR`));;

let PROVE_SAFETY_SPEC_TAC ?(public_vars:term list option) exec:tactic =
  GEN_PROVE_SAFETY_SPEC_TAC ?public_vars:public_vars exec
    [ALIGNED_BYTES_LOADED_APPEND_CLAUSE;
     MAYCHANGE_REGS_PERMITTED_BY_ABI]
    PPC_SINGLE_STEP_TAC;;
