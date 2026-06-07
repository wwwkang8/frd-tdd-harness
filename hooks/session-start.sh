#!/usr/bin/env bash
# FRD-TDD 2a SessionStart: 미션·활성 FRD·종료진척(2d)·2e 로스터·핵심규칙을 stdout 으로 주입(additionalContext). 역할 프롬프트는 agents/*.md 소유.
set -euo pipefail

ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"

echo "=== FRD-TDD 하네스: 파이프라인 미션 ==="
echo "FRD → 개발 → 단위테스트 → QA. 각 단계는 반드시 앞 단계 산출물을 '근거로만' 진행한다."
echo ""

echo "=== 활성 FRD 도메인 (작업 대상) ==="
if compgen -G "$ROOT/docs/frd/*/frd.md" > /dev/null 2>&1; then
  for f in "$ROOT"/docs/frd/*/frd.md; do
    echo "- $(basename "$(dirname "$f")")  (docs/frd/$(basename "$(dirname "$f")")/frd.md)"
  done
else
  echo "- (아직 없음) 구현 전 /prd-to-frd 로 FRD 를 먼저 확정하라."
fi
echo ""

echo "=== 종료 조건 (2d — 언제 멈춰도 되는가) ==="
echo "지속(/ulw-loop)은 '멈추지 마'이고, 종료는 '전부 검증되면 멈춰라'다 — 둘은 별개다."
echo "종료의 단일 진실원천: .frd-tdd/checklists/{domain}.md 의 체크박스. 생성·검증 절차는 frd-tdd-harness/function_checker.md."
echo "체크박스: [ ] 미완(=계속 개발) · [x] 증거검증 완료 · [!] 사용자 승인 대기(=정당한 정지)."
if compgen -G "$ROOT/docs/frd/*/frd.md" > /dev/null 2>&1; then
  for f in "$ROOT"/docs/frd/*/frd.md; do
    d="$(basename "$(dirname "$f")")"
    cl="$ROOT/.frd-tdd/checklists/$d.md"
    if [ ! -f "$cl" ]; then
      echo "- $d: 체크리스트 없음 → function_checker STEP 1 로 생성 후 개발."
    else
      un="$(grep -cE '^[[:space:]]*[-*][[:space:]]*\[ \]' "$cl" 2>/dev/null || echo 0)"
      bl="$(grep -cE '^[[:space:]]*[-*][[:space:]]*\[!\]' "$cl" 2>/dev/null || echo 0)"
      if [ "$un" -gt 0 ] 2>/dev/null; then
        echo "- $d: 미완 ${un}건 → 계속 개발(테스트→구현→재검증)."
      elif [ "$bl" -gt 0 ] 2>/dev/null; then
        echo "- $d: 미완 0 / 승인 대기 ${bl}건 → §8 사용자 승인 요청."
      else
        echo "- $d: 전부 [x] → 종료 가능."
      fi
    fi
  done
else
  echo "- (활성 FRD 없음) 종료 게이트 비활성."
fi
echo ""

echo "=== 2e 파이프라인 (단방향 배수관) ==="
echo "오케스트레이터: /frd-to-code {domain}. 단계: test-writer(red) → developer(green) → cto-validator(의미) → qa-runner(기계·체크박스 유일 기록) → integration-tester(게이트)."
echo "각 단계의 행동규칙은 agents/*.md 가 소유한다(역할 프롬프트). 여기선 중복 주입하지 않는다 — 단계 진입 시 해당 에이전트로 위임하라."
echo "체크박스는 qa-runner 만 갱신. cto·integration 은 .frd-tdd/{review,integration}/ 리포트만. 재개는 산출물(테스트→구현→review→qa→통합)로 복원."
echo ""

echo "=== 핵심 규칙 (어기면 작업 실패) ==="
echo "1. 추론 금지 — FRD/Schema/API 3대 기준문서에 없으면 코드에 넣지 마라. 애매하면 멈추고 물어라."
echo "2. 테스트 먼저(red-green) — 구현(src/app/api/**/route.ts) 전에 실패하는 vitest 테스트를 작성하고 red 를 확인한 뒤 green 으로."
echo "3. 시크릿 격리 — src/server/* 는 'import server-only'. 'use client' 에서 @/server/* import 금지. OpenAI·service role key 에 NEXT_PUBLIC_ 금지."
echo "4. 계약 충실 — Route Handler 입출력은 Zod 양방향 parse. FRD §2 status·§3 데이터 계약을 그대로 따른다."
echo "5. 누적 자산 보호 — docs/frd/**, supabase/migrations/** 는 Read 없이 덮어쓰지 마라."
echo "6. 종료 조건(2d) — .frd-tdd/checklists/{domain}.md 가 전부 [x] 가 되기 전엔 '완료'라 말하지 말고 계속 개발하라. 각 [x] 뒤엔 증거(파일:라인/실행출력) 한 줄 필수. 절차는 function_checker.md."
echo "==========================================="
