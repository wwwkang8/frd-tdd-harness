# frd-tdd-harness

**FRD → 개발 → 단위테스트 → QA** 파이프라인 하네스 (Claude Code 플러그인).

Polysona 케이스 스터디(`docs/polysona-harness-case-study (2).md`)의 "커스텀 레이어 = 통제면 + 파이프라인" 모델을, 이 프로젝트의 목적(FRD 기준 정확한 구현 + 사전 TDD red-green)에 맞게 깎아낸 것이다.

## 통제면 (현재 구현)

| 벽 | 이벤트 | 파일 | 역할 |
| --- | --- | --- | --- |
| **2a 미션 앵커링** | SessionStart | `hooks/session-start.sh` | 매 세션·재개·압축마다 파이프라인 미션 + 활성 FRD + 도메인별 종료 진척 + 핵심 규칙(추론금지·red-green·시크릿격리·종료조건)을 재주입. 차단 불가 — stdout 이 컨텍스트로 주입됨. |
| **2b 사전 게이팅** | PreToolUse(Write·Edit) | `hooks/pre-tool-use.{sh,py}` | ① **red-green 순서**: 대응 테스트 없는 `route.ts` 쓰기를 exit 2 차단. ② **누적 자산 보호**: 기존 FRD/마이그레이션 덮어쓰기를 exit 2 차단. |
| **2c 사후 검증** | PostToolUse(Write·Edit) | `hooks/post-tool-use.{sh,py}` | 출력의 확정·상투(slop) 표현을 탐지해 다음 턴에 `additionalContext` 로 자가교정 피드백 주입. 차단 불가. |
| **2d 종료 조건** | Stop | `hooks/stop.{sh,py}` + `function_checker.md` | FRD별 구현 체크리스트(`.frd-tdd/checklists/{domain}.md`)에 미완(`[ ]`)이 남으면 정지를 exit 2 차단(=계속 개발). 전부 `[x]` 면 `.frd-tdd/all-frd-complete` 기록 후 정지 허용. 승인 대기(`[!]`)만 남으면 §8 승인 요청. 예산 상한 초과 시 `budget-exhausted` 기록 후 허용. |
| **2e 파이프라인** | (스킬·에이전트) | `agents/*.md` + `skills/*/SKILL.md` | FRD를 단방향(test→dev→cto→qa→게이트통합)으로 구현해 2d 체크리스트를 채우는 배수관. ↓ 별도 절. |

`.sh` 는 fail-open 래퍼(python3 없으면 통과), 실제 로직은 `.py` 에서 stdin JSON 을 파싱한다 — 이 저장소의 기존 `.claude/hooks/schema-loop-gate.py` 컨벤션과 동일.

### 2b 정책 노브
`hooks/pre-tool-use.py` 상단 상수로 조정한다:
- `IMPL_RE` — 테스트가 선행돼야 하는 구현 파일 패턴 (기본: `src/app/api/**/route.ts` + `src/server/ai/scenarios/**/handler.ts`)
- `has_test_for()` — **파일 단위** 대응 테스트(동명 `route.test.ts`/`route.spec.ts`). 디렉터리에 아무 테스트나 있으면 열리던 느슨함 제거(R5).
- `PROTECTED_RES` — 덮어쓰기 보호 대상 (기본: `docs/frd/**`, `supabase/migrations/**`)
- **테스트 잠금(2e 백플로우 차단, R2)** — `TEST_RE`/`LOCK_DIR`. red 확정 후 `.frd-tdd/locks/`에 잠금이 있으면 `*.test.ts` 의 Write/Edit 를 exit 2 차단(테스트를 고쳐 green 위조 방지). `ALL.lock` 은 전체 잠금. FRD 변경 시엔 잠금 파일을 의도적으로 `rm`.

### 2d 종료 조건 — 루프 지속 + 수렴
"멈추지 마"(베이스 `/ulw-loop`·Stop 차단)와 "어디서 멈춰도 되는가"(수렴 종료조건)는 별개 설계다. 2d 는 후자를 준다.

