(* ========================================================================= *)
(* Machine Code Bytecode Extraction Utility for PPC64LE                      *)
(* ========================================================================= *)

needs "mldsa_native/ppc64le/proofs/base.ml";;

let get_uint32_le (bytes: int list) (offset: int) : int =
  let b0 = List.nth bytes offset in
  let b1 = List.nth bytes (offset + 1) in
  let b2 = List.nth bytes (offset + 2) in
  let b3 = List.nth bytes (offset + 3) in
  b0 lor (b1 lsl 8) lor (b2 lsl 16) lor (b3 lsl 24);;

let print_literal_from_elf (file: string) =
  let bs = load_elf_contents file in
  let total_bytes = List.length bs in
  let num_instructions = total_bytes / 4 in
  let output = Buffer.create (num_instructions * 64) in
  Buffer.add_string output "[\n";
  for i = 0 to num_instructions - 1 do
    let opcode = get_uint32_le bs (4 * i) in
    let word_term = mk_comb (`word:num->(32)word`, mk_numeral (Num.num_of_int opcode)) in
    let decoded_instr = ppc64_decode word_term in
    let separator = if i + 1 = num_instructions then "" else ";" in
    Printf.bprintf output "  0x%08x%s       (* %s *)\n"
      opcode separator (string_of_term decoded_instr)
  done;
  Buffer.add_string output "];;\n";
  print_string (Buffer.contents output);;

let dump_kernel (name: string) =
  let path = "ppc64le/mldsa/" ^ name ^ ".o" in
  print_string ("=== bytecode start: " ^ path ^ " ===\n");
  print_literal_from_elf path;
  print_string "==== bytecode end =====================================\n\n";;

dump_kernel "mldsa_ntt_ppc64le_asm";;
dump_kernel "mldsa_intt_ppc64le_asm";;
dump_kernel "mldsa_pointwise_ppc64le_asm";;
dump_kernel "mldsa_pointwise_acc_l4_ppc64le_asm";;
dump_kernel "mldsa_pointwise_acc_l5_ppc64le_asm";;
dump_kernel "mldsa_pointwise_acc_l7_ppc64le_asm";;
