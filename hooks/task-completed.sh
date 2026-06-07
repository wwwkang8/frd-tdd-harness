#!/usr/bin/env bash
# FRD-TDD — TaskCompleted: 기능 완료 주장 시 RED-GREEN 재검증 지시를 주입. 비차단.
cat <<'EOF'
[FRD-TDD 완료 검증] "기능 개발 완료"를 주장하기 전에 RED-GREEN 을 다시 증명하라:
1) 그 테스트가 구현 전 실제로 RED(실패)였는가 — 실패 출력 근거를 제시.
2) 지금 GREEN 인가 — `pnpm exec vitest run` (+ `pnpm exec tsc --noEmit`) 실행 출력으로 통과를 증명.
3) 증거(실행 출력) 없는 '통과/완료'는 거짓 완료다. RED→GREEN 이 둘 다 증명되지 않으면 완료라 하지 말고 계속 고쳐라.
EOF
exit 0
