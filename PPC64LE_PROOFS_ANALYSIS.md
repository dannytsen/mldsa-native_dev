# Analysis of PPC64LE Proofs and Current State

This document describes the state of the HOL Light proof effort for the PowerPC 64-bit Little-Endian (`ppc64le`) port in **mldsa-native**, under `proofs/hol_light/ppc64le/`. It also records why the proofs are built the way they are, so that the remaining five routines can be finished without rediscovering the same problems.

**Bottom line:** `mldsa_pointwise` is fully proved: `CORRECT`, `SUBROUTINE_CORRECT` and `SUBROUTINE_SAFE`, with no `CHEAT_TAC`, and `check_axioms ()` is clean in a fresh HOL Light run. The other five routines (NTT, INTT and the three `pointwise_acc` variants) have their statements ported to the new framework but their proofs are still `CHEAT_TAC` stubs.

---

## 1. Background

### 1.1. What is being proved

mldsa-native is a C implementation of ML-DSA (FIPS 204). Its hot loops (NTT, inverse NTT, pointwise multiplication in the NTT domain, and the vector pointwise multiply-accumulate for L = 4, 5, 7) have hand-written assembly backends for several architectures. The `ppc64le` backend uses VSX/AltiVec vector instructions.

For the other architectures (`aarch64`, `x86_64`, `riscv32`) the repository already contains HOL Light proofs of the assembly. For each routine they prove two things:

- **Functional correctness** (`..._SUBROUTINE_CORRECT`). Given the preconditions of the C contract (input bounds, non-overlap, alignment), the routine returns to its caller, writes only the permitted memory and registers, and every output coefficient is congruent to the mathematical specification modulo q = 8380417 and satisfies the stated bound.
- **Constant-time and memory safety** (`..._SUBROUTINE_SAFE`). The sequence of memory accesses and branches (the "event trace") is a function of the public inputs only, and every access stays inside the declared input, output and stack regions.

The `ppc64le` port aims at the same two statements per routine, 12 theorems in total. The proofs are done on the machine code itself (the bytes of the assembled `.o`), not on the assembly source.

### 1.2. Why the proofs were restructured

The first version of the ppc64le proofs used a custom machine model: `state.ml`, `semantics.ml`, `step.ml` and `subroutines.ml`, with its own `ppc64_ensures` triple, its own stepping tactic and its own footprint algebra. That approach had three problems:

1. **Every proof would have had to carry its own machinery.** The other architectures get symbolic execution, frame reasoning, non-overlap reasoning and the safety proof from shared s2n-bignum files. A custom model meant reimplementing all of that and keeping it sound.
2. **The proofs would not have looked like the other architectures.** The goal is for a ppc64le proof to read like the aarch64 and x86 ones: a short setup, a call into shared stepping tactics, and a short arithmetic tail.
3. **The model could not be used with the shared constant-time machinery** (`mk_safety_spec`, `PROVE_SAFETY_SPEC_TAC`), which expects the s2n state-component style.

The model was therefore rewritten as a native s2n-bignum backend, in the same shape as the RISC-V one. All reusable execution, frame and memory-safety automation now lives in the backend files, and the per-routine files only contain bytecode, statements, and the routine-specific arithmetic.

---

## 2. Status Dashboard

