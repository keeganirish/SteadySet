#!/usr/bin/env bash
# Prints the artifact name that records a passing build-test of the checked-out files. Git's tree
# hash covers every tracked file, including the tests, scripts and workflows that ran.
set -euo pipefail
echo "tested-build-$(git rev-parse 'HEAD^{tree}')"
