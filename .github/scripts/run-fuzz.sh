#!/usr/bin/env bash
# Run every fuzz target of one crate for its share of a libFuzzer budget.
#
# Usage: run-fuzz.sh <total-seconds>
# Run from fuzz/<crate>. Writes last_target=<name> to $GITHUB_OUTPUT when set,
# so a failing job can name the target that was running.
set -euo pipefail

total=${1:?usage: run-fuzz.sh <total-seconds>}
mapfile -t targets < <(find fuzz_targets -maxdepth 1 -name '*.rs' -printf '%f\n' | sed 's/\.rs$//' | sort)
n=${#targets[@]}
if [ "$n" -eq 0 ]; then
  echo 'no fuzz targets found' >&2
  exit 1
fi
# libFuzzer treats -max_total_time=0 as no limit, so every target must get at
# least one second: a smaller budget would let a target run unbounded.
if ! [[ $total =~ ^[1-9][0-9]*$ ]] || [ "$total" -lt "$n" ]; then
  echo "budget must be a whole number of seconds, at least $n (one per target); got '$total'" >&2
  exit 1
fi
base=$((total / n))
remainder=$((total % n))
for i in "${!targets[@]}"; do
  name=${targets[$i]}
  if [ -n "${GITHUB_OUTPUT:-}" ]; then
    echo "last_target=$name" >> "$GITHUB_OUTPUT"
  fi
  per=$base
  if [ "$i" -lt "$remainder" ]; then
    per=$((per + 1))
  fi
  echo "== $name (${per}s)"
  mkdir -p "corpus/$name"
  inputs=("corpus/$name")
  if [ -d "seeds/$name" ]; then
    inputs+=("seeds/$name")
  fi
  cargo +nightly fuzz run --fuzz-dir . "$name" "${inputs[@]}" -- \
    -max_total_time="$per" \
    -rss_limit_mb=2048 \
    -timeout=10 \
    -max_len=16384
done