| Component / Layer | Status | Notes |
| :--- | :---: | :--- |
| PPC64LE vector assembly | Done | 6 routines in `mldsa/*.S`, assembled to `mldsa/*.o`. |
| State and semantics (`instruction.ml`) | Done for the instruction set used | `define_auto_record_type` state, relational instruction semantics. |
| Decoder (`decode.ml`) | Done for the instruction set used | Bit-pattern decoder, per-instruction decode theorems, ELF loader. |
| Stepping / ABI glue (`ppc.ml`) | Done | `PPC_*_STEP_TAC`, ABI frame, return-address tactic for routines without a stack frame. |
| Constant-time wrappers (`consttime.ml`) | Done, used by pointwise | `mk_safety_spec`, `PROVE_SAFETY_SPEC_TAC`. |
| Signatures (`subroutine_signatures.ml`) | Done | One entry per routine, input / output buffers for the safety spec. |
| Shared lemmas (`ppc64le_utils.ml`) | Done for pointwise | About 110 lines. See section 5. |
| `mldsa_pointwise` | **Proved** | `CORRECT`, `SUBROUTINE_CORRECT`, `SUBROUTINE_SAFE`. No `CHEAT_TAC`. |
| `mldsa_pointwise_acc_l4/l5/l7` | Statements only | Ported to the new syntax, proofs are `CHEAT_TAC`. `acc_l4` was loaded against the new backend; `l5` and `l7` were not. |
| `mldsa_ntt`, `mldsa_intt` | Statements only | Ported to the new syntax, proofs are `CHEAT_TAC`. Not yet loaded against the new backend. `NOP` may need decoding, see section 8. |
| Build integration | Not done | Not listed in `proofs/hol_light/deps.yml`, `bind.yml` or `scripts/deps` (`ARCHS` does not include ppc64le). No `hol_trace` entries. |
| ABI conformance harnesses | Done | `test/abicheck/ppc64le/`. Run-time checks, not proofs. |

---

## 3. Architecture of the proof framework

### 3.1. File layout (`proofs/hol_light/ppc64le/proofs/`)

| File | Role |
| :--- | :--- |
| `base.ml` | Loads the s2n-bignum common files in the usual order, then `instruction.ml`, `decode.ml`, `ppc.ml`, and `common/wordlist.ml`. Every proof file starts from this. |
| `instruction.ml` | The `ppcstate` record, register components, and the semantics of each modelled instruction as a relational state update. |
| `decode.ml` | `decode` (bit-pattern matcher), `DECODE_CONV`, `ppc_decode`, `PPC_DECODES_THM`, `PPC_MK_EXEC_RULE`, and the ELF64 loader `define_assert_from_elf`. |
| `ppc.ml` | Symbolic-execution tactics and ABI definitions. |
| `consttime.ml` | Wrappers for the shared constant-time machinery. |
| `subroutine_signatures.ml` | Buffer descriptions that `mk_safety_spec` uses to build the safety statement. |
| `ppc64le_utils.ml` | Routine-independent lemmas and tactics (Montgomery reduction, 128-bit memory merging, SIMD simplification). |
| `mldsa_*_ppc64le_asm.ml` | One file per routine: bytecode, `..._EXEC`, `CORRECT`, `SUBROUTINE_CORRECT`, `SUBROUTINE_SAFE`. |
| `dump_bytecode.ml` | Dumps the `.text` of each `.o` as a hex list. Used by `make update_bytecode`. |

### 3.2. State (`instruction.ml`)

`ppcstate` is `{PC; CTR; LR; gprs; vsregs; memory; events}`.

- `gprs` holds `R0`..`R31` as `int64`. `vsregs` holds `VS0`..`VS63` as `int128`. AltiVec `VR n` is `VS(32+n)`.
- Components are `R0`..`R31`, `VS0`..`VS63` and `ZEROREG = rvalue (word 0)`. The decoder maps `RA = 0` to `ZEROREG` for instructions where the ISA says "RA = 0 means the value 0" (`addi`, the indexed loads and stores).
- `memory` is byte-addressed little-endian, so `bytes32`, `bytes64` and `bytes128` reads work as on the other architectures.
- `events` is the trace used by the safety proof: `EventLoad (addr, size)`, `EventStore (addr, size)` and `EventJump (src, dst, taken)`.
- Helpers `lane32`, `pack32`, `dword64`, `pack64` project and rebuild 32-bit lanes and 64-bit doublewords in a 128-bit register. The effective address is `word_add (read rb s) (read ra s)`, base first. That ordering matters: it fixed a failure in non-overlap reasoning.

