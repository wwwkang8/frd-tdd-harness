#!/usr/bin/env bash
# FRD-TDD 2b/2e PreToolUse: red-green · 자산보호 · 테스트잠금. exit2=차단, exit0=통과(fail-open).
IMPL_RE='(src/app/api/.+/route\.ts|src/server/ai/scenarios/.+/handler\.ts)$'
TEST_RE='\.(test|spec)\.tsx?$'
PROTECTED_RES=('docs/frd/.+' 'supabase/migrations/.+')
LOCK_DIR='.frd-tdd/locks'; GLOBAL_LOCK='ALL.lock'

RAW="$(cat)"
jf() {
  if command -v jq >/dev/null 2>&1; then printf '%s' "$RAW" | jq -r "$1 // empty" 2>/dev/null
  else printf '%s' "$RAW" | grep -o "\"$2\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" | head -1 | sed -E "s/.*:[[:space:]]*\"(.*)\"$/\1/"; fi
}
block() { printf '%s\n' "$1" >&2; exit 2; }

tool="$(jf '.tool_name' 'tool_name')"
fp="$(jf '.tool_input.file_path' 'file_path')"; [ -n "$fp" ] || fp="$(jf '.tool_input.path' 'path')"
[ -n "$fp" ] || exit 0
root="$(jf '.cwd' 'cwd')"; root="${root:-${CLAUDE_PROJECT_DIR:-$PWD}}"

norm="${fp//\\//}"
case "$norm" in /*) abs="$norm";; *) abs="$root/$norm";; esac
case "$abs" in "$root"/*) rel="${abs#"$root"/}";; *) rel="$norm";; esac
rel="${rel#./}"

if { [ "$tool" = Write ] || [ "$tool" = Edit ]; } && printf '%s' "$rel" | grep -Eq "$TEST_RE"; then
  d="$(dirname "$rel")"; d="${d#/}"; d="${d%/}"; key="${d//\//__}"; [ -n "$key" ] || key=_root
  if [ -e "$root/$LOCK_DIR/$GLOBAL_LOCK" ] || [ -e "$root/$LOCK_DIR/$key.lock" ]; then
    block "[FRD-TDD 차단3] 테스트 잠금: $rel 는 red 확정 후 잠겼다. 구현을 테스트에 맞춰라(테스트 수정=위조). FRD 변경 시에만 $LOCK_DIR 잠금 제거 후 재작성."
  fi
fi

if printf '%s' "$rel" | grep -Eq "$IMPL_RE"; then
  dir="$(dirname "$rel")"; stem="$(basename "$rel")"; stem="${stem%.ts}"; stem="${stem%.tsx}"
  if ! { [ -f "$root/$dir/$stem.test.ts" ] || [ -f "$root/$dir/$stem.test.tsx" ] || [ -f "$root/$dir/$stem.spec.ts" ] || [ -f "$root/$dir/$stem.spec.tsx" ]; }; then
    block "[FRD-TDD 차단1] red-green: $rel 는 구현인데 동명 테스트($stem.test.ts)가 없다. FRD §6을 vitest로 작성해 red 확인 후 구현하라."
  fi
fi

if [ "$tool" = Write ] && [ -e "$abs" ]; then
  for p in "${PROTECTED_RES[@]}"; do
    printf '%s' "$rel" | grep -Eq "$p" && block "[FRD-TDD 차단2] 자산보호: $rel 는 보호자원. Write 통짜 덮어쓰기 금지 — Read 후 Edit로 국소 수정."
  done
fi
exit 0
