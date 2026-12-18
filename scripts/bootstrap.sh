#!/usr/bin/env bash
# One-time setup: point git at the repo's hooks.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git config core.hooksPath .githooks
chmod +x .githooks/* scripts/*.sh
echo "Hooks installed. Optional local tools: brew install swiftlint gitleaks periphery"
