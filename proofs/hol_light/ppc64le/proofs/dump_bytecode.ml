(* ========================================================================= *)
(* Machine Code Bytecode Extraction Utility for PPC64LE                      *)
(* ========================================================================= *)


let read_u16_le s off =
  (Char.code s.[off]) lor ((Char.code s.[off + 1]) lsl 8);;

let read_u32_le s off =
  (Char.code s.[off])
  lor ((Char.code s.[off + 1]) lsl 8)
  lor ((Char.code s.[off + 2]) lsl 16)
  lor ((Char.code s.[off + 3]) lsl 24);;

let read_u64_le s off =
  let lo = read_u32_le s off in
  let hi = read_u32_le s (off + 4) in
  lo lor (hi lsl 32);;

let load_elf_text_bytes (file: string) : int list =
  let ic = open_in_bin file in
  let len = in_channel_length ic in
  let buf = really_input_string ic len in
  close_in ic;
  if len < 64 || String.sub buf 0 4 <> "\x7fELF" then
    failwith ("Not a valid ELF file: " ^ file);
  let e_shoff     = read_u64_le buf 40 in
  let e_shentsize = read_u16_le buf 58 in
  let e_shnum     = read_u16_le buf 60 in
  let e_shstrndx  = read_u16_le buf 62 in
  let shstr_hdr   = e_shoff + (e_shstrndx * e_shentsize) in
  let shstr_off   = read_u64_le buf (shstr_hdr + 24) in
  let read_cstr off =
    let rec find_end i = if buf.[i] = '\000' then i else find_end (i + 1) in
    String.sub buf off (find_end off - off)
  in
  let rec find_text idx =
    if idx >= e_shnum then failwith (".text section not found in " ^ file);
    let sh_off   = e_shoff + (idx * e_shentsize) in
    let sh_name  = read_u32_le buf sh_off in
    let name     = read_cstr (shstr_off + sh_name) in
    if name = ".text" then
      let sec_off  = read_u64_le buf (sh_off + 24) in
      let sec_size = read_u64_le buf (sh_off + 32) in
      List.init sec_size (fun i -> Char.code buf.[sec_off + i])
    else
      find_text (idx + 1)
  in
  find_text 0;;

let get_uint32_le (bytes: int list) (offset: int) : int =
  let b0 = List.nth bytes offset in
  let b1 = List.nth bytes (offset + 1) in
  let b2 = List.nth bytes (offset + 2) in
  let b3 = List.nth bytes (offset + 3) in
  b0 lor (b1 lsl 8) lor (b2 lsl 16) lor (b3 lsl 24);;

