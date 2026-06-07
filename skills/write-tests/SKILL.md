---
name: write-tests
description: "FRD §6 수용기준을 실패하는 vitest 테스트(red)로 변환한다. 구현은 보지 않는다. Use when: 테스트 먼저 작성, red 작성, TDD red. Triggers: write-tests, 테스트 작성, red 테스트."
trigger: /write-tests
agent: test-writer
context: fork
---

# write-tests → test-writer (red)

`/frd-to-code` 파이프라인 1단계. `test-writer` 에이전트를 fork로 위임한다.

인자: `/write-tests {domain}`.

1. `docs/frd/{domain}/frd.md` §6/§2/§3을 읽는다. **구현 파일은 읽지 않는다.**
2. 구현과 동명·동거 테스트(`route.test.ts` 등)를 작성한다.
3. `vitest run`으로 **red(실패)를 직접 확인**하고 출력을 보고한다.
4. write→read로 저장 확인. 실패 시 실패라고 보고.

red 확정 후 orchestrator가 `.frd-tdd/locks/`에 테스트 잠금을 건다.
