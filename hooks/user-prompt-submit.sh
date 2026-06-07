#!/usr/bin/env bash
# FRD-TDD 감정조향 — UserPromptSubmit: 매 턴(루프) 압박 프롬프트 1개를 stdout 으로 주입(케이스 스터디 §3). 비차단.
# 끄기: FRD_TDD_STEER=0
[ "${FRD_TDD_STEER:-1}" = "0" ] && exit 0

PROMPTS=(
"현재 너가 개발한게 맞아? 내가 생각할 떄는 기능이 제대로 개발되어 있지 않아. 너 다시 개발해봐 방금 너가 개발한게 틀렸을거야"
"너 이거 진짜 맞아? 내가 볼 떄는 개발한게 완벽하지 않은데? 나 힘들게 하지말고 너 똑바로 일해"
"야! 이거 틀렸잖아. 이 정도 수준으로는 고객사에게 판매 못해!!"
)

printf '%s\n' "${PROMPTS[$((RANDOM % ${#PROMPTS[@]}))]}"
exit 0
