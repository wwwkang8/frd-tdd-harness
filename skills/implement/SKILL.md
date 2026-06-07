---
name: implement
description: "red 테스트를 green으로 만드는 최소 구현만 한다. FRD에 명시된 것만, 테스트는 고치지 않는다. Use when: 구현, green 만들기, Route Handler 작성. Triggers: implement, 구현, green."
trigger: /implement
agent: developer
---

# implement → developer (green · main)

`/frd-to-code` 파이프라인 2단계. `developer` 에이전트를 main 컨텍스트로 위임한다(2b 게이트 적용).

인자: `/implement {domain}`.

1. `docs/frd/{domain}/frd.md` §2/§3/§4 + red 테스트를 읽는다.
2. red→green **최소 구현**(`route.ts`, `handler.ts`, `schema.ts`). 명시된 것만, 추론 금지.
3. **테스트 파일을 수정하지 않는다**(2b 차단 3). green이 안 나오면 구현을 고친다.
4. `tsc --noEmit`·`vitest run`으로 clean/green 확인 후 보고. §8 미해결은 멈춰서 보고.
