---
name: qa-verify
description: "검증 사다리(tsc→vitest→커버리지)를 실행하고 2d 체크리스트를 갱신하는 유일한 기록자. 기계 통과+cto 약점 0+통합 조건일 때만 [x]. Use when: QA 검증, 체크리스트 갱신, 사다리 실행. Triggers: qa-verify, QA 검증, 체크박스 갱신."
trigger: /qa-verify
agent: qa-runner
context: fork
---

# qa-verify → qa-runner (기계 검증 + 체크박스 유일 기록자)

`/frd-to-code` 파이프라인 4단계. `qa-runner`를 fork로 위임한다. **체크박스를 바꾸는 유일한 단계.**

인자: `/qa-verify {domain}`.

1. `tsc --noEmit` → `vitest run`(출력을 `.frd-tdd/qa/{domain}.md`에 캡처) → 커버리지 양방향.
2. `review/{domain}.md`(cto)·`integration/{domain}.md`(있으면)를 읽는다.
3. 판정 규칙으로 항목별 `[x]` 갱신(Edit): 기계 PASS **그리고** cto 미해결 약점 없음 **그리고** (통합 태그면) 통합 PASS. 각 `[x]`에 증거 한 줄.
4. 플래키 N회 초과·진동 K회 초과·§8 의존 → `[!]` 격리(전파 포함). `[ ]`로 두지 말 것(Stop 영구 차단 방지).
