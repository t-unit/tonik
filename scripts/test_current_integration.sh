#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/integration_package_utils.sh"

discover_integration_packages current
analyze_integration_packages current \
  "${INTEGRATION_ANALYSIS_JOBS-$(default_integration_analysis_jobs)}"

run_integration_package_tests