- **검증 절차**: `frd-tdd-harness/function_checker.md` — FRD(`§2/§3/§4/§6/§8`)에서 도메인별 체크리스트를 생성하고, 각 항목을 **증거(파일:라인·실행출력)** 로만 검증해 `[x]` 로 표시한다.
- **상태 위치**: `.frd-tdd/checklists/{domain}.md` (루프 상태 = SSOT). `docs/frd/**` 밖에 둔다 — `docs/frd/**` 는 2b Write 보호 + `frd-require-loop-record` 룰(루프 실행 기록표 요구) 대상이라 자주 갱신되는 상태와 충돌하기 때문.
- **체크박스**: `[ ]` 미완(=계속 개발) · `[x]` 증거검증 완료 · `[!]` §8 사용자 승인 대기(=정당한 정지, 루프를 가두지 않음).
- **자동 강제**: `hooks/stop.py` 가 매 정지 시도마다 위를 검사한다.

#### 2d 정책 노브
`hooks/stop.py` 상단 상수로 조정한다:
- `FRD_GLOB_DIR` / `FRD_FILE` — 검증 기준 FRD 위치 (기본: `docs/frd/{domain}/frd.md`)
- `CHECKLIST_DIR` — 체크리스트 위치 (기본: `.frd-tdd/checklists`)
- `COMPLETE_SENTINEL` — 완료 핸드오프 신호 (기본: `.frd-tdd/all-frd-complete`)
- `UNCHECKED_RE` / `BLOCKED_RE` / `DONE_RE` — 체크박스 해석 규칙
- **예산 상한(R3)**: `DEFAULT_MAX_ITER`(**기본 3** — 각 개발루프 최대 3회) / 환경변수 `FRD_TDD_MAX_ITER`·`FRD_TDD_MAX_MINUTES`. 초과 시 `.frd-tdd/budget-exhausted` 기록 후 정지 허용(무한 루프 방지). 카운터: `.frd-tdd/iteration` — **완료(전부 `[x]`) 시 자동 리셋**되어 다음 개발루프가 다시 3회를 받는다.
- **비상 해제**: 환경변수 `FRD_TDD_ALLOW_STOP=1` → 게이트 우회(정지 허용).

### 2e 파이프라인 — 단방향 배수관 (5 에이전트 · 7 스킬)
FRD가 앵커되고(2a) 파괴가 막히고(2b) 자가검증되고(2c) 종료조건이 열려 있으면(2d), 마지막으로 필요한 건 **에이전트가 흐를 단일 물길**이다. Polysona의 agent-파일 + skill `agent:` 바인딩 모델을 채택.

```
test-writer(fork) → developer(main) → cto-validator(fork) → qa-runner(fork) → [게이트] integration-tester(fork)
```

**에이전트(`agents/*.md`)** — 역할 시스템 프롬프트를 소유(2a 가 더 이상 페르소나를 중복 주입하지 않음):
- `test-writer` (fork) — FRD §6→실패 vitest(red). 구현 안 봄.
- `developer` (main) — red→green 최소 구현. 테스트 수정 금지(2b 차단 3).
- `cto-validator` (fork) — 의미 심사(계약·추론·시크릿) → `.frd-tdd/review/{domain}.md` (리포트만).
- `qa-runner` (fork) — tsc→vitest→커버리지, **체크박스 유일 기록자**. 기계 PASS + cto 약점 0 + 통합조건일 때만 `[x]`.
- `integration-tester` (fork) — RLS/RPC/e2e. **게이트**: 도메인 기계 항목이 전부 `[x]`일 때만. 리포트만.

**스킬(`skills/*/SKILL.md`)** — `/frd-to-code`(오케스트레이터, 산출물 기반 재개) + 단계별 `/write-tests`·`/implement`·`/cto-review`·`/qa-verify`·`/integration-test` + 유틸 `/frd-status`.

