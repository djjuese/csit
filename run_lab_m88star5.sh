#!/usr/bin/env bash
# Run CSIT IPsec HW-Async benchmarks on the Montage M88STAR5 3-node lab (m39/m97/m68).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

OUT_DIR="${OUT_DIR:-/tmp/csit-out-phase3}"
PYDEPS="${CSIT_PYDEPS:-/tmp/csit-pydeps}"
rm -rf "$OUT_DIR"

export PYTHONPATH="${PYDEPS}:${SCRIPT_DIR}"
export CSIT_SKIP_VPP_INSTALL="${CSIT_SKIP_VPP_INSTALL:-true}"
export CSIT_PAPI_SOCAT_TUNNEL="${CSIT_PAPI_SOCAT_TUNNEL:-true}"
export CSIT_TREX_LIMIT_MEMORY="${CSIT_TREX_LIMIT_MEMORY:-2048}"
export CSIT_TREX_CORE_COUNT="${CSIT_TREX_CORE_COUNT:-8}"
export CSIT_TREX_PORT_MTU="${CSIT_TREX_PORT_MTU:-9000}"
export CSIT_TREX_EXTRA_CMDLINE="${CSIT_TREX_EXTRA_CMDLINE:-}"
export CSIT_PERF_USE_LATENCY="${CSIT_PERF_USE_LATENCY:-true}"
export CSIT_PERF_TRIAL_MULTIPLICITY="${CSIT_PERF_TRIAL_MULTIPLICITY:-1}"
export CSIT_PERF_TRIAL_DURATION="${CSIT_PERF_TRIAL_DURATION:-1.0}"
export CSIT_PERF_TRIAL_LATENCY_DURATION="${CSIT_PERF_TRIAL_LATENCY_DURATION:-3.0}"

exec python3 -m robot \
  -d "$OUT_DIR" \
  -v TOPOLOGY_PATH:topologies/available/lab_3n_m39_m97_m68.yaml \
  "$@" \
  tests/vpp/perf/
