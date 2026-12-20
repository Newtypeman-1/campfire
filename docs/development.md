# 개발 환경

## 도구 설치

macOS에서는 Homebrew로 설치한다.

```bash
brew install rojo lune luau stylua selene
```

확인한 버전: Rojo 7.8.0, Lune 0.11.2, Luau 0.750, StyLua 2.7.0, Selene 0.33.0.

Roblox Studio와 Studio용 Rojo 플러그인도 필요하다. 플러그인은 Studio의 플러그인 마켓에서 "Rojo"를 찾아 설치한다.

## Studio에서 플레이하기

1. 저장소 루트에서 동기화 서버를 켠다.

   ```bash
   rojo serve
   ```

2. Studio에서 빈 Baseplate 플레이스를 열고, 기본 Baseplate와 SpawnLocation은 지운다.
3. Rojo 플러그인에서 Connect를 누른다. `src/`의 코드와 임시 땅, 스폰 위치가 Studio로 들어온다.
4. Play를 누르면 산행이 혼자서도 바로 시작된다. 여러 명은 Test 탭의 Clients and Servers에서 인원을 정해 확인한다.

동기화 없이 플레이스 파일만 만들 수도 있다.

```bash
rojo build -o build/campfire.rbxlx
```

## 검사

```bash
lune run tests/run
```

산행 규칙 테스트를 Studio 없이 돌린다. 파일 이름 일부를 붙이면 그 파일만 돌린다(`lune run tests/run hike`).

```bash
luau-analyze src/shared
```

`src/shared`의 타입을 검사한다. 이 폴더는 로블록스 API를 쓰지 않아서 로블록스 타입 정의 없이 검사할 수 있다.

```bash
selene generate-roblox-std
```

```bash
selene src
```

린트. 처음 한 번은 로블록스 표준 라이브러리 정의(`roblox.yml`)를 만들어야 한다.

```bash
stylua --check src tests
```

포맷 검사. `--check`를 빼면 고친다.

## 구조

- `src/shared`: 산행 규칙과 수치 설정. 로블록스 API를 쓰지 않는다. 테스트 경계는 산행 규칙 모듈 하나다.
- `src/server`: 서버 연결층. 로블록스 이벤트를 산행 규칙에 넘기고, 사건을 월드와 Player 속성에 반영한다.
- `src/client`: 화면과 연출.
- `tests`: Lune 테스트.

## 모델 갈아 끼우기

모닥불, 텐트, 쉼터, 나무는 임시 모델을 코드로 세운다. Studio에서 `ServerStorage`에 `Models` 폴더를 만들고 `Campfire`, `Tent`, `Shelter`, `Tree` 모델을 넣으면 임시 모델 대신 그 모델을 쓴다. 모델마다 바닥 중앙에 PrimaryPart를 두어야 이름표와 근접 버튼이 제자리에 붙는다. 모닥불 모델 안의 `Fire`와 `PointLight`는 통나무를 넣을 때 잠깐 커진다. 모닥불 모델 안에 `Sound`가 있으면 그 소리를 모닥불 소리로 쓴다. 텐트와 쉼터 모델 안에 `ShelterZone`이라는 고정(Anchored) 파트를 두면 그 상자를 쉼터 영역으로 쓰고, 없으면 기준점 위에 정해진 크기의 상자를 만든다. 장마 동안 이 상자 밖에 서 있으면 온기를 잃는다.

## 소리 넣기

소리 에셋 ID는 `src/shared/Assets.luau`에 모여 있다. 처음에는 비어 있어서 소리가 나지 않는다.

1. Studio의 Toolbox(Creator Store)에서 Audio를 고르고, 만든 사람을 Roblox로 거른다. 원작 wav나 스타크래프트 효과음은 쓰지 않는다.
2. 모닥불 타는 소리, 빗소리, 바람 소리를 하나씩 골라 에셋 ID를 복사한다.
3. `fireSound`, `rainSound`, `windSound`(장마 바람)에 `"rbxassetid://숫자"` 꼴로 넣는다.

## 분위기

안개와 빛은 `default.project.json`의 `Lighting`과 `Atmosphere` 설정이 정한다. 가는 비와 빗소리, 도입 문구는 클라이언트가 만든다. 빗줄기 수는 그래픽 품질에 따라 줄어든다. 저사양 확인은 Studio의 기기 에뮬레이션에서 모바일 기기를 고르고 그래픽 품질을 낮춰서 한다.

## 게시할 때

Game Settings에서 서버 최대 인원을 4명으로 정한다. 산행 규칙도 5번째 사람을 거절해서 내보내지만, 매칭 단계에서 막는 게 낫다.
