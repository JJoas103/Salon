<div align="center">

# 💇 HAIR RESERVE

### 손님·점주·관리자를 하나의 흐름으로 잇는 미용실 예약 플랫폼

예약을 '잡는 것'에서 끝내지 않고 **결제 · 매장 운영 · 재방문**까지 하나의 예약 데이터로 묶었습니다

[<img src="https://img.shields.io/badge/프로젝트 기간-2026.06.15~2026.08.21-green?style=flat"/>]()
[<img src="https://img.shields.io/badge/인원-6명-blue?style=flat"/>](#-팀원-및-역할)
[<img src="https://img.shields.io/badge/release-v1.0--soldesk-yellow?style=flat"/>](https://github.com/JJoas103/Salon/releases/tag/v1.0-soldesk)

[🏷 팀 최종 버전 v1.0-soldesk](https://github.com/JJoas103/Salon/tree/v1.0-soldesk)
<!-- TODO: 영상 링크·발표 자료 PDF 가 준비되면 위 줄 앞에 복구
[🎬 시연 영상](#) · [📑 발표 자료](docs/HAIR-RESERVE-presentation.pdf) ·
-->

<!-- TODO: 예약 → 결제 흐름 GIF 를 docs/images 에 넣은 뒤 주석 해제
<img src="docs/images/reservation-flow.gif" width="560"/>
-->

</div>

### ✨ 주요 기술 포인트
- **동시 예약 충돌 방지** — 조건부 INSERT + 10분 임시 선점, 디자이너 휴무까지 예약 가능 시간에 반영
- **확장 가능한 결제 구조** — 카카오페이 신 오픈API, `PaymentGateway`로 결제수단 분리, 쿠폰·적립금 정산과 트랜잭션 롤백
- **WebSocket 연결 하나로 상담 + 알림** — 알림 종류가 늘어도 새 연결 없이 이벤트 타입만 분기
- **Elasticsearch 매장 검색** — 기동 시 전체 색인 + 매장 수정 시 증분 갱신
- **AI 시술 상담** — Python FastAPI 서버로 분리, Spring이 HTTP로 호출

<br/>

## 📝 기획 의도
| 지금의 미용실 예약 | HAIR RESERVE |
|---|---|
| 네이버 예약·인스타 DM·전화… 매장마다 예약 창구가 다름 | 예약·결제·리뷰가 한 흐름 |
| 예약 이후는 매장이 따로 관리 | 디자이너 휴무까지 예약 가능 시간에 반영 |
| 거절·노쇼를 구분해 기록할 수단이 없어 정산 근거가 남지 않음 | 예약 거절·노쇼를 유형별로 기록 |
| 예약이 결제·리뷰·재방문으로 이어지지 않아 매장에 데이터가 안 남음 | 손님·점주·관리자가 같은 예약 데이터를 공유 |

예약 도구가 아니라, **세 역할이 같은 데이터를 보는 운영 흐름**으로 설계했습니다.

<br/>

## 👥 누가 쓰는가
| 사용자 | 흐름 | 주요 기능 |
|:---:|---|---|
| 손님 | 탐색 → 예약 → 결제 → 리뷰·커뮤니티 | 광고 배너·추천 카테고리(인기·거리·평점순)·지도/키워드 검색, 리뷰·찜, 쿠폰·적립금 결제, 예약 내역·Google Calendar 연동, 1:1 상담·실시간 알림, AI 시술 상담, 커뮤니티 |
| 점주 | 입점 승인 → 매장 운영 → 예약 처리 | 2단계 승인으로 입점, 매장 정보·영업시간·시술 메뉴·공지 관리, 디자이너 등록·휴무일 관리, 일별 예약 현황판·확정·거절·노쇼 처리 |
| 관리자 | 심사 → 운영 → 관리 | 회원 관리·점주 승격/강등, 매장 2차 승인, 쿠폰 발행, 광고 배너 운영, 커뮤니티 신고 검토·블라인드·제재 |

> 역할은 `ADMIN` / `OWNER` / `CUSTOMER` 3종이며, 로그인 시 회원 유형에서 자동으로 부여됩니다.

<br/>

## 🖥 화면 구성
> 손님이 만든 예약 하나가 점주와 관리자 화면을 차례로 지나갑니다.

|① 손님 · 매장 탐색|① 손님 · 예약 / 결제|
|:---:|:---:|
|<img src="docs/images/main.png" width="400"/>|<img src="docs/images/checkout.png" width="400"/>|
|**② 점주 · 예약 현황판**|**③ 관리자 · 매장 승인**|
|<img src="docs/images/owner-schedule.png" width="400"/>|<img src="docs/images/admin.png" width="400"/>|

<details>
<summary>더 보기 (AI 상담 · 1:1 상담 · 커뮤니티 · 예약 내역)</summary>

|AI 시술 상담|1:1 상담 · 알림|
|:---:|:---:|
|<img src="docs/images/ai-chat.png" width="400"/>|<img src="docs/images/chat.png" width="400"/>|
|**커뮤니티**|**예약 내역**|
|<img src="docs/images/community.png" width="400"/>|<img src="docs/images/history.png" width="400"/>|

</details>

<br/>

## 💁‍♂️ 팀원 및 역할
<!-- TODO: 팀원 GitHub 아이디 확인 후 링크 수정 -->
| 이름 | 역할 | 담당 기능 |
|:---:|:---:|---|
| [수겸](https://github.com/JJoas103) | 팀장 · 예약/결제 | 예약·결제 도메인 설계 및 DB 스키마 설계, 공통 로직 선구현<br/>예약(예약 가능 시간 계산·자리 선점), 결제(Checkout·카카오페이·`PaymentGateway`)<br/>쿠폰(발행·쿠폰함·코드 등록·점유/확정/반납/환불), 적립금(사용·리뷰 적립)<br/>미용실 검색(카카오맵·Elasticsearch), 매장 1:1 상담 채팅(WebSocket)<br/>기능 브랜치 병합·통합 |
| [유빈](https://github.com/yubin020114-afk) | 메인 · 리뷰/찜 · 광고 | 메인 미용실 추천 카테고리(인기순·거리순·평점순), 미용실 카드 ↔ 예약 검색 연동<br/>리뷰 작성·조회·내 리뷰 관리, 찜 추가·해제·찜 목록<br/>관리자 광고 배너 관리(등록·수정·삭제, 이미지, 노출 순서·기간·활성 상태) |
| [도율](https://github.com/8192KB) | AI 상담 · 점주/회원 관리 | AI 시술 상담 챗봇(시술 추천·매장 안내)<br/>점주 예약 현황 관리(일별 예약 현황판, 예약 거절·노쇼 처리)<br/>관리자 회원 관리(검색·통계·점주 승격/강등) |
| [용찬](#) | 예약 내역 · 캘린더 | 예약 내역 조회(예약 상태, 미용실·디자이너·시술 정보)<br/>Google Calendar 일정 등록 연동 |
| [병휴](#) | 커뮤니티 · 신고/제재 | 커뮤니티 게시글·댓글, 게시글·댓글 신고<br/>리뷰 사진 첨부, 매장 상세 공지사항·리뷰 탭 연동<br/>관리자 신고 처리(블라인드·삭제 승인/기각), 작성자 제재·해제<br/>구글/네이버 소셜 로그인(OAuth2) |
| [창모](#) | 알림 · 점주 매장관리 | 실시간 알림 시스템(예약 상태 변경·쿠폰 발급·1:1 상담·찜 매장 공지, 벨 아이콘 드롭다운, 알림 설정 연동)<br/>마이페이지 통합 정보 변경 모달, 프로필 이미지 업로드<br/>점주 매장정보 관리(기본정보·영업시간·시술 메뉴·이벤트/공지), 직원(디자이너) 관리<br/>2단계 매장 승인 워크플로, 필수 정보 체크리스트<br/>디자이너 휴무일을 예약 가능 시간 계산에 반영 |

<br/>

## 🗂️ 주요 API
> 예약·결제 흐름 기준. 화면 1~4단계는 조회만 하고, **DB 쓰기는 5단계 한 곳**에서만 일어나도록 설계했습니다.

| 단계 | Method | URL | 설명 |
|:---:|:---:|---|---|
| 1 | GET | `/common/reserve` | 매장·시술·디자이너 목록 |
| 2 | GET | `/common/reserve/stylist-schedule` | 예약 가능 날짜 (JSON) |
| 3 | GET | `/common/reserve/slots` | 해당 날짜의 예약 가능 시간대 (JSON) |
| 4 | GET | `/common/reserve/checkout` | 결제 확인 화면 + 금액 계산 |
| - | POST | `/common/reserve/checkout/quote` | 쿠폰·적립금 적용 금액 재계산 |
| 5 | POST | `/common/reserve` | **자리 선점 + 결제 준비** |
| - | GET | `/common/reserve/payment/{provider}/approve` | 결제 승인 콜백 |
| - | GET | `/common/reserve/payment/{provider}/cancel`, `/fail` | 결제 취소·실패 콜백 (선점 해제) |

<br/>

## ⚙ 기술 스택
### Back-end
<img src="https://img.shields.io/badge/Java 17-007396?style=for-the-badge&logo=openjdk&logoColor=white"/> <img src="https://img.shields.io/badge/Spring MVC 5.3-6DB33F?style=for-the-badge&logo=spring&logoColor=white"/> <img src="https://img.shields.io/badge/Spring Security 5.8-6DB33F?style=for-the-badge&logo=springsecurity&logoColor=white"/> <img src="https://img.shields.io/badge/MyBatis 3.5-DC382D?style=for-the-badge&logoColor=white"/> <img src="https://img.shields.io/badge/MySQL 8-4479A1?style=for-the-badge&logo=mysql&logoColor=white"/> <img src="https://img.shields.io/badge/Elasticsearch 8-005571?style=for-the-badge&logo=elasticsearch&logoColor=white"/> <img src="https://img.shields.io/badge/WebSocket (STOMP)-010101?style=for-the-badge&logo=socketdotio&logoColor=white"/>

### Front-end
<img src="https://img.shields.io/badge/JSP · JSTL-007396?style=for-the-badge&logoColor=white"/> <img src="https://img.shields.io/badge/JavaScript-F7DF1E?style=for-the-badge&logo=javascript&logoColor=black"/> <img src="https://img.shields.io/badge/HTML5-E34F26?style=for-the-badge&logo=html5&logoColor=white"/> <img src="https://img.shields.io/badge/CSS3-1572B6?style=for-the-badge&logo=css3&logoColor=white"/>

### AI
<img src="https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white"/> <img src="https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white"/> <img src="https://img.shields.io/badge/LangChain-1C3C3C?style=for-the-badge&logo=langchain&logoColor=white"/>

### 외부 연동
<img src="https://img.shields.io/badge/KakaoPay-FFCD00?style=for-the-badge&logo=kakao&logoColor=black"/> <img src="https://img.shields.io/badge/Kakao Map-FFCD00?style=for-the-badge&logo=kakao&logoColor=black"/> <img src="https://img.shields.io/badge/OAuth2 (Google·Naver)-4285F4?style=for-the-badge&logo=google&logoColor=white"/> <img src="https://img.shields.io/badge/Google Calendar-4285F4?style=for-the-badge&logo=googlecalendar&logoColor=white"/>

### Infra · Tools
<img src="https://img.shields.io/badge/Tomcat 9-F8DC75?style=for-the-badge&logo=apachetomcat&logoColor=black"/> <img src="https://img.shields.io/badge/Maven-C71A36?style=for-the-badge&logo=apachemaven&logoColor=white"/> <img src="https://img.shields.io/badge/Git-F05032?style=for-the-badge&logo=git&logoColor=white"/> <img src="https://img.shields.io/badge/GitHub-181717?style=for-the-badge&logo=github&logoColor=white"/>

### 🤔 기술 선택 이유
<!-- TODO: 실제 선택 이유에 맞게 다듬기 -->
- **Spring Boot 대신 Spring MVC + XML 설정** — SI·공공 프로젝트에서 여전히 많이 쓰이는 전자정부 프레임워크 계열 구조를 직접 다뤄보기 위해 선택했습니다. DispatcherServlet, Root/Web 컨텍스트 분리, ViewResolver를 자동 설정 없이 구성하면서 Spring이 요청을 처리하는 흐름을 이해했습니다.
- **JPA 대신 MyBatis** — 예약 가능 시간 계산, 조건부 INSERT처럼 SQL을 직접 통제해야 하는 로직이 많았고, 팀원 모두 SQL에 익숙해 학습 비용이 낮았습니다.
- **카카오페이 신 오픈API** — 구 API의 신규 연동이 종료되어, 외부 정책 변화까지 감안해 신 오픈API로 연동했습니다.
- **OAuth2 + 이메일 로그인 공존** — 구글·네이버 로그인을 기존 이메일 로그인과 함께 쓰고, 같은 이메일이면 하나의 계정으로 연결합니다.
- **WebSocket(STOMP) 연결 공유** — 1:1 상담과 알림이 연결 하나를 함께 쓰고, 알림 종류가 늘어도 새 연결 없이 이벤트 타입만 분기합니다.
- **Elasticsearch** — 미용실 이름·지역·시술을 함께 검색할 때 `LIKE` 검색의 한계(형태소, 정확도 정렬)를 보완하기 위해 도입했습니다.
- **AI 서버 분리(FastAPI)** — LLM 같은 Python 생태계를 쓰기 위해 Spring 애플리케이션과 별도 서버로 분리하고, Spring에서 HTTP로 호출합니다.

<br/>

## 🛠️ 아키텍처
> Spring MVC WAR 한 덩어리에 Elasticsearch 검색과 Python AI 상담 서버를 붙인 하이브리드 구조

<!-- TODO: 아키텍처 다이어그램 이미지로 교체 가능 (발표 자료 6쪽) -->
```
[Browser (JSP · JSTL · JS)]
        │  HTTP / WebSocket(STOMP: 1:1 상담 · 알림 공유)
        ▼
[Tomcat 9 ─ Spring MVC 5 + Spring Security 5]  (WAR)
  Controller → Service → Mapper(Interface) → Mapper XML → [MySQL 8 · 25개 테이블]
        │                    │
        │                    ├─ PaymentGateway ────→ [KakaoPay 오픈API]
        │                    ├─ SalonSearchService ─→ [Elasticsearch 8]  (기동 시 전체 색인 + 수정 시 증분 갱신)
        │                    └─ AiChatController ───→ [AI 상담 서버 (Python · FastAPI)]  (HTTP)
        └─ Role: ADMIN / OWNER / CUSTOMER  (Form Login · OAuth2)
```

📌 [ERD 보기](docs/salu-erd.dbml) <!-- TODO: dbdiagram.io 이미지로 교체 추천 -->

<br/>

## 🔥 트러블슈팅

### 1. 같은 시간에 중복 예약이 생길 수 있는 문제 `담당: 수겸`
- **문제** — "빈 자리인지 조회 → INSERT" 두 단계로 처리하면, 조회와 INSERT 사이에 다른 사용자가 같은 디자이너·같은 시각을 먼저 예약할 수 있었습니다.
- **해결** — 확인과 삽입을 하나의 SQL로 합친 조건부 INSERT를 적용했습니다.
  ```sql
  INSERT INTO Reservations (...)
  SELECT ... FROM DUAL
  WHERE NOT EXISTS (
      SELECT 1 FROM (SELECT ... FROM Reservations) r
      WHERE r.stylist_id = #{stylistId}
        AND r.reservation_time = #{reservationTime}
        AND (r.status IN ('confirmed','completed')
             OR (r.status = 'pending' AND r.created_at > NOW() - INTERVAL 10 MINUTE))
  )
  ```
  결제 진행 중인 예약은 `pending` 상태로 **10분간 자리를 선점**하고, 결제하지 않고 이탈하면 자동으로 자리가 풀리도록 했습니다.
- **개선 계획** — 동시 요청이 아주 짧은 간격으로 들어오면 두 요청이 모두 조건을 통과할 수 있습니다. `(stylist_id, reservation_time)` 유니크 인덱스를 추가하고 중복 키 예외를 처리하는 방식으로 보완할 예정입니다.

### 2. 결제수단이 늘어날 때마다 컨트롤러가 바뀌는 문제 `담당: 수겸`
- **문제** — 카카오페이 외에 쿠폰·적립금으로 결제 금액이 0원이 되는 경우가 생기면서, 결제수단마다 `if` 분기가 컨트롤러에 쌓였습니다.
- **해결** — `PaymentGateway` 인터페이스(`ready` / `approve`)를 만들고 `KakaoPayGateway`, `ZeroAmountGateway`로 구현을 분리했습니다. `PaymentGatewayResolver`가 Spring이 주입한 구현체 목록을 `provider` 이름으로 매핑합니다.
- **결과** — 새 결제수단은 구현체에 `@Service`만 붙이면 등록되고, 컨트롤러와 Resolver는 수정하지 않아도 됩니다. 콜백 URL로 들어오는 `provider` 값은 Resolver에서 검증해서 조작된 값을 차단합니다.

### 3. 결제 금액 위변조 · 쿠폰/적립금 정합성 `담당: 수겸`
- **문제** — 화면에서 계산한 금액을 그대로 받으면 요청을 조작해 1원 결제가 가능했습니다. 또 결제 실패나 취소 시 사용한 쿠폰과 적립금이 사라지는 문제가 있었습니다.
- **해결**
  - 결제 금액은 폼 값을 쓰지 않고 서버에서 `quote()`로 **다시 계산**합니다.
  - 쿠폰은 `점유 → 확정 / 반납 / 환불` 상태로 관리하고, **할인이 실제로 적용될 때만** 예약에 묶이게 했습니다.
  - 예약 생성, 적립금 차감, 쿠폰 점유를 하나의 `@Transactional`로 묶어서 중간에 실패하면 전부 롤백되게 했습니다.

### 4. 카카오페이 구 API 신규 연동 종료
- **문제** — 개발 도중 카카오페이 구 결제 API의 신규 연동이 종료되었습니다.
- **해결** — 신 오픈API로 전환했습니다. 결제 로직이 `PaymentGateway` 구현체 안에 모여 있어서 다른 코드에 영향을 주지 않고 교체할 수 있었습니다. <!-- TODO: 실제 전환 과정(인증 방식·엔드포인트 차이 등) 보강 -->

### 5. 매장을 수정해도 검색 결과에 반영되지 않던 문제
- **문제** — 서버 기동 시에만 Elasticsearch 색인을 만들어서, 점주가 매장 정보를 수정해도 검색 결과는 이전 정보 그대로였습니다.
- **해결** — 기동 시 전체 색인은 유지하고, 매장 수정 시 해당 문서만 다시 색인하는 **증분 갱신**을 도입했습니다.

### 6. 참조 테이블이 많아 매장·회원을 삭제할 수 없던 문제
- **문제** — 매장(`Salons`)을 참조하는 테이블이 많아, 실제로 행을 삭제하면 외래키 오류가 발생했습니다.
- **해결** — 하드 삭제 대신 `Salons.closed_at`, `Users.deleted_at`으로 표시하는 **소프트 삭제**로 전환하고, 조회 시 해당 컬럼으로 걸러내도록 했습니다. 예약·결제 기록도 그대로 남아 정산 근거가 유지됩니다.

<!-- TODO: 4~6번 담당자 표기 추가, 팀원 트러블슈팅도 같은 형식으로 추가 가능 -->

<br/>

## 🤝 협업 방식
- **브랜치 전략** — `main` + 기능 단위 `feature/*` 브랜치로 병렬 개발 후 `main`에 병합 (팀 기간 누적 커밋 220여 개)
- **공통 로직 선구현** — 인증, 공통 레이아웃, VO·컬럼 네이밍 규칙(camelCase ↔ snake_case)을 먼저 정해 팀원 간 코드 스타일 통일
- **일일 스크럼** — 짧은 과업 사이클로 진행 상황 공유, 먼저 끝낸 팀원에게 추가 기능 배분

<br/>

## 🚀 향후 개선 방향
- [ ] 예약 슬롯 유니크 인덱스 추가로 동시 예약 완전 차단
- [ ] WebSocket 재연결 시 놓친 알림 배지 보정
- [ ] 테스트 코드 도입
- [ ] CSRF 보호 활성화
- [ ] 배포 설정 분리 (DB 접속 정보 등 환경별 분리)

<br/>

## ▶️ 실행 방법
**요구 사항**: JDK 17, Maven, MySQL 8, **Tomcat 9** (`javax.servlet` 기반이라 Tomcat 10 이상에서는 동작하지 않습니다)

```bash
# 1. 클론
git clone https://github.com/JJoas103/Salon.git
cd Salon

# 2. DB 생성 (salu 데이터베이스 + 전체 테이블)
mysql -u root -p < sql/schema.sql
mysql -u root -p salu < dummydata_original.sql   # 샘플 데이터 (선택)

# 3. DB 접속 정보 수정
#    src/main/resources/properties/db.properties

# 4. 빌드 & 배포
mvn clean package -DskipTests
#    target/salu.war 를 Tomcat webapps/ROOT.war 로 복사 (deploy.sh / deploy.bat 사용 가능)
```

접속: `http://localhost:8080/`

<details>
<summary>선택 기능 설정 (Elasticsearch · AI 상담 서버 · 카카오페이)</summary>

- Elasticsearch 설정: [docs/elasticsearch-todo.md](docs/elasticsearch-todo.md)
- AI 상담 서버 설정: [docs/ai-service-세팅가이드.md](docs/ai-service-세팅가이드.md)
- 카카오페이: 테스트 가맹점 키 설정 필요 <!-- TODO: 설정 위치 기재 -->

</details>

<br/>

## 📅 진행 이력
| 기간 | 내용 |
|---|---|
| 2026.06.15 ~ 2026.08.21 | 6인 팀 프로젝트 ([v1.0-soldesk](https://github.com/JJoas103/Salon/releases/tag/v1.0-soldesk)) |
| 2026.12 ~ | 유지보수 및 기능 개선 ([향후 개선 방향](#-향후-개선-방향)) |
