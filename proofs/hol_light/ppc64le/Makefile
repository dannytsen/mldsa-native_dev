#############################################################################
# Copyright (c) The mldsa-native project authors
# SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
#############################################################################

.DEFAULT_GOAL := run_proofs

OSTYPE_RESULT=$(shell uname -s)
ARCHTYPE_RESULT=$(shell uname -m)

CROSS_PREFIX ?= powerpc64le-unknown-linux-gnu-
ARCHFLAGS = -mpower8 -maltivec -mvsx

ifeq ($(filter $(ARCHTYPE_RESULT),ppc64le powerpc64le),)
ifneq ($(shell command -v $(CROSS_PREFIX)as >/dev/null 2>&1 && echo yes),)
ASSEMBLE = $(CROSS_PREFIX)as $(ARCHFLAGS)
OBJDUMP = $(CROSS_PREFIX)objdump -d
STRIP = $(CROSS_PREFIX)strip
ASM_OUT_FLAG = -o $@ -
else ifneq ($(shell command -v powerpc64le-linux-gnu-as >/dev/null 2>&1 && echo yes),)
CROSS_PREFIX = powerpc64le-linux-gnu-
ASSEMBLE = $(CROSS_PREFIX)as $(ARCHFLAGS)
OBJDUMP = $(CROSS_PREFIX)objdump -d
STRIP = $(CROSS_PREFIX)strip
ASM_OUT_FLAG = -o $@ -
else ifneq ($(shell command -v powerpc64le-unknown-linux-gnu-as >/dev/null 2>&1 && echo yes),)
CROSS_PREFIX = powerpc64le-unknown-linux-gnu-
ASSEMBLE = $(CROSS_PREFIX)as $(ARCHFLAGS)
OBJDUMP = $(CROSS_PREFIX)objdump -d
STRIP = $(CROSS_PREFIX)strip
ASM_OUT_FLAG = -o $@ -
else ifneq ($(shell command -v clang >/dev/null 2>&1 && echo yes),)
ASSEMBLE = clang --target=powerpc64le-linux-gnu -mcpu=pwr8 -maltivec -mvsx -c -xassembler -
OBJDUMP = llvm-objdump -d
STRIP = llvm-strip
ASM_OUT_FLAG = -o $@
else
$(error Cross-toolchain not found. Please run in the 'hol_light-cross-ppc64le' nix shell via: nix develop .#hol_light-cross-ppc64le)
endif
else
ASSEMBLE = as $(ARCHFLAGS)
OBJDUMP = objdump -d
STRIP = strip
ASM_OUT_FLAG = -o $@ -
endif

ifeq ($(OSTYPE_RESULT),Darwin)
PREPROCESS = sed -e 's/\/\/.*//' | $(CC) -E -xassembler-with-cpp -
else
PREPROCESS = $(CC) -E -xassembler-with-cpp -
endif

SPLIT = tr ';' '\n'

OBJ = mldsa/mldsa_ntt_ppc64le_asm.o \
      mldsa/mldsa_intt_ppc64le_asm.o \
      mldsa/mldsa_pointwise_ppc64le_asm.o \
      mldsa/mldsa_pointwise_acc_l4_ppc64le_asm.o \
      mldsa/mldsa_pointwise_acc_l5_ppc64le_asm.o \
      mldsa/mldsa_pointwise_acc_l7_ppc64le_asm.o

$(OBJ): %.o : %.S
	@echo "Preparing $@ ..."
	@echo "AS: `$(ASSEMBLE) --version`"
	@echo "OBJDUMP: `$(OBJDUMP) --version`"
	$(Q)[ -d $(@D) ] || mkdir -p $(@D)
	cat $< | $(PREPROCESS) | $(SPLIT) | $(ASSEMBLE) $(ASM_OUT_FLAG)
	$(STRIP) $(patsubst %,--keep-symbol=%,$(shell sed -n 's/^\.global //p' $<)) $@ 2>/dev/null || $(STRIP) $@

clean:; rm -f */*.o */*/*.o */*.correct */*.native

HOLDIR ?= $(or $(HOLLIGHT_DIR),$(HOLLIGHTDIR),$(HOL_DIR))
ifeq ($(HOLDIR),)
HOLLIGHT := $(shell command -v hol.sh 2>/dev/null)
ifeq ($(HOLLIGHT),)
$(error HOL Light not found. Please set HOLDIR=/path/to/hol-light or run in the nix develop shell)
endif
else
HOLLIGHT := $(HOLDIR)/hol.sh
endif

BASE ?= $(shell dirname $(realpath $(firstword $(MAKEFILE_LIST))))

PROOF_BINS = $(OBJ:.o=.native)
PROOF_LOGS = $(OBJ:.o=.correct)

proofs/dump_bytecode.native: proofs/dump_bytecode.ml $(OBJ)
	ocamlopt -o $@ $<

.SECONDEXPANSION:
%.native: proofs/$$(*F).ml %.o
	./proofs/build-proof.sh $(BASE)/$< "$(HOLLIGHT)" "$@"

%.correct: %.native
	cd .. ; ./ppc64le/$< 2>&1 | tee ./ppc64le/$@
	@if (grep -i "error:\|exception:" "$@" >/dev/null); then \
		echo "$< had errors!"; \
		exit 1; \
	elif ! (grep -q "Running time:" "$@"); then \
		echo "$< did not run to completion!"; \
		exit 1; \
	else \
		echo "$< OK"; \
	fi

build_proofs: $(PROOF_BINS);
run_proofs: build_proofs $(PROOF_LOGS);

proofs: run_proofs

dump_bytecode: proofs/dump_bytecode.native
	cd .. ; ./ppc64le/$<

.PHONY: proofs build_proofs run_proofs clean dump_bytecode


.PHONY: update_bytecode
update_bytecode: proofs/dump_bytecode.native $(OBJ)
	@(cd .. && ./ppc64le/proofs/dump_bytecode.native) | python3 -c 'import re, sys; dump = sys.stdin.read(); [open(f"proofs/{m.group(1)}.ml", "w").write(re.sub(r"\(\*\*\* BYTECODE START \*\*\*\).*?\(\*\*\* BYTECODE END \*\*\*\)", f"(*** BYTECODE START ***)\n{m.group(2).strip()}\n(*** BYTECODE END ***)", open(f"proofs/{m.group(1)}.ml").read(), flags=re.S)) or print(f"Updated proofs/{m.group(1)}.ml") for m in re.finditer(r"=== bytecode start: ppc64le/mldsa/(mldsa_[a-z0-9_]+)\.o ===\n(.*?)\n==== bytecode end ====", dump, re.S)]'
