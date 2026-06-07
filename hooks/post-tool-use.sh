#!/usr/bin/env bash
# FRD-TDD 2c PostToolUse: 출력의 확정·상투(slop) 표현 탐지 → 다음 턴 additionalContext 로 자가교정. 비차단(exit0).
SLOP_RE="certainly|absolutely|of course|as an AI|I understand that|I'd be happy to|definitely|guaranteed|obviously|undoubtedly|100%|확실히|반드시|무조건|절대로|당연히|틀림없|보장|완벽"

RAW="$(cat)"; [ -n "$RAW" ] || exit 0

if command -v jq >/dev/null 2>&1; then
  TEXT="$(printf '%s' "$RAW" | jq -r '[ (.tool_input.content // empty), (.tool_input.new_string // empty), (.tool_response | if . == null then empty elif type=="string" then . else tostring end) ] | join("\n")' 2>/dev/null)"
  [ -n "$TEXT" ] || TEXT="$RAW"
else
  TEXT="$RAW"
fi

HITS="$(printf '%s' "$TEXT" | grep -oiE "$SLOP_RE" | sort -u | paste -sd ', ' -)"
[ -n "$HITS" ] || exit 0

MSG="[FRD-TDD 경고] 확정·상투 표현 감지: ${HITS}. 이 주장이 근거(FRD/Schema/테스트 출력)에 기반한 사실인지 검토하라. 증거 없는 단정은 추론금지 위반 — 불확실하면 '근거: ...' 또는 '미확인'으로 표기."

if command -v jq >/dev/null 2>&1; then
  jq -cn --arg m "$MSG" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$m}}'
else
  esc="$(printf '%s' "$MSG" | awk 'NR>1{printf "\\n"} {printf "%s", $0}')"
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$esc"
fi
exit 0