**핵심 불변식**: ① 체크박스는 qa-runner 단독 기록(경쟁·모순 방지) ② 통합은 게이트 뒤에서만(예산) ③ developer는 테스트 못 고침(백플로우 차단) ④ 모든 `[x]`는 증거 동반 ⑤ 재개는 산출물(테스트→구현→review→qa→통합)로 복원, 별도 상태저장소 없음.

> **R1 (공식 문서 확인 완료)**: Claude Code 공식 문서 기준 — `context: fork` + `agent:` 는 **공식 스킬 문법**이다("Set to `fork` to run in a forked subagent context", skills.md). 그러나 **PreToolUse/PostToolUse 훅이 fork 서브에이전트의 도구 호출에서 발화하는지는 공식적으로 미문서화**이며(라이프사이클 다이어그램상 별도 분기), 훅 입력 JSON 에 **에이전트 식별자 필드가 없다**(`tool_name`/`tool_input`/`cwd`/`session_id` 만). 따라서:
> - 강제는 **main 컨텍스트 행위(developer 의 route.ts 쓰기·테스트 위조)** 에만 의존하도록 설계했다(이 설계는 R1 결과와 무관하게 안전).
> - 백플로우 차단은 에이전트 신원이 아니라 **파일시스템 잠금(`.frd-tdd/locks/`)** 으로 구현(신원 필드가 없으므로 유일하게 견고한 방법).
> - fork 에이전트(test/cto/qa/integration)는 훅이 아니라 *에이전트 프롬프트 규율 + qa-runner 단일 기록 + 증거 의무*로 통제한다.
> - **확장점**: `SubagentStart`/`SubagentStop` 훅은 **에이전트 타입 matcher** 를 받는다(sub-agents.md) — 향후 fork 에이전트 경계에 거버넌스를 걸 수 있는 지점.
> - 권장: 본인 Claude Code 런타임에서 "서브에이전트 Write 시 PreToolUse 발화 여부"를 1회 실증하면, 발화 시 fork 에이전트에도 2b/2c 를 보너스로 적용 가능.

## 활성화

플러그인으로 로드:

```
/plugin marketplace add ./frd-tdd-harness
/plugin install frd-tdd-harness@kippolio-harness-marketplace
```

또는 빠른 검증 — 단일 훅 동작 테스트:

```bash
# 2b: 테스트 없는 구현 쓰기 → 차단
echo '{"tool_name":"Write","tool_input":{"file_path":"src/app/api/x/route.ts"}}' \
  | bash frd-tdd-harness/hooks/pre-tool-use.sh ; echo "exit=$?"   # → exit 2 (테스트 없음)

# 2d: 미완('[ ]') 체크리스트가 있으면 정지 차단 / 전부 '[x]' 면 정지 허용
mkdir -p docs/frd/demo .frd-tdd/checklists && : > docs/frd/demo/frd.md
printf -- '- [ ] 미완\n' > .frd-tdd/checklists/demo.md
echo '{}' | bash frd-tdd-harness/hooks/stop.sh ; echo "exit=$?"   # → exit 2 (계속 개발)
printf -- '- [x] 완료 (증거: route.ts:L1)\n' > .frd-tdd/checklists/demo.md
echo '{}' | bash frd-tdd-harness/hooks/stop.sh ; echo "exit=$?"   # → exit 0 (종료 가능)
rm -rf docs/frd/demo .frd-tdd
```

## 로드맵 (다음 벽)

- **2f QA 사다리 강화** — 통합 단계를 별도 vitest 프로젝트/CI 잡으로 분리, 커버리지 게이트 수치화.
- **R1 실증 확인** — Claude Code 런타임에서 PreToolUse/PostToolUse 훅이 서브에이전트 안에서 발화하는지 1회 검증(발화하면 fork 에이전트에도 2b/2c 보너스 적용 가능).
- **오실레이션/플래키 자동 격리 튜닝** — `qa-runner` 의 N(재시도)·K(회귀) 임계 조정.