let decode_ppc64_comment (w: int) : string =
  let op   = (w lsr 26) land 0x3f in
  let rt   = (w lsr 21) land 0x1f in
  let ra   = (w lsr 16) land 0x1f in
  let rb   = (w lsr 11) land 0x1f in
  let tx   = w land 1 in
  let ax   = (w lsr 2) land 1 in
  let bx   = (w lsr 1) land 1 in
  let reg n   = Printf.sprintf "R%d" n in
  let vreg n  = Printf.sprintf "VS%d" (32 + n) in
  let vsreg n = Printf.sprintf "VS%d" n in
  if w = 0x60000000 then "PPC_NOP"
  else if op = 31 then
    let xo = (w lsr 1) land 0x3ff in
    if xo = 266 then Printf.sprintf "PPC_ADD %s %s %s" (reg rt) (reg ra) (reg rb)
    else if xo = 40  then Printf.sprintf "PPC_SUBF %s %s %s" (reg rt) (reg ra) (reg rb)
    else if xo = 444 then Printf.sprintf "PPC_OR %s %s %s" (reg ra) (reg rt) (reg rb)
    else if xo = 233 then Printf.sprintf "PPC_MULLD %s %s %s" (reg rt) (reg ra) (reg rb)
    else if xo = 103 then Printf.sprintf "PPC_LVX %s %s %s" (vreg rt) (reg ra) (reg rb)
    else if xo = 844 then Printf.sprintf "PPC_LXVDX %s %s %s" (vsreg ((32 * tx) + rt)) (reg ra) (reg rb)
    else if xo = 972 then Printf.sprintf "PPC_STXVDX %s %s %s" (vsreg ((32 * tx) + rt)) (reg ra) (reg rb)
    else if xo = 339 && ((w lsr 11) land 0x3ff) = 256 then Printf.sprintf "PPC_MFLR %s" (reg rt)
    else if xo = 467 && ((w lsr 11) land 0x3ff) = 256 then Printf.sprintf "PPC_MTLR %s" (reg rt)
    else if xo = 467 && ((w lsr 11) land 0x3ff) = 288 then Printf.sprintf "PPC_MTCTR %s" (reg rt)
    else Printf.sprintf "PPC_INVALID (op=31, xo=%d, tx=%d)" xo tx
  else if op = 4 then
    let vxo = w land 0x7ff in
    if vxo = 128       then Printf.sprintf "PPC_VADDUWM %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 192  then Printf.sprintf "PPC_VADDUDM %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 1152 then Printf.sprintf "PPC_VSUBUWM %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 1216 then Printf.sprintf "PPC_VSUBUDM %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 137  then Printf.sprintf "PPC_VMULUWM %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 648  then Printf.sprintf "PPC_VMULEUW %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 136  then Printf.sprintf "PPC_VMULOUW %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 904  then Printf.sprintf "PPC_VMULESW %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 392  then Printf.sprintf "PPC_VMULOSW %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 900  then Printf.sprintf "PPC_VSRAW %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 1156 then Printf.sprintf "PPC_VOR %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 1932 then Printf.sprintf "PPC_VMRGEW %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 1676 then Printf.sprintf "PPC_VMRGOW %s %s %s" (vreg rt) (vreg ra) (vreg rb)
    else if vxo = 652  then Printf.sprintf "PPC_VSPLTW %s %s %d" (vreg rt) (vreg rb) ((w lsr 16) land 3)
    else Printf.sprintf "PPC_INVALID (op=4, vxo=%d)" vxo
  else if op = 60 then
    let dm = (w lsr 8) land 3 in
    Printf.sprintf "PPC_XXPERMDI %s %s %s %d"
      (vsreg ((32 * tx) + rt)) (vsreg ((32 * ax) + ra)) (vsreg ((32 * bx) + rb)) dm
  else if op = 14 then
    Printf.sprintf "PPC_ADDI %s %s (word 0x%04x)" (reg rt) (reg ra) (w land 0xffff)
  else if op = 24 then
    Printf.sprintf "PPC_ORI %s %s (word 0x%04x)" (reg ra) (reg rt) (w land 0xffff)
  else if op = 58 then
    let ds = w land 0xfffc in
    let xo = w land 3 in
    if xo = 0 then Printf.sprintf "PPC_LD %s %s (word 0x%04x)" (reg rt) (reg ra) ds
    else Printf.sprintf "PPC_INVALID (op=58, xo=%d)" xo
  else if op = 62 then
    let ds = w land 0xfffc in
    let xo = w land 3 in
    if xo = 0 then Printf.sprintf "PPC_STD %s %s (word 0x%04x)" (reg rt) (reg ra) ds
    else if xo = 1 then Printf.sprintf "PPC_STDU %s %s (word 0x%04x)" (reg rt) (reg ra) ds
    else Printf.sprintf "PPC_INVALID (op=62, xo=%d)" xo
  else if op = 16 && ((w lsr 21) land 0x1f) = 16 then
    Printf.sprintf "PPC_BDNZ (word 0x%04x)" (w land 0xfffc)
  else if w = 0x4e800020 then
    "PPC_BLR"
  else
    Printf.sprintf "PPC_INVALID (op=%d)" op;;

let print_literal_from_elf (file: string) =
  let bs = load_elf_text_bytes file in
  let total_bytes = List.length bs in
  let num_instructions = total_bytes / 4 in
  let output = Buffer.create (num_instructions * 64) in
  Buffer.add_string output "[\n";
  for i = 0 to num_instructions - 1 do
    let opcode = get_uint32_le bs (4 * i) in
    let comment = decode_ppc64_comment opcode in
    let separator = if i + 1 = num_instructions then "" else ";" in
    Printf.bprintf output "  0x%08x%s  (* %s *)\n" opcode separator comment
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