**Instructions modelled:** `ADDI`, `ORI`, `OR`, `MFLR`, `MTLR`, `MTCTR`, `LD`, `STD`, `STDU`, `LVX`, `LXVDX`, `STXVDX`, `VOR`, `VADDUWM`, `VSUBUWM`, `VADDUDM`, `VSUBUDM`, `VMULESW`, `VMULOSW`, `VMRGEW`, `VMRGOW`, `XXPERMDI`, `BDNZ`, `BLR`. This is the census of the six routines.

**Deliberately not modelled:** the condition register (CR). None of the routines read it, and `bdnz` only uses CTR.

### 3.3. Decoding and code loading (`decode.ml`)

The routine's bytes are read from the assembled object file with `define_assert_from_elf`, which checks that the hex word list written in the proof file is exactly the little-endian content of `.text`. A mismatch fails at load time, so the checked-in list cannot drift from the binary. The loader rejects objects with relocations or a `.text` whose size is not a multiple of 4.

`PPC_MK_EXEC_RULE` turns the byte list into one decode theorem per instruction, plus the code length. It took about 17 seconds for the 60-instruction pointwise routine. Six decoder self-tests (`PPC_DECODE_TESTS`) run at load time.

### 3.4. Stepping and ABI (`ppc.ml`)

- Stepping: `PPC_STEP_TAC`, `PPC_STEPS_TAC`, `PPC_SINGLE_STEP_TAC` and `PPC_BIGSTEP_TAC`, plus `PPC_CONV`, which unfolds the instruction semantics including `lane32`, `pack32`, `dword64` and `pack64`.
- ABI definitions: `SP = R1`, `C_ARGUMENTS` (`R3`..`R10`), `C_RETURN`, `MODIFIABLE_GPRS` (`R0`, `R3`..`R12`), `MODIFIABLE_VSRS` (`VS0`..`VS51`), and `MAYCHANGE_REGS_PERMITTED_BY_ABI`, which covers `PC`, `CTR`, those GPRs and VSRs, and `events`.
- `PPC_ADD_RETURN_NOSTACK_TAC` lifts a "run to the `blr`" core theorem to a subroutine theorem that returns to `returnaddress`.
- **Not written yet:** `PPC_ADD_RETURN_STACK_TAC`, the counterpart that handles a stack frame (as in `ARM_ADD_RETURN_STACK_TAC`). NTT, INTT and `acc_l4/l5/l7` allocate a frame with `stdu`, so they need it, or a hand-written equivalent.

#### Design decision: `LR` is not in the permitted frame

`MAYCHANGE_REGS_PERMITTED_BY_ABI` does not list `LR`. `blr` only reads `LR`, and a routine that does not use `mflr`/`mtlr` never writes it. ARM treats `X30` the same way. If `LR` is in the frame, the core theorem existentially frees it, the wrapper can no longer prove `read PC = returnaddress`, and the subroutine proof is left with an unsolvable goal `read PC s2 = returnaddress`. This was the last blocker for `SUBROUTINE_CORRECT` of pointwise.

The consequence for routines that use a frame: they do write `LR` (`mflr r0` ... `mtlr r0`) and restore it before `blr`, so their frame statement will need to account for that in the stack-frame tactic rather than through the permitted-by-ABI list.

### 3.5. Constant-time wrappers (`consttime.ml`)

`mk_safety_spec` and `PROVE_SAFETY_SPEC_TAC` instantiate the generic s2n machinery with the ppc64le memory and event components, `PC` as program counter, `SP` as stack pointer and `LR` as return address, and `PPC_SINGLE_STEP_TAC` as the stepper. `SUBROUTINE_SAFE` for pointwise proves in about 67 seconds.

---

## 4. The pointwise proof

`mldsa_pointwise` multiplies two polynomials coefficient by coefficient in the NTT domain with Montgomery reduction. The machine code is 60 instructions:

