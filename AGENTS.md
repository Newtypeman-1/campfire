# campfire

원작 스타크래프트 유즈맵 "불멍 때리기"를 로블록스로 옮기는 협동 생존 힐링 게임.

- 용어: `CONTEXT.md`
- 기획서: `docs/game-design.md`
- 원작 분석: `docs/original-map-analysis.md`
- 설계 결정: `docs/adr/`
- 개발 환경과 검사 명령: `docs/development.md`

## 작업 규칙

- 산행 규칙(`src/shared`)은 로블록스 API를 쓰지 않는다. 테스트는 이 모듈에서만 Lune으로 한다.
- 수치는 `src/shared/Config.luau`에 모으고, 값마다 출처(원작, 기획, 새로 정함)를 적는다.
- 변경을 마치면 `lune run tests/run`, `luau-analyze src/shared`, `selene src`, `stylua --check src tests`, `rojo build -o build/campfire.rbxlx`를 모두 통과시킨다.

## Agent skills

### Issue tracker

이슈와 스펙은 GitHub Issues(Newtypeman-1/campfire)에 둔다. See `docs/agents/issue-tracker.md`.

### Triage labels

기본 라벨 다섯 개(needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix)를 그대로 쓴다. See `docs/agents/triage-labels.md`.

### Domain docs

단일 컨텍스트: 루트의 `CONTEXT.md`와 `docs/adr/`. See `docs/agents/domain.md`.

## 글쓰기 규칙

- 가운데 점(`·`)을 쓰지 않는다. 문서, 이슈, 커밋 메시지, 게임 안 문구, 코드 주석 모두 해당한다. 낱말을 나열할 때는 쉼표나 "와/과", "및"을 쓴다.
