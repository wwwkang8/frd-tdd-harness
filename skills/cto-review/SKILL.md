---
name: cto-review
description: "구현을 FRD 계약 대비 의미적으로 심사한다(계약 일치·추론/과대구현·시크릿 격리). 리포트만 남기고 체크박스는 안 건드린다. Use when: 코드 검증, CTO 검토, 계약 일치 확인. Triggers: cto-review, CTO 검증, 코드 심사."
trigger: /cto-review
agent: cto-validator
context: fork
---

# cto-review → cto-validator (의미 심사 · report-only)

`/frd-to-code` 파이프라인 3단계. `cto-validator`를 fork로 위임한다.

인자: `/cto-review {domain}`.

1. 구현 코드 + `docs/frd/{domain}/frd.md`를 읽는다.
2. 3축 심사: ① §2 status·§3 Zod 계약 일치 ② 추론·과대구현 ③ 시크릿 격리·규약.
3. 약점을 `.frd-tdd/review/{domain}.md`에 `[약점 | 근거(파일:라인/§n) | 수정 방향]`으로 기록(약점 0건이면 전수 점검 근거).
4. **체크리스트·코드·테스트를 수정하지 않는다.** 미해결 약점은 qa-runner가 `[x]` 판정에서 막는다.
