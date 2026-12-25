#!/usr/bin/env bash
# Copyright (c) The mldsa-native project authors
# SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
#
# Lists the main theorems of the PPC64LE HOL-Light proofs, one per line.

set -euo pipefail

if [[ $# == 0 ]]; then
  routines=$("$(dirname "$(realpath "$0")")/list_proofs.sh")
  # shellcheck disable=SC2086
  set -- $routines
fi

for routine in "$@"; do
  name=${routine%_ppc64le_asm}
  prefix=$(echo "$name" | tr '[:lower:]' '[:upper:]')
  echo "${prefix}_SUBROUTINE_CORRECT"
  echo "${prefix}_SUBROUTINE_SAFE"
done
