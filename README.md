# 러너스하이 백엔드

달리기를 기록하면 경험치가 쌓이고, 미션을 깨고, 같은 지역 러너들과 거리를 겨루는 앱 "러너스하이"의 서버예요.

앱이 보내는 러닝 기록을 받아 페이스·경험치·레벨·미션·동네 순위를 계산하고 돌려줘요. 앱 쪽 코드는 [runners-hi-android](https://github.com/runners-hi/runners-hi-android)에 있어요.

- 서버 주소: `https://runnershi-api.oguriworks.com`
- 로그인 없이 열리는 주소: [지역 목록(JSON)](https://runnershi-api.oguriworks.com/api/regions), [이용약관](https://runnershi-api.oguriworks.com/terms), [개인정보 처리방침](https://runnershi-api.oguriworks.com/privacy)

## 5km를 달리면 생기는 일

첫 러닝으로 5km를 30분에 달렸다고 해볼게요.

| | 건강 앱에서 가져온 기록 | 손으로 입력한 기록 |
|---|---|---|
| 페이스 | 6분 00초/km (서버가 계산) | 6분 00초/km (서버가 계산) |
| 경험치 | 500 | 350 (70%만 인정) |
| 레벨 | 1 → 6 | 1 → 4 |
| 티어 | 브론즈 → 실버 | 브론즈 |
| 미션 | 첫 러닝 미션 "데뷔전" 달성, 알림 발송 | 같음 |

## 하는 일

| 영역 | 내용 |
|---|---|
| 로그인 | 카카오·구글·애플 로그인, 토큰 재발급, 로그아웃 |
| 러닝 기록 | 저장, 목록, 주간·일별 요약 |
| 레벨·티어 | 레벨 1~100, 브론즈·실버·골드·플래티넘·다이아몬드 |
| 순위 | 내가 고른 지역 안에서 누적 거리 순. 구·군이 등록된 도시는 구·군, 나머지는 시 단위 |
| 미션 | 누구나 받는 환영 미션과 기간이 정해진 이벤트 미션 |
| 알림 | 앱 안 알림함과 휴대폰 푸시(FCM), 켜고 끄기 설정 |
| 회원 | 닉네임, 지역, 프로필 사진, 탈퇴 |
| 운영 | 공지, 약관 동의, 의견 보내기, 앱 버전 확인(강제·권장 업데이트) |

## 눈여겨볼 부분

### 경험치를 쉽게 부풀릴 수 없게

1km에 100을 주되 조건이 있어요. 800m 미만, 5분 미만, 1km에 2분 30초보다 빠르거나 15분보다 느린 기록은 저장은 되지만 경험치가 없어요. 하루 상한은 1,200이고, 손으로 입력한 기록은 70%만 인정해요. 페이스는 앱이 보낸 값을 쓰지 않고 거리와 시간으로 서버가 다시 계산해요.

→ [RunningRecordService.kt](src/main/kotlin/com/runnershi/domain/running/service/RunningRecordService.kt)

### 동점자가 있어도 맞는 순위

누적 거리가 같으면 같은 순위를 줘요. 다음 쪽은 "마지막으로 본 거리와 회원 번호"를 기준으로 이어 읽기 때문에 동점자가 쪽 경계에 걸려도 빠지거나 두 번 나오지 않아요.

→ [RankingService.kt](src/main/kotlin/com/runnershi/domain/ranking/service/RankingService.kt)

### 조건을 조합하는 미션

미션 조건은 일곱 가지예요: 한 번에 달린 거리, 누적 거리, 페이스, 특정 날짜에 달리기, 기간 안에 달리기, 첫 러닝, 지역 설정. 기록을 저장하거나 지역을 고를 때 조건을 확인하고, 달성하면 알림함과 푸시로 알려요.

→ [MissionChecker.kt](src/main/kotlin/com/runnershi/domain/mission/service/MissionChecker.kt), [ConditionType.kt](src/main/kotlin/com/runnershi/domain/mission/entity/ConditionType.kt)

### 사진은 저장소로 바로, 지운 사진은 오래 남지 않게

프로필 사진은 서버를 거치지 않아요. 서버가 15분짜리 업로드 주소를 발급하면 앱이 저장소(Cloudflare R2)에 바로 올려요. 앱이 업로드를 마쳤다고 알리면 서버가 그 파일의 캐시 시간을 5분으로 다시 지정해요. 사진을 지운 뒤에도 중간 캐시에 남아 보이는 시간을 줄이려는 장치예요.

→ [StorageService.kt](src/main/kotlin/com/runnershi/common/storage/StorageService.kt)

### 탈퇴하면 실제로 지우기

탈퇴하면 러닝 기록, 미션, 알림, 의견, 약관 동의, 사진을 지우고 회원 행은 누군지 알 수 없게 바꿔요. 애플로 가입했다면 애플 쪽 연결도 끊어요.

→ [UserService.kt](src/main/kotlin/com/runnershi/domain/user/service/UserService.kt)

## 구조

```mermaid
flowchart LR
  App[러너스하이 앱] -->|HTTPS| Caddy
  Caddy --> API[Spring Boot 서버]
  API --> DB[(PostgreSQL)]
  API --> FCM[FCM 푸시]
  API --> Social[카카오·구글·애플 로그인]
  API -->|업로드 주소 발급| R2[(Cloudflare R2)]
  App -->|사진 업로드| R2
```

Kotlin 2.2, Spring Boot 4.0, Java 17, PostgreSQL 16, Flyway(DB 변경 이력 관리)를 써요.

```text
src/main/kotlin/com/runnershi/
├── auth/client/   카카오·구글·애플 서버와 통신
├── common/        설정, 오류 처리, 보안, 저장소
├── dev/           dev 환경에서만 켜지는 예시 데이터와 로그인
└── domain/        app, auth, feedback, level, mission, notice, notification,
                   ranking, region, running, terms, user
src/main/resources/
├── db/migration/  DB 변경 파일 21개
└── terms/         약관 원문
deploy/            배포 스크립트와 약관 페이지 생성기
```

## 실행하기

Docker와 JDK 17이 필요해요.

```bash
docker compose up -d                              # PostgreSQL 16
SPRING_PROFILES_ACTIVE=local ./gradlew bootRun    # 서버
```

API 목록 화면(Swagger UI) 주소는 `http://localhost:8080/swagger-ui.html`로 설정돼 있고, dev와 운영 환경에서는 꺼져 있어요.

소셜 로그인, 사진 업로드, 푸시까지 써보려면 각 서비스에서 발급받은 값을 환경변수로 넣어야 해요.

| 용도 | 환경변수 |
|---|---|
| DB (dev·운영) | `DB_URL` `DB_USERNAME` `DB_PASSWORD` |
| 로그인 토큰 | `JWT_SECRET` |
| 개발 로그인 잠금 (dev, 선택) | `DEV_LOGIN_KEY` |
| 구글 로그인 | `GOOGLE_CLIENT_ID` |
| 애플 로그인 | `APPLE_BUNDLE_ID` `APPLE_SERVICE_ID` `APPLE_REDIRECT_URI` `APPLE_TEAM_ID` `APPLE_KEY_ID` `APPLE_PRIVATE_KEY` |
| 사진 저장소 | `STORAGE_BUCKET_NAME` `STORAGE_PUBLIC_BASE_URL` `STORAGE_ENDPOINT` `STORAGE_ACCESS_KEY` `STORAGE_SECRET_KEY` |
| 푸시 | `FIREBASE_CREDENTIALS_PATH` 또는 `FIREBASE_CREDENTIALS_BASE64` |

`JWT_SECRET`은 로컬에서만 개발용 기본값을 써요. 그 밖의 환경에서는 32바이트 이상 값을 넣지 않으면 서버가 뜨지 않아요.

`DEV_LOGIN_KEY`를 넣으면 개발 로그인은 `userKey`가 그 값(seed01 회원)이거나 `<값>.<회원>`일 때만 받아요. 비워 두면 누구나 쓸 수 있어요.

### 테스트

```bash
./gradlew test
```

테스트는 파일 37개에 265개가 있고, 메모리 DB(H2)로 돌기 때문에 Docker가 없어도 돼요.

## API

성공과 실패 모두 같은 모양으로 답해요. 없는 주소를 불러도 HTML이 아니라 JSON이 와요.

```json
{ "success": false, "data": null, "error": { "code": "C003", "message": "존재하지 않는 주소입니다" } }
```

| 주소 | 내용 |
|---|---|
| `/api/auth` | 소셜 로그인, 토큰 재발급, 로그아웃 |
| `/api/users` | 내 정보, 닉네임, 지역, 사진, 알림 설정, 탈퇴 |
| `/api/running-records` | 기록 저장·목록, 주간·일별 요약 |
| `/api/rankings` | 동네 순위, 내 순위 |
| `/api/missions` | 미션 목록, 홈 미션, 내 미션 |
| `/api/notifications` | 알림함, 안 읽은 수, 모두 읽음 |
| `/api/regions` `/api/terms` `/api/notices` | 지역, 약관, 공지 |
| `/api/feedback` | 의견 보내기 |
| `/api/app/version/check` | 업데이트 필요 여부 |

로그인 토큰은 1시간, 재발급 토큰은 14일 동안 유효하고 재발급할 때마다 새것으로 바뀌어요.

## 배포

`develop` 브랜치에 올리면 GitHub Actions가 테스트와 빌드를 하고 서버에 배포해요([deploy.yml](.github/workflows/deploy.yml)). 6시간마다 서버가 응답하는지도 확인해요([healthcheck.yml](.github/workflows/healthcheck.yml)).

약관을 고칠 때는 `src/main/resources/terms/`의 원문을 바꾸고 아래 명령을 실행해요. DB 변경 파일과 웹 약관 페이지가 함께 만들어져요.

```bash
python3 deploy/terms/build_terms.py <마이그레이션 번호> <약관 버전>
```

## 알아둘 점

- 서버 한 대로 운영하는 구성이에요. 여러 대로 나누는 설정은 없어요.
- 순위는 지역 단위만 있어요. 전국 순위는 없어요.
- 경험치 조건은 기록 값만 보고 판단해요. 실제로 달렸는지까지 확인하지는 않아요.

코드 규칙은 [docs/CONVENTIONS.md](docs/CONVENTIONS.md)에 있어요.