- 8-instruction prologue: set up the constants (`qdata` vectors) and load CTR with 16.
- A 51-instruction loop body that processes 16 coefficients per iteration and ends in `bdnz`.
- `blr` at instruction 59. The routine has no stack frame.

### 4.1. Strategy

The loop has a constant trip count of 16, so the proof does not use a loop invariant. It sets CTR to a concrete 16, steps the whole routine symbolically (8 + 16 x 51 = **824 steps**, about 0.4 s each) and then reasons about the final memory. The aarch64 pointwise proof does the same thing: it unrolls its counted loop and steps through all 679 instructions with `ARM_STEPS_TAC`. The proof body is:

1. Setup, as aarch64: generalize the variables, rewrite ABI and non-overlap facts, `ENSURES_INIT_TAC`, merge the 32-bit input reads into 128-bit reads (`MEMORY_128_FROM_32_TAC`), drop irrelevant assumptions.
2. Step all 824 instructions with `PPC_STEPS_TAC` and `PPC_SIMD_SIMPLIFY_TAC`.
3. `ENSURES_FINAL_STATE_TAC`, then split the output memory reads per lane (`READ_MEMORY_SPLIT_CONV`, `SIMD_SIMPLIFY_CONV`).
4. Rewrite the reduction to the shared `arm_mldsa_pointwise_montred` form (`PPC_MONTRED_EQ_ARM`) and discharge each lane with `PPC_POINTWISE_LANE`.

### 4.2. Pitfalls found

- `MATCH_MP_TAC PPC_POINTWISE_LANE` fails with "No match" because of the let-bound shape of the goal. Use `MP_TAC (SPECL [...] PPC_POINTWISE_LANE)` and `ASM_SIMP_TAC[]` per lane.
- `MP_TAC (SPEC_ALL ...)` followed by `ASM_SIMP_TAC` hangs at 100% CPU. Always instantiate explicitly.
- `BITBLAST_TAC` on 64-bit multiplication does not terminate in practice. The lemmas use explicit rewrites and `WORD_BLAST` with fully annotated word widths.
- A full cold run takes 20+ minutes: about 3 minutes for the base load, about 4 for `mldsa_specs.ml`, about 10 for the 824-step simulation, and 1 to 2 for the safety proof.

### 4.3. Specification of the proved theorem

```
!a b qdata x y pc.
  nonoverlapping (word pc, LENGTH mldsa_pointwise_mc) (a, 1024) /\
  nonoverlapping (a, 1024) (b, 1024) /\
  nonoverlapping (a, 1024) (qdata, 32)
  ==> ensures ppc
       (pre:  code loaded, PC = pc, a/b/qdata in R3/R4/R5,
              qdata holds q = 8380417 and qinv = 58728449 (as bytes32 reads),
              |x i| <= 94279697, |y i| <= 94279697,
              a[i] = x i, b[i] = y i)
       (post: PC = pc + 0xEC, and for every i < 256
              a[i] == mldsa_pointwise x y i (mod q) /\ |a[i]| <= 8380416)
       (MAYCHANGE_REGS_PERMITTED_BY_ABI ,, MAYCHANGE [memory :> bytes(a,1024)])
```

`SUBROUTINE_CORRECT` is the same with `read LR s = returnaddress` in the precondition and `read PC s = returnaddress` in the postcondition.

### 4.4. Differences from the earlier statement and from HEAD

These are intentional, and are the points a reviewer should check:

- **Both inputs are bounded by 94279697.** The previous statement bounded only `x` by 8380416. aarch64 and x86 bound both by 94279697, and the lane lemma needs both. Random testing (200k pairs plus extremes) found no counterexample for the old, looser `y`, so this is a proof requirement rather than a discovered bug, but it is a real strengthening of the precondition and has to match the C contract (`array_abs_bound(a, ..., 94279698)` and `array_abs_bound(b, ..., 94279698)` in `arith_native_ppc64le.h`, which is the same bound).
- **Extra non-overlap:** `nonoverlapping (a, 1024) (qdata, 32)`.
- **qdata constants** are stated as `bytes32` reads of the two constant vectors.
- **Exit PC** is `pc + 0xEC` (236), the address of the `blr`.
- **`blr`** emits an `EventJump`, which the safety proof uses.
- **CR** is not modelled.

