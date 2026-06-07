---
name: frd-to-code
description: "확정된 FRD(docs/frd/{domain}/frd.md)를 단방향 파이프라인(테스트→개발→CTO검증→QA→통합)으로 구현해 2d 체크리스트를 채운다. 중간에 죽어도 산출물로 단계를 복원해 재개한다. Use when: FRD 구현 시작, FRD 기반 개발, 파이프라인 실행, 2e 배수관. Triggers: frd-to-code, FRD 구현, 파이프라인 개발, 배수관."
trigger: /frd-to-code
---

# frd-to-code (2e — 단방향 배수관 오케스트레이터)

확정된 FRD 한 도메인을 **테스트→개발→CTO검증→QA→(게이트)통합**의 단방향 흐름으로 구현한다. 흐름이 단방향이라 "다음에 뭘 하지"를 추론할 여지가 작다 = 표류 면적 최소화. 종료는 2d(`function_checker.md` + `stop.py`)가 체크리스트로 판정한다.

인자: `/frd-to-code {domain}` (생략 시 `docs/frd/*/frd.md` 중 미완 체크리스트가 있는 첫 도메인).

## 파이프라인 (도메인당, 순차 — 단계 내 병렬 금지)

```
test-writer(fork) → developer(main) → cto-validator(fork) → qa-runner(fork) ─┐
        ↑ red 확정 시 .frd-tdd/locks/ 잠금                 (기계 항목 전부 [x])│
        └──────────────────── 미완 항목 남으면 재진입 ──────── gated ─────────┘
                                                       integration-tester(fork)
```

각 단계는 바인딩된 스킬로 위임한다: `/write-tests` `/implement` `/cto-review` `/qa-verify` `/integration-test`.

## 상태는 만들지 않는다 — 산출물에서 단계를 복원 (Oracle Q5)
별도 상태 저장소 금지. **단계 = 파일 산출물의 순수 함수.** 미완(`[ ]`) 첫 항목에 대해:

| 확인 | 없으면 재개 지점 |
| --- | --- |
| 대응 테스트 파일 존재? | → `/write-tests` (test-writer) |
| 구현 파일(route.ts 등) 존재? | → `/implement` (developer) |
| `.frd-tdd/review/{domain}.md` 존재? | → `/cto-review` (cto-validator) |
| `.frd-tdd/qa/{domain}.md` 최신? | → `/qa-verify` (qa-runner) |
| 통합 태그 항목이 열려 있나? | → (게이트 통과 시) `/integration-test` |

체크리스트(`.frd-tdd/checklists/{domain}.md`)는 *무엇이 남았나*의 SSOT, 위 표는 *어디서 이어갈까*를 결정한다. sentinel(`all-frd-complete`)은 종료 신호 전용.

## 절차
0. 체크리스트 없으면 `function_checker.md` STEP 1로 생성(FRD §2/§3/§4/§6/§8 매핑).
1. 첫 미완 항목 → 위 표로 재개 단계 계산 → 해당 스킬 위임.
2. **test-writer**: red 테스트 작성 → `vitest`로 red 확인. 확인되면 `.frd-tdd/locks/`에 테스트 잠금(`touch`) — 이후 테스트 위조를 2b가 차단.
3. **developer**: red→green 최소 구현(main 컨텍스트, 2b 게이트 적용).
4. **cto-validator**: 의미 심사 → `review/{domain}.md`(리포트만).
5. **qa-runner**: tsc→vitest→커버리지 → 판정 규칙 충족 항목만 `[x]` + 증거. (체크박스 유일 기록자)
6. 도메인 기계 항목 전부 `[x]` → **integration 게이트 통과** → `/integration-test` → qa-runner가 통합 결과 반영.
7. 미완 남으면 1로. 전부 `[x]`/`[!]`면 정지(2d가 판정).

## 불변식 (어기면 배수관이 샌다)
- **단방향**: developer는 테스트를 고치지 않는다(2b 차단 3). qa는 기준을 낮추지 않는다(fork + cto 교차검증 + 증거 의무).
- **단일 기록자**: 체크박스는 qa-runner만. cto·integration은 리포트만.
- **게이트된 통합**: 비싼 통합은 기계 항목이 다 통과한 뒤에만.
- **증거 필수**: 모든 `[x]`는 파일:라인/실행출력 근거를 동반.
