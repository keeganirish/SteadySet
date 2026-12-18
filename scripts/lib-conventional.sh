#!/usr/bin/env bash
# Shared Conventional Commits pattern (G-02). Sourced by the commit-msg hook and CI.
# Keep TYPES and SCOPES in sync with ENGINEERING.md G-02.

readonly CC_TYPES='feat|fix|refactor|perf|test|docs|build|ci|chore|style|revert'
readonly CC_SCOPES='app|logging|routines|progress|health|settings|domain|persistence|sync|design|widgets|ci|deps|docs'
readonly CC_MAX_SUBJECT=72
readonly CC_PATTERN="^(${CC_TYPES})(\((${CC_SCOPES})\))?!?: [a-z0-9].*[^.]$"

# Returns 0 if the subject line is valid, otherwise prints the reason and returns 1.
validate_subject() {
  local subject="$1"
  if [[ "$subject" =~ ^(Merge|Revert\ \") ]]; then
    return 0
  fi
  if (( ${#subject} > CC_MAX_SUBJECT )); then
    echo "Subject is ${#subject} chars; max ${CC_MAX_SUBJECT}: ${subject}"
    return 1
  fi
  if ! [[ "$subject" =~ $CC_PATTERN ]]; then
    echo "Not Conventional Commits: '${subject}'"
    echo "Expected: type(scope): lowercase imperative summary, no trailing period"
    echo "Types: ${CC_TYPES//|/ }"
    echo "Scopes: ${CC_SCOPES//|/ }"
    return 1
  fi
}