---

## 5. Shared lemma library (`ppc64le_utils.ml`)

| Item | Purpose |
| :--- | :--- |
| `MEMORY_128_FROM_32_TAC` | Merge four `bytes32` reads into one `bytes128` read, for the vector loads. |
| `PPC_SIMD_SIMPLIFY_TAC` | Simplify a freshly derived 128-bit register fact. |
| `SX_MUL_LOW32` | Low 32 bits of a product of sign-extended words equal the 32-bit product. |
| `PPC_MONTRED_EQ_ARM`, `MONTRED64` | The PPC reduction sequence equals `arm_mldsa_pointwise_montred`. |
| `PPC_POINTWISE_LANE` | For one lane: congruence mod q and `abs(ival z) <= 8380416`, given both input bounds. |

Everything else that used to live in the custom model (read-over-write lemmas, code-stays-loaded lemmas, step composition) is now provided by the shared s2n-bignum files.

---

## 6. Bytecode format

Each proof file contains

```
let mldsa_pointwise_mc = define_assert_from_elf
  "mldsa_pointwise_mc" "ppc64le/mldsa/mldsa_pointwise_ppc64le_asm.o"
(*** BYTECODE START ***)
[
  0x7c202e99;  (* PPC_LXVDX VS33 R0 R5 *)
  ...
  0x4e800020  (* PPC_BLR *)
];;
(*** BYTECODE END ***)
```

The ELF path is relative to `proofs/hol_light/`. `make update_bytecode` (via `dump_bytecode.ml`) regenerates the list between the markers from the assembled `.o` files. The comments come from the dumper's own small decoder and are only a convenience; the authoritative decoder is `decode` in `decode.ml`. The hex lists produced by `dump_bytecode.ml` were compared with the checked-in lists for all six files and match exactly.

The older format `(mk_words [decimal ...])` was removed. It existed because HOL Light's term parser rejects comments inside a backquoted term; the new form is a plain OCaml list, so comments are allowed.

---

## 7. Routine status

| Routine | File | Theorems | State |
| :--- | :--- | :--- | :---: |
| Pointwise mul | `mldsa_pointwise_ppc64le_asm.ml` | `CORRECT`, `SUBROUTINE_CORRECT`, `SUBROUTINE_SAFE` | **Proved** |
| Pointwise mul-acc L=4 | `mldsa_pointwise_acc_l4_ppc64le_asm.ml` | `SUBROUTINE_CORRECT`, `SUBROUTINE_SAFE` | `CHEAT_TAC` |
| Pointwise mul-acc L=5 | `mldsa_pointwise_acc_l5_ppc64le_asm.ml` | `SUBROUTINE_CORRECT`, `SUBROUTINE_SAFE` | `CHEAT_TAC` |
| Pointwise mul-acc L=7 | `mldsa_pointwise_acc_l7_ppc64le_asm.ml` | `SUBROUTINE_CORRECT`, `SUBROUTINE_SAFE` | `CHEAT_TAC` |
| Forward NTT | `mldsa_ntt_ppc64le_asm.ml` | `SUBROUTINE_CORRECT`, `SUBROUTINE_SAFE` | `CHEAT_TAC` |
| Inverse NTT | `mldsa_intt_ppc64le_asm.ml` | `SUBROUTINE_CORRECT`, `SUBROUTINE_SAFE` | `CHEAT_TAC` |

Instruction counts: pointwise 60, `acc_l4` 177, `acc_l5` 203, `acc_l7` 255, NTT 4,544, INTT 5,521.

