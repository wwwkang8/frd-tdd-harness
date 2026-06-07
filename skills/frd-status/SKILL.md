---
name: frd-status
description: "도메인별 2d 체크리스트 진척과 파이프라인 상태(미완/승인대기/완료, 예산 반복 수)를 렌더한다. Use when: 진행 상황, 파이프라인 상태, 체크리스트 진척, 얼마나 남았어. Triggers: frd-status, 상태, 진척, status."
trigger: /frd-status
---

# frd-status (진척 렌더 · 유틸)

읽기 전용 상태 스냅샷. 에이전트 바인딩 없음.

인자: `/frd-status` (전체) 또는 `/frd-status {domain}`.

각 `docs/frd/*/frd.md` 도메인에 대해 보고:
- 체크리스트 유무, `[ ]`/`[x]`/`[!]` 개수, 상태(미완 → 계속 개발 / 승인대기 → §8 / 전부 [x] → 종료 가능)
- 산출물 존재 여부로 재개 단계 추정: 테스트 → 구현 → `review/` → `qa/` → 통합
- 예산: `.frd-tdd/iteration`(누적 반복) vs `FRD_TDD_MAX_ITER`, `all-frd-complete`·`budget-exhausted` sentinel 유무

근거 없는 단정 금지 — 파일 실재로만 보고. 미완이면 "다음에 돌릴 스킬"을 한 줄로 제안.
