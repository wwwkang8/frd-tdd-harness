#!/usr/bin/env bash
# FRD-TDD 2d Stop: 체크리스트 미완이면 정지 차단(계속 개발) · 전부 [x]면 허용 · 예산초과면 허용. exit2=차단.
FRD_GLOB_DIR='docs/frd'; FRD_FILE='frd.md'
CHECKLIST_DIR='.frd-tdd/checklists'
COMPLETE_SENTINEL='.frd-tdd/all-frd-complete'
ITER_FILE='.frd-tdd/iteration'; START_FILE='.frd-tdd/started-at'
BUDGET_SENTINEL='.frd-tdd/budget-exhausted'; DEFAULT_MAX_ITER=3

[ "${FRD_TDD_ALLOW_STOP:-}" = 1 ] && exit 0
RAW="$(cat)"
if command -v jq >/dev/null 2>&1; then root="$(printf '%s' "$RAW" | jq -r '.cwd // empty' 2>/dev/null)"
else root="$(printf '%s' "$RAW" | grep -o '"cwd"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed -E 's/.*:[[:space:]]*"(.*)"$/\1/')"; fi
root="${root:-${CLAUDE_PROJECT_DIR:-$PWD}}"
iso() { date -u +%Y-%m-%dT%H:%M:%S+00:00; }
cnt() { local c; c="$(grep -cE "$1" "$2" 2>/dev/null)" || c=0; printf '%s' "${c:-0}"; }

domains=(); base="$root/$FRD_GLOB_DIR"
if [ -d "$base" ]; then for d in "$base"/*/; do [ -f "${d%/}/$FRD_FILE" ] && domains+=("$(basename "$d")"); done; fi
[ "${#domains[@]}" -gt 0 ] || exit 0

missing=(); inc_d=(); inc_n=(); blk_d=(); blk_n=()
for dm in "${domains[@]}"; do
  cl="$root/$CHECKLIST_DIR/$dm.md"
  [ -f "$cl" ] || { missing+=("$dm"); continue; }
  u="$(cnt '^[[:space:]]*[-*][[:space:]]*\[ \]' "$cl")"
  b="$(cnt '^[[:space:]]*[-*][[:space:]]*\[!\]' "$cl")"
  x="$(cnt '^[[:space:]]*[-*][[:space:]]*\[[xX]\]' "$cl")"
  if [ "$u" -gt 0 ]; then inc_d+=("$dm"); inc_n+=("$u")
  elif [ "$b" -gt 0 ]; then blk_d+=("$dm"); blk_n+=("$b")
  elif [ "$x" -eq 0 ]; then inc_d+=("$dm"); inc_n+=("0"); fi
done

if [ "${#missing[@]}" -gt 0 ] || [ "${#inc_d[@]}" -gt 0 ]; then
  mkdir -p "$root/.frd-tdd" 2>/dev/null
  c="$(tr -d ' \n' < "$root/$ITER_FILE" 2>/dev/null)"; case "$c" in ''|*[!0-9]*) c=0;; esac
  c=$((c + 1)); printf '%s' "$c" > "$root/$ITER_FILE" 2>/dev/null
  [ -f "$root/$START_FILE" ] || date +%s > "$root/$START_FILE" 2>/dev/null
  mi="${FRD_TDD_MAX_ITER:-$DEFAULT_MAX_ITER}"; case "$mi" in ''|*[!0-9]*) mi=$DEFAULT_MAX_ITER;; esac
  reason=""
  if [ "$c" -gt "$mi" ]; then reason="반복 ${c}회 > 상한 ${mi} (FRD_TDD_MAX_ITER)"
  elif [ -n "${FRD_TDD_MAX_MINUTES:-}" ]; then
    s="$(tr -d ' \n' < "$root/$START_FILE" 2>/dev/null)"; case "$s" in ''|*[!0-9]*) s="";; esac
    if [ -n "$s" ]; then e=$(( ($(date +%s) - s) / 60 )); [ "$e" -gt "$FRD_TDD_MAX_MINUTES" ] && reason="경과 ${e}분 > 상한 ${FRD_TDD_MAX_MINUTES}분 (FRD_TDD_MAX_MINUTES)"; fi
  fi
  if [ -n "$reason" ]; then
    printf '# budget-exhausted\nreason: %s\nat: %s\n' "$reason" "$(iso)" > "$root/$BUDGET_SENTINEL" 2>/dev/null
    printf '[FRD-TDD 예산소진] %s — 정지 허용. %s 기록. 미완은 사람이 검토.\n' "$reason" "$BUDGET_SENTINEL" >&2
    exit 0
  fi
  {
    printf "[FRD-TDD 차단2d] 종료조건 미충족 — 계속 개발 (반복 %s). 기준: %s/*.md 전부 [x] (function_checker.md).\n" "$c" "$CHECKLIST_DIR"
    for d in "${missing[@]}"; do printf '  · %s: 체크리스트 없음 → function_checker STEP1로 생성.\n' "$d"; done
    i=0; while [ "$i" -lt "${#inc_d[@]}" ]; do
      [ "${inc_n[$i]}" -gt 0 ] && t="${inc_n[$i]}개 미완" || t="항목 없음(STEP1 미완)"
      printf '  · %s: %s → 테스트(red)→구현(green)→재검증 후 체크.\n' "${inc_d[$i]}" "$t"; i=$((i + 1))
    done
    printf '(해제: FRD_TDD_ALLOW_STOP=1)\n'
  } >&2
  exit 2
fi

if [ "${#blk_d[@]}" -gt 0 ]; then
  printf '[FRD-TDD 2d] 미완 0, 승인대기 잔존 — §8 사용자 승인 후 재개:\n' >&2
  i=0; while [ "$i" -lt "${#blk_d[@]}" ]; do printf '  · %s: %s건\n' "${blk_d[$i]}" "${blk_n[$i]}" >&2; i=$((i + 1)); done
  exit 0
fi

mkdir -p "$root/.frd-tdd" 2>/dev/null
{ printf '# all-frd-complete\ncompleted_at: %s\ndomains:\n' "$(iso)"; for d in "${domains[@]}"; do printf '  - %s\n' "$d"; done; } > "$root/$COMPLETE_SENTINEL" 2>/dev/null
rm -f "$root/$ITER_FILE" "$root/$START_FILE" 2>/dev/null
printf '[FRD-TDD 2d] 전 도메인 충족 — 종료 가능. %s 기록 (반복 카운터 리셋: 다음 루프 최대 %s회).\n' "$COMPLETE_SENTINEL" "${FRD_TDD_MAX_ITER:-$DEFAULT_MAX_ITER}" >&2
exit 0