The `acc` routines allocate a 128-byte frame (`stdu`), save `VS52`..`VS57` with `stxvdx`, run a counted loop, restore, and return. NTT and INTT allocate a 352-byte frame, save `R14`..`R18` and `VS52`..`VS61`, are fully unrolled, and use `LVX` and `XXPERMDI` for the butterfly shuffles. They are the hardest.

The stub statements for the five unproved routines state the postcondition as `read PC s = returnaddress` plus the result bounds, with the stack region in the `MAYCHANGE`. They do not yet restate every precondition of the C contract. Since their proofs are `CHEAT_TAC` the statements can still change when the real proofs are written.

---

## 8. Known gaps and roadmap

### Gaps

1. **Five routines are unproved.** Their `CHEAT_TAC`s make `check_axioms` fail for those files.
2. **Only pointwise (and `acc_l4`) has been loaded against the new backend.** `acc_l5`, `acc_l7`, NTT and INTT have not been loaded since the migration.
3. **`NOP` is not decoded.** It appears twice in each of NTT and INTT. `NOP` is `ori 0,0,0` (`0x60000000`), which the `ORI` pattern should already cover; this needs confirming.
4. **`PPC_ADD_RETURN_STACK_TAC` is not written.** Needed for all five remaining routines.
5. **Semantics are not validated against hardware.** Lane and doubleword ordering for `lxvdx`, `stxvdx`, `vmulesw`, `vmulosw` and `vmrgew` on little-endian is consistent with the proved results, and the decoder was checked against `llvm-objdump` on all 10,760 instruction words, but no differential test against real hardware or `qemu-ppc64le` exists. This is recommended before relying on the proofs.
6. **Not in CI.** No `deps.yml` / `bind.yml` entries, `scripts/deps` `ARCHS` does not list ppc64le, and there are no `hol_trace` files. `make` targets could not be exercised in the last session because HOL Light was not on the path, so the Makefile changes are untested.
7. **No CBMC wrappers** in `proofs/cbmc/` binding the C entry points to the verified assembly.

### Suggested order

1. Load `acc_l5`, `acc_l7`, NTT and INTT against the new backend, add `NOP` if needed, and make all six files load together.
2. Write `PPC_ADD_RETURN_STACK_TAC` (model it on `ARM_ADD_RETURN_STACK_TAC`, with the callee-saved list `R14`..`R31`, `VS52`..`VS63` and the `LR` save/restore through `r0`).
3. Prove `acc_l4`, then reuse the pattern for `acc_l5` and `acc_l7`. They share the pointwise lane lemma and the counted-loop structure.
4. Prove NTT and INTT last.
5. Validate semantics against QEMU, add to `deps.yml` / `bind.yml` / `scripts/deps`, and generate `hol_trace` files.
6. Add CBMC wrappers.

---

## 9. How to rebuild and check

Each proof file is self-contained: it loads `ppc64le_utils.ml` (which loads `base.ml` and `common/mldsa_specs.ml`) and reads the `.o` from `ppc64le/mldsa/`.

```
cd proofs/hol_light/ppc64le
nix develop ../../..#hol_light-cross-ppc64le -c make mldsa/mldsa_pointwise_ppc64le_asm.correct
```

Expected for pointwise: it loads and proves with no errors, then `check_axioms` prints nothing. Expected for the other five routines: they load up to their `CHEAT_TAC`s, then `check_axioms` names them.

To check one file by hand in a HOL Light session started from `.imports/s2n_bignum`:

```
needs "mldsa_native/ppc64le/proofs/base.ml";;
needs "mldsa_native/common/mldsa_specs.ml";;
Sys.chdir "<repo>/proofs/hol_light";;   (* so the ELF path resolves *)
loadt "mldsa_native/ppc64le/proofs/mldsa_pointwise_ppc64le_asm.ml";;
check_axioms ();;
```

A cold run of pointwise takes 20+ minutes (section 4.2). The `.imports/mldsa_native` link points at the repository's `proofs/hol_light/` tree.
