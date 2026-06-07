---
name: integration-test
description: "Supabase RLS/RPC/e2e 등 실제 스택 통합 검증(가장 비쌈). 도메인 기계 항목이 전부 [x]일 때만 실행. 결과는 리포트만. Use when: 통합 테스트, RLS 검증, e2e, 최종 검증. Triggers: integration-test, 통합 테스트, RLS, e2e."
trigger: /integration-test
agent: integration-tester
context: fork
---

# integration-test → integration-tester (게이트 · report-only)

`/frd-to-code` 파이프라인 5단계(게이트 뒤). `integration-tester`를 fork로 위임한다.

인자: `/integration-test {domain}`.

## 게이트 (실행 전 확인)
- 해당 도메인의 **기계 항목(tsc/vitest/커버리지)이 전부 `[x]`** 인가? 아니면 실행하지 말고 내부 루프로 돌려보낸다.
- 로컬 Supabase 스택 precheck 실패 시 통합 항목을 `[!]`로 두도록 보고하고 종료(무의미 재시도 금지).

1. RLS 격리·RPC 계약·e2e 핵심 시나리오를 실제 실행, 출력 캡처.
2. `.frd-tdd/integration/{domain}.md`에 `[항목 | PASS/FAIL/FLAKY | 근거]` 기록.
3. **체크리스트를 건드리지 않는다.** PASS/FAIL/FLAKY는 qa-runner가 체크박스에 반영.
