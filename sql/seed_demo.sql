-- ============================================================
--  salu 시연용 더미 데이터
--  실행:  mysql --default-character-set=utf8mb4 -u root -p salu < sql/seed_demo.sql
--         (Windows 클라이언트는 기본 charset 이 cp949 라 옵션을 빼면 한글이 깨진다.
--          아래 SET NAMES 로도 막아두었지만 옵션까지 주는 쪽이 확실하다)
--
--  몇 번을 실행해도 같은 상태가 된다 (전부 지우고 다시 넣는다).
--  리허설로 예약이 쌓이면 이 파일을 다시 실행해 초기 상태로 되돌린다.
--
--  날짜는 전부 CURDATE() 기준 상대값이라 며칠 뒤에 실행해도 유효하다.
--  절대 날짜를 넣으면 발표 당일에 예약 시간표가 통째로 비어버린다.
--
--  로컬 계정 비밀번호: 기존 DB 의 test 계정들과 같은 해시를 그대로 썼다.
--  (그 계정들에 쓰던 비밀번호로 로그인된다. user2 는 소셜 계정이라 비밀번호 없음)
-- ============================================================

SET NAMES utf8mb4;

USE salu;

SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE Notifications;
TRUNCATE TABLE Point_Transactions;
TRUNCATE TABLE Payments;
TRUNCATE TABLE User_Coupons;
TRUNCATE TABLE Coupons;
TRUNCATE TABLE Promotions;
TRUNCATE TABLE Reviews;
TRUNCATE TABLE Reservations;
TRUNCATE TABLE Stylist_Schedules;
TRUNCATE TABLE Stylists;
TRUNCATE TABLE Salon_Operating_Hours;
TRUNCATE TABLE Services;
TRUNCATE TABLE SalonNotices;
TRUNCATE TABLE Wishlists;
TRUNCATE TABLE Messages;
TRUNCATE TABLE Chats;
TRUNCATE TABLE user_sanctions;
TRUNCATE TABLE comment_reports;
TRUNCATE TABLE post_reports;
TRUNCATE TABLE post_likes;
TRUNCATE TABLE Comments;
TRUNCATE TABLE Posts;
TRUNCATE TABLE Advertisements;
TRUNCATE TABLE OwnerRequests;
TRUNCATE TABLE Salons;
TRUNCATE TABLE Users;

SET FOREIGN_KEY_CHECKS = 1;


-- ============================================================
--  Users — 로컬 계정은 기존 test 계정과 동일한 BCrypt 해시
-- ============================================================
--  1 관리자
--  2 점주 A : 운영중 매장 2개 (강남/홍대) — 시연 본선에서 쓰는 매장
--  3 손님(승격 신청중) : 관리자 1차 승인 대상
--  4 점주 C : 준비중 매장 2개 (필수정보 미입력 / 입력완료)
--  5 손님 1 : 쿠폰·적립금 보유. 예약·결제 시연의 주인공
--  6 손님 2 : 구글 소셜 계정
--  7 손님 3 : 커뮤니티 신고 대상 글 작성자
INSERT INTO Users
    (user_id, email, password, user_name, phone_number, user_type, provider, provider_id, point_balance) VALUES
(1, 'admin@salu.com',  '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq', '관리자',   '010-0000-0001', 'admin',    'local',  NULL, 0),
(2, 'owner@salu.com',  '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq', '김점주',   '010-0000-0002', 'owner',    'local',  NULL, 0),
(3, 'newowner@salu.com','$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq','박승격',   '010-0000-0003', 'customer', 'local',  NULL, 0),
(4, 'owner2@salu.com', '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq', '이준비',   '010-0000-0004', 'owner',    'local',  NULL, 0),
(5, 'user1@salu.com',  '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq', '최손님',   '010-0000-0005', 'customer', 'local',  NULL, 8000),
(6, 'user2@salu.com',  NULL,                                                            '정소셜',   '010-0000-0006', 'customer', 'google', 'google-1001', 1500),
(7, 'user3@salu.com',  '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq', '한작성',   '010-0000-0007', 'customer', 'local',  NULL, 0);

--  8~17 : 매장 리뷰/예약 이력을 채우는 배경 손님들 (guest1~10).
--  시연 주인공(손님1·2·3)의 예약내역·마이페이지가 더미로 뒤덮이면 안 되므로,
--  매장들의 예약·리뷰는 전부 이 계정들 몫으로 돌린다.
--  point_balance 는 0 으로 두고 Point_Transactions 도 만들지 않는다
--  (원장 합계 = point_balance 불변식을 깨지 않기 위해서다).
--
--  뒤쪽 28~60 에 guest11~43 이 더 있다 (18·19·20 이 중간에 끼어 id 가 이어지지 않는다).
--  그래서 아래 결제·리뷰 INSERT 는 id 범위가 아니라 이메일 패턴('guest%@salu.com')으로
--  배경 손님을 골라낸다. id 를 몇 번부터 몇 번까지로 적어두면 계정이 늘 때마다 어긋난다.
INSERT INTO Users
    (user_id, email, password, user_name, phone_number, user_type, provider, provider_id, point_balance)
SELECT 7 + n,
       CONCAT('guest', n, '@salu.com'),
       '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq',
       CONCAT(ELT(n, '김', '이', '박', '최', '정', '강', '조', '윤', '장', '임'),
              ELT(n, '서연', '지훈', '하은', '도현', '수아', '민준', '예린', '시우', '나윤', '건우')),
       CONCAT('010-3333-', LPAD(n, 4, '0')),
       'customer', 'local', NULL, 0
FROM (SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
      UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10) g;

--  18·19 : 실제로 쓰는 소셜 로그인 계정.
--  이 파일이 Users 를 TRUNCATE 하므로 여기에 없으면 시드를 다시 돌릴 때마다 계정이 지워지고,
--  다시 로그인하면 user_id 가 새로 붙는다. 그러면 아래 커뮤니티 시연 데이터(19번 몫)가
--  통째로 주인 없는 데이터가 된다. 그래서 id 를 고정해 둔다.
--
--  소셜 로그인은 provider_id 가 아니라 이메일로 기존 회원을 찾으므로
--  (CustomOAuth2UserService.loadUser -> userMapper.findByEmail), 다시 로그인해도 이 행을 그대로 쓴다.
--  provider_id 는 실제 발급값이라 기존 행과 완전히 같게 재현된다. 비밀 값은 아니지만
--  저장소를 공개할 일이 생기면 아무 문자열로 바꿔도 로그인에는 지장이 없다.
--
--  last_reply_check_at 은 NULL 로 둔다 — "내 글에 달린 댓글" 안읽음 배지가
--  마지막 확인 시각 이후 댓글만 세기 때문에, 값이 차 있으면 배지가 0 으로 뜬다.
INSERT INTO Users
    (user_id, email, password, user_name, phone_number, user_type, provider, provider_id,
     point_balance, last_reply_check_at) VALUES
(18, 'kyumi1701@gmail.com', NULL, '김수겸', NULL, 'customer', 'google',
     '102014246782510931149', 0, NULL),
(19, 'kyumi1003@naver.com', NULL, '김수겸', NULL, 'customer', 'naver',
     '2xwv_M80w_b82bKnOhwJfqJSGGrDUKXK8J9zXgBxXxQ', 0, NULL);


-- ============================================================
--  Salons — 1·2 는 손님에게 보이고, 3·4 는 2차 승인 대기중
-- ============================================================
--  3 : 필수정보 미입력 (영업시간·시술메뉴·디자이너 없음) → 사이드바 "준비중 1/4"
--  4 : 필수정보 4/4 완료 → 관리자가 바로 2차 승인 시연 가능 (백업 경로)
INSERT INTO Salons
    (salon_id, owner_id, salon_name, address, phone_number, description,
     average_rating, image_url, latitude, longitude, activation_status) VALUES
(1, 2, '살루 헤어 강남점', '서울특별시 강남구 테헤란로 152', '02-555-0101',
    '10년 경력 디자이너가 상주하는 프리미엄 헤어살롱입니다. 두피 케어와 손상모 클리닉 전문.',
    4.6, '/resources/images/salon1.svg', 37.5006, 127.0364, 'active'),
(2, 2, '살루 헤어 홍대점', '서울특별시 마포구 양화로 156', '02-555-0102',
    '트렌디한 컬러와 펌 전문. 20대 고객 만족도 1위 지점입니다.',
    4.3, '/resources/images/salon2.svg', 37.5563, 126.9236, 'active'),
(3, 4, '준비중 살롱',      '서울특별시 성동구 왕십리로 100', '02-555-0103',
    NULL,
    0.0, '/resources/images/salon3.svg', 37.5610, 127.0370, 'preparing'),
(4, 4, '살루 헤어 성수점', '서울특별시 성동구 연무장길 45', '02-555-0104',
    '성수동 감성 인테리어의 신규 지점입니다.',
    0.0, '/resources/images/salon4.svg', 37.5445, 127.0557, 'preparing');


-- ============================================================
--  OwnerRequests — 창모 시연: 1차 승인 대상
-- ============================================================
INSERT INTO OwnerRequests
    (request_id, user_id, salon_name, salon_phone, message, request_type, status) VALUES
(1, 3, '살루 헤어 신촌점', '02-555-0105',
    '신촌에서 5년째 운영중인 미용실입니다. 입점 신청합니다.', 'promotion', 'pending');


-- ============================================================
--  1차 승인이 막 끝난 계정 (온보딩 시연 출발점)
-- ============================================================
--  점주 온보딩은 세 단계다.
--    1차 승인 : 관리자가 승격 요청을 승인 -> user_type='owner' + preparing 매장 생성
--    온보딩   : 점주가 주소/영업시간/시술메뉴/디자이너 4가지를 채운다 (사이드바 0/4 -> 4/4)
--    2차 승인 : 관리자가 심사 대기 큐에서 활성화 -> 손님 검색에 노출
--
--  아래 세 행은 OwnerRequestService.approve() 가 만들어내는 상태를 그대로 재현한 것이다.
--  approve() 는 요청을 approved 로 바꾸고, 회원을 owner 로 승격시키고,
--  신청서의 매장명/연락처만 가진 매장을 address='' 로 만든다.
--  주소·영업시간·시술·디자이너를 일부러 비워 두는 것이 핵심이다 — 그래야 체크리스트가
--  0/4 에서 시작한다. 영업시간을 미리 채우면 4개 중 하나만 완료로 시작해 형평이 안 맞는다
--  (approve() 주석에 적힌 그대로다).
--
--  기존 이준비(4번)와 나눠 쓰는 이유: 이준비는 매장이 2개(3·4번)라 사이드바에 매장 선택이
--  뜨고, 고른 매장에 따라 체크리스트가 1/4 이 됐다 4/4 가 됐다 한다. 온보딩을 처음부터
--  보여주려면 매장이 하나뿐이고 아무것도 안 채워진 계정이 따로 있어야 한다.
--
--  매장 25번은 아래 "추가 매장 20곳"(5~24) 생성기의 범위 밖이라
--  시술·영업시간·디자이너가 붙지 않는다. 배경 예약 생성기도 active 매장만 잡으므로 비켜 간다.
INSERT INTO Users
    (user_id, email, password, user_name, phone_number, user_type, provider, provider_id, point_balance) VALUES
(20, 'owner3@salu.com', '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq',
     '오신규', '010-0000-0008', 'owner', 'local', NULL, 0);

INSERT INTO OwnerRequests
    (request_id, user_id, salon_name, salon_phone, message, request_type, status,
     requested_at, processed_at, processed_by) VALUES
(2, 20, '살루 헤어 신림점', '02-555-0106',
    '신림역 근처에서 개인 살롱을 준비하고 있습니다. 입점 신청드립니다.',
    'promotion', 'approved',
    NOW() - INTERVAL 2 DAY, NOW() - INTERVAL 1 DAY, 1);

--  address 는 빈 문자열이다 (NULL 이 아니다) — Salons.address 가 NOT NULL 이라
--  insertSalon 이 "" 를 넣는다. 체크리스트는 isBlank() 로 보므로 빈 문자열도 미입력으로 잡힌다.
--  description/image_url/latitude/longitude 가 NULL 인 것도 insertSalon 이 그 컬럼들을
--  아예 건드리지 않기 때문이다. 여기서 채워 두면 승인 직후 상태가 아니게 된다.
INSERT INTO Salons
    (salon_id, owner_id, salon_name, address, phone_number, description,
     average_rating, image_url, latitude, longitude, activation_status) VALUES
(25, 20, '살루 헤어 신림점', '', '02-555-0106', NULL,
    0.0, NULL, NULL, NULL, 'preparing');


-- ============================================================
--  회원 채우기 — 관리자 회원관리 목록이 5페이지를 넘도록
-- ============================================================
--  /admin/members 는 size=10 고정이라 51명부터 6페이지가 된다.
--  21~27 : 신규 점주 7명 (아래 매장 26~60 을 나눠 갖는다).
--          매장 60곳을 김점주(2번) 한 사람이 다 갖고 있으면 매장 선택 모달이 60줄이 되고,
--          점주별 매장 목록·정산 화면이 전부 한 계정에 쏠려 현실감이 없다.
--  28~60 : 배경 손님 33명 (guest11~43). 위 8~17 과 같은 역할이고 이메일 패턴도 같다.
INSERT INTO Users
    (user_id, email, password, user_name, phone_number, user_type, provider, provider_id, point_balance)
SELECT 20 + n,
       CONCAT('owner', 3 + n, '@salu.com'),
       '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq',
       CONCAT(ELT(n, '서', '남', '문', '양', '배', '백', '허'),
              ELT(n, '재훈', '지영', '태호', '현우', '수진', '정민', '가람')),
       CONCAT('010-4444-', LPAD(n, 4, '0')),
       'owner', 'local', NULL, 0
FROM (SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
      UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7) o;

INSERT INTO Users
    (user_id, email, password, user_name, phone_number, user_type, provider, provider_id, point_balance)
SELECT 27 + n,
       CONCAT('guest', 10 + n, '@salu.com'),
       '$2a$10$TzYP1yrIyYSK/6T.vFwfS.I1A9K807yKxkV0T590Gnr0XrydyUAWq',
       CONCAT(ELT(1 + MOD(n, 14), '김','이','박','최','정','강','조','윤','장','임','한','오','신','권'),
              ELT(1 + MOD(n * 5, 11), '지우','서준','하윤','예준','채원','도윤','수빈','민서','유진','시연','재원')),
       CONCAT('010-5555-', LPAD(n, 4, '0')),
       'customer', 'local', NULL, 0
FROM (WITH RECURSIVE g(n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM g WHERE n < 33) SELECT n FROM g) g;


-- ============================================================
--  Salon_Operating_Hours — 매장 1·2·4 는 7일 모두 영업
--  (요일이 하나라도 빠지면 그날 예약 시간표가 통째로 빈다)
-- ============================================================
INSERT INTO Salon_Operating_Hours (salon_id, day_of_week, open_time, close_time)
SELECT s.salon_id, d.day_of_week, d.open_time, d.close_time
FROM (SELECT 1 AS salon_id UNION ALL SELECT 2 UNION ALL SELECT 4) s
CROSS JOIN (
    SELECT '월' AS day_of_week, '10:00:00' AS open_time, '20:00:00' AS close_time
    UNION ALL SELECT '화', '10:00:00', '20:00:00'
    UNION ALL SELECT '수', '10:00:00', '20:00:00'
    UNION ALL SELECT '목', '10:00:00', '20:00:00'
    UNION ALL SELECT '금', '10:00:00', '21:00:00'
    UNION ALL SELECT '토', '10:00:00', '19:00:00'
    UNION ALL SELECT '일', '11:00:00', '18:00:00'
) d;


-- ============================================================
--  Services — category 는 컷/펌/염색/클리닉/세트, concern 은 AI 추천 가중치용
-- ============================================================
--  service_id 1 (앞머리 컷 10,000원) 은 쿠폰 하나로 0원이 되는 시연용 시술이다.
INSERT INTO Services
    (service_id, salon_id, service_name, category, price, duration_minutes, description, concern) VALUES
(1, 1, '앞머리 컷',        '컷',     10000,  20, '앞머리만 다듬는 간단 시술', '앞머리, 잔머리'),
(2, 1, '여성 디자인 컷',   '컷',     35000,  60, '얼굴형에 맞춘 디자인 커트', '얼굴형 보완, 볼륨'),
(3, 1, '볼륨 매직',        '펌',     150000, 180, '뿌리 볼륨과 매직을 동시에', '곱슬머리, 볼륨 다운, 뻗침'),
(4, 1, '전체 염색',        '염색',   90000,  120, '뿌리부터 모발 끝까지 균일한 컬러', '새치, 탈색모, 컬러 유지'),
(5, 1, '두피 스케일링',    '클리닉', 60000,  50, '두피 각질과 피지를 제거하는 케어', '두피 트러블, 비듬, 지성두피'),
(6, 1, '헤어 클리닉',      '클리닉', 80000,  70, '손상모 집중 영양 트리트먼트', '손상모, 푸석함, 갈라짐'),
(7, 2, '남성 컷',          '컷',     25000,  40, '두상에 맞춘 남성 커트',     '숱 많음, 뻗침'),
(8, 2, '히피펌',           '펌',     120000, 150, '자연스러운 웨이브 연출',   '볼륨, 생머리, 스타일링'),
(9, 2, '뿌리 염색',        '염색',   55000,  80, '자란 뿌리만 컬러 보정',     '새치, 뿌리 톤'),
(10, 4, '기본 컷',         '컷',     20000,  40, '성수점 오픈 기념 커트',     '기본 손질'),
(11, 4, '베이직 펌',       '펌',     100000, 140, '성수점 오픈 기념 펌',       '볼륨'),
--  1·2 번은 시연 본선 매장이라 아래 추가 매장 20곳(7종)보다 메뉴가 적으면 안 된다.
--  카테고리 필터에서 "세트"·"클리닉" 을 골랐을 때 강남/홍대점이 빠지는 것도 어색하다.
(12, 1, '드라이 세트',     '세트',   30000,  40, '행사·모임용 드라이 스타일링', '스타일링, 볼륨'),
(13, 2, '여성 디자인컷',   '컷',     33000,  60, '얼굴형에 맞춘 디자인 커트',   '얼굴형 보완, 볼륨'),
(14, 2, '헤어 클리닉',     '클리닉', 75000,  70, '손상모 집중 영양 트리트먼트', '손상모, 푸석함, 갈라짐'),
(15, 2, '드라이 세트',     '세트',   28000,  40, '행사·모임용 드라이 스타일링', '스타일링, 볼륨');


-- ============================================================
--  Stylists
-- ============================================================
INSERT INTO Stylists (stylist_id, salon_id, stylist_name, phone_number, description) VALUES
(1, 1, '박원장', '010-1111-0001', '경력 12년 · 커트와 클리닉 전문'),
(2, 1, '이실장', '010-1111-0002', '경력 8년 · 펌과 볼륨 매직 전문'),
(3, 1, '김디자이너', '010-1111-0003', '경력 5년 · 컬러 전문'),
(4, 2, '최원장', '010-1111-0004', '경력 10년 · 남성 커트 전문'),
(5, 2, '정실장', '010-1111-0005', '경력 6년 · 웨이브 펌 전문'),
(6, 4, '오디자이너', '010-1111-0006', '성수점 오픈 멤버'),
--  홍대점도 3명으로 맞춘다 (2명이면 디자이너 선택 단계가 사실상 둘 중 하나가 된다)
(7, 2, '한디자이너', '010-1111-0007', '경력 4년 · 컬러와 클리닉 담당');


-- ============================================================
--  추가 매장 20곳 (salon_id 5~24) — Elasticsearch 검색 시연용
--  전부 active 라 손님 검색에 노출된다. 소유주는 김점주(user 2).
--  이름·주소·소개에 지역/시술 키워드를 흩뿌려 두어, "펌"·"염색"·"강남"·
--  "남성" 같은 검색어가 서로 다른 매장 묶음을 돌려주도록 했다.
--  아래 Services/영업시간/디자이너/스케줄은 이 매장들까지 한꺼번에 채운다.
-- ============================================================
INSERT INTO Salons
    (salon_id, owner_id, salon_name, address, phone_number, description,
     average_rating, image_url, latitude, longitude, activation_status) VALUES
(5,  2, '클래식 바버샵 강남', '서울특별시 강남구 강남대로 390', '02-501-0105', '남성 전문 바버샵. 가르마펌과 스포츠컷이 강점입니다.',        4.7, '/resources/images/salon1.svg', 37.4979, 127.0276, 'active'),
(6,  2, '컬러랩 청담',        '서울특별시 강남구 도산대로 430', '02-501-0106', '탈색과 애쉬 컬러 염색 전문 살롱입니다.',                     4.5, '/resources/images/salon2.svg', 37.5250, 127.0530, 'active'),
(7,  2, '펌하우스 신사',      '서울특별시 강남구 압구정로 110', '02-501-0107', '디지털펌·볼륨매직 전문. 곱슬머리 교정 상담 가능.',           4.4, '/resources/images/salon4.svg', 37.5240, 127.0230, 'active'),
(8,  2, '데일리헤어 홍대',    '서울특별시 마포구 홍익로 20',    '02-501-0108', '합리적인 가격의 커트와 스타일링. 20대 단골 다수.',           4.2, '/resources/images/salon1.svg', 37.5561, 126.9230, 'active'),
(9,  2, '모드살롱 연남',      '서울특별시 마포구 연남로 30',    '02-501-0109', '연남동 감성 인테리어. 여성 디자인컷과 클리닉 전문.',         4.6, '/resources/images/salon2.svg', 37.5630, 126.9250, 'active'),
(10, 2, '스타일리쉬 합정',    '서울특별시 마포구 양화로 45',    '02-501-0110', '웨딩·행사 헤어 세트 전문. 예약제 운영.',                     4.3, '/resources/images/salon4.svg', 37.5495, 126.9135, 'active'),
(11, 2, '헤어살롱 종로',      '서울특별시 종로구 종로 100',     '02-501-0111', '30년 전통의 동네 미용실. 커트와 파마가 저렴합니다.',         4.1, '/resources/images/salon1.svg', 37.5700, 126.9910, 'active'),
(12, 2, '뷰티풀 명동',        '서울특별시 중구 명동길 25',      '02-501-0112', '외국인 관광객도 많이 찾는 컬러·펌 살롱.',                    4.0, '/resources/images/salon2.svg', 37.5636, 126.9850, 'active'),
(13, 2, '살롱드누보 이태원',  '서울특별시 용산구 이태원로 200', '02-501-0113', '트렌디한 컬러와 남성 스타일링 전문.',                        4.4, '/resources/images/salon4.svg', 37.5345, 126.9945, 'active'),
(14, 2, '프리미엄 한남',      '서울특별시 용산구 한남대로 40',  '02-501-0114', '두피 스케일링과 헤어 클리닉 집중 케어.',                     4.8, '/resources/images/salon1.svg', 37.5340, 127.0000, 'active'),
(15, 2, '내추럴헤어 성수',    '서울특별시 성동구 성수이로 80',  '02-501-0115', '자연스러운 펌과 손상모 클리닉 전문.',                        4.5, '/resources/images/salon2.svg', 37.5445, 127.0560, 'active'),
(16, 2, '컷앤펌 왕십리',      '서울특별시 성동구 왕십리로 300', '02-501-0116', '빠른 커트와 기본 펌 위주의 실속 매장.',                      3.9, '/resources/images/salon4.svg', 37.5610, 127.0370, 'active'),
(17, 2, '살롱미러 잠실',      '서울특별시 송파구 올림픽로 300', '02-501-0117', '잠실 대형 살롱. 디자이너 10인 상주.',                        4.3, '/resources/images/salon1.svg', 37.5133, 127.1000, 'active'),
(18, 2, '헤어랩 건대',        '서울특별시 광진구 아차산로 200', '02-501-0118', '대학가 인기 매장. 남성 커트와 컬러 강점.',                   4.2, '/resources/images/salon2.svg', 37.5405, 127.0700, 'active'),
(19, 2, '엘레강스 여의도',    '서울특별시 영등포구 여의대로 24','02-501-0119', '직장인 대상 점심시간 빠른 커트 예약제.',                     4.1, '/resources/images/salon4.svg', 37.5215, 126.9245, 'active'),
(20, 2, '뷰살롱 목동',        '서울특별시 양천구 목동로 100',   '02-501-0120', '가족 단위 손님 많은 동네 미용실. 염색 전문.',                4.0, '/resources/images/salon1.svg', 37.5260, 126.8750, 'active'),
(21, 2, '더헤어 노원',        '서울특별시 노원구 노해로 450',   '02-501-0121', '펌과 매직 전문. 학생 할인 운영.',                            3.8, '/resources/images/salon2.svg', 37.6540, 127.0600, 'active'),
(22, 2, '살롱블룸 신촌',      '서울특별시 서대문구 신촌로 90',  '02-501-0122', '신촌 대학가 트렌디 살롱. 컬러·클리닉.',                      4.2, '/resources/images/salon4.svg', 37.5550, 126.9370, 'active'),
(23, 2, '헤어스토리 구로',    '서울특별시 구로구 디지털로 300', '02-501-0123', 'IT단지 직장인 대상 남성 커트·펌.',                           4.0, '/resources/images/salon1.svg', 37.4850, 126.9010, 'active'),
(24, 2, '아뜰리에 방배',      '서울특별시 서초구 방배로 100',   '02-501-0124', '1:1 프라이빗 디자인컷과 두피 케어.',                         4.6, '/resources/images/salon2.svg', 37.4810, 126.9970, 'active');

-- ============================================================
--  추가 매장 35곳 (salon_id 26~60) — 관리자 매장관리 페이지네이션용
-- ============================================================
--  /admin/salons 는 size=10 고정이라 51곳부터 6페이지가 된다.
--  소유주는 위에서 만든 신규 점주 21~27 이 5곳씩 나눠 갖는다 (owner_id = 21 + (salon_id-26) DIV 5).
--  아래 시술/영업시간/디자이너/예약 생성기가 5~24 와 26~60 을 함께 대상으로 잡는다.
--  image_url 은 파일 맨 아래에서 salon_id 기준으로 한꺼번에 맞춘다 — 이미지 카드에 매장명이
--  박혀 있어서, 손으로 적으면 이름과 그림이 어긋난 채로 굳는다.
INSERT INTO Salons
    (salon_id, owner_id, salon_name, address, phone_number, description,
     average_rating, image_url, latitude, longitude, activation_status) VALUES
(26, 21, '헤어플러스 강서',   '서울특별시 강서구 공항대로 200',    '02-502-0126', '가족 단위 손님이 많은 동네 미용실. 커트와 파마 위주.',   4.1, NULL, 37.5510, 126.8495, 'active'),
(27, 21, '살롱드림 은평',     '서울특별시 은평구 통일로 800',      '02-502-0127', '조용한 분위기의 1:1 예약제 살롱.',                       4.4, NULL, 37.6180, 126.9270, 'active'),
(28, 21, '모던컷 관악',       '서울특별시 관악구 남부순환로 1800', '02-502-0128', '남성 커트 전문. 대기 없는 빠른 회전.',                   4.0, NULL, 37.4780, 126.9520, 'active'),
(29, 21, '컬러노트 마포',     '서울특별시 마포구 월드컵로 120',    '02-502-0129', '비비드 컬러와 탈색 전문 살롱.',                          4.5, NULL, 37.5560, 126.9100, 'active'),
(30, 21, '헤어스케치 동작',   '서울특별시 동작구 사당로 90',       '02-502-0130', '학생·직장인 대상 합리적 가격대.',                        3.9, NULL, 37.4770, 126.9810, 'active'),
(31, 22, '프라임살롱 서초',   '서울특별시 서초구 서초대로 300',    '02-502-0131', '프리미엄 두피 케어와 클리닉 중심.',                      4.7, NULL, 37.4920, 127.0080, 'active'),
(32, 22, '라헤어 강동',       '서울특별시 강동구 천호대로 1000',   '02-502-0132', '펌 전문. 디지털펌·볼륨매직 상담 가능.',                  4.2, NULL, 37.5380, 127.1230, 'active'),
(33, 22, '뷰티살롱 중랑',     '서울특별시 중랑구 망우로 300',      '02-502-0133', '30년 경력 원장이 직접 시술합니다.',                      4.0, NULL, 37.5960, 127.0920, 'active'),
(34, 22, '스칼프랩 성북',     '서울특별시 성북구 동소문로 100',    '02-502-0134', '두피 스케일링과 탈모 케어 집중.',                        4.6, NULL, 37.5890, 127.0170, 'active'),
(35, 22, '살롱마레 종로',     '서울특별시 종로구 새문안로 50',     '02-502-0135', '웨딩·행사 헤어 세트 예약제.',                            4.3, NULL, 37.5700, 126.9760, 'active'),
(36, 23, '헤어그램 도봉',     '서울특별시 도봉구 도봉로 600',      '02-502-0136', '동네 단골 위주. 커트와 염색이 저렴합니다.',              3.8, NULL, 37.6540, 127.0470, 'active'),
(37, 23, '컷더헤어 금천',     '서울특별시 금천구 시흥대로 400',    '02-502-0137', '남성 스포츠컷·가르마펌 전문.',                           4.1, NULL, 37.4560, 126.8950, 'active'),
(38, 23, '아뮤즈헤어 광진',   '서울특별시 광진구 능동로 150',      '02-502-0138', '대학가 인기 살롱. 트렌드 컬러 강점.',                    4.4, NULL, 37.5470, 127.0740, 'active'),
(39, 23, '살롱브릭 용산',     '서울특별시 용산구 백범로 250',      '02-502-0139', '인더스트리얼 인테리어의 남성 전문 살롱.',                4.2, NULL, 37.5390, 126.9660, 'active'),
(40, 23, '헤어무드 강남',     '서울특별시 강남구 봉은사로 200',    '02-502-0140', '레이어드컷과 히피펌 전문.',                              4.5, NULL, 37.5090, 127.0430, 'active'),
(41, 24, '클리닉헤어 송파',   '서울특별시 송파구 백제고분로 300',  '02-502-0141', '손상모 클리닉과 트리트먼트 중심.',                       4.6, NULL, 37.5040, 127.1050, 'active'),
(42, 24, '살롱오후 서대문',   '서울특별시 서대문구 연희로 80',     '02-502-0142', '예약제 프라이빗 살롱. 대화 없는 시술도 가능합니다.',     4.4, NULL, 37.5680, 126.9330, 'active'),
(43, 24, '헤어포레스트 노원', '서울특별시 노원구 동일로 1400',     '02-502-0143', '자연주의 염색과 두피 케어.',                             4.0, NULL, 37.6390, 127.0710, 'active'),
(44, 24, '바버스톤 종로',     '서울특별시 종로구 대학로 120',      '02-502-0144', '클래식 바버샵. 면도 서비스 포함.',                       4.5, NULL, 37.5820, 127.0010, 'active'),
(45, 24, '컬러하우스 강남',   '서울특별시 강남구 학동로 300',      '02-502-0145', '애쉬·핑크 등 채도 높은 컬러 전문.',                      4.7, NULL, 37.5150, 127.0400, 'active'),
(46, 25, '헤어살롱 양천',     '서울특별시 양천구 오목로 250',      '02-502-0146', '주부 고객이 많은 동네 살롱. 파마가 저렴합니다.',         3.9, NULL, 37.5250, 126.8660, 'active'),
(47, 25, '스타일러스 마포',   '서울특별시 마포구 독막로 90',       '02-502-0147', '20대 타겟 트렌디 커트와 펌.',                            4.3, NULL, 37.5470, 126.9200, 'active'),
(48, 25, '살롱루체 강남',     '서울특별시 강남구 언주로 500',      '02-502-0148', '프라이빗 룸에서 진행하는 1:1 시술.',                     4.8, NULL, 37.5080, 127.0330, 'active'),
(49, 25, '헤어랩 성동',       '서울특별시 성동구 아차산로 100',    '02-502-0149', '성수 상권 신규 매장. 오픈 이벤트 진행중.',               4.1, NULL, 37.5450, 127.0480, 'active'),
(50, 25, '모리헤어 구로',     '서울특별시 구로구 경인로 400',      '02-502-0150', '가성비 커트 전문. 예약 없이 방문 가능합니다.',           3.8, NULL, 37.4950, 126.8870, 'active'),
(51, 26, '살롱뷰 동대문',     '서울특별시 동대문구 왕산로 200',    '02-502-0151', '염색과 클리닉 패키지 할인 운영.',                        4.2, NULL, 37.5750, 127.0400, 'active'),
(52, 26, '헤어에이지 강북',   '서울특별시 강북구 도봉로 300',      '02-502-0152', '어르신 파마와 새치 염색 전문.',                          4.0, NULL, 37.6380, 127.0250, 'active'),
(53, 26, '뉴트로살롱 용산',   '서울특별시 용산구 이태원로 100',    '02-502-0153', '레트로 감성 인테리어. 컬러가 강점입니다.',               4.4, NULL, 37.5340, 126.9880, 'active'),
(54, 26, '헤어스팟 은평',     '서울특별시 은평구 은평로 150',      '02-502-0154', '빠른 커트 위주의 실속형 매장.',                          3.7, NULL, 37.6020, 126.9290, 'active'),
(55, 26, '살롱민트 강서',     '서울특별시 강서구 화곡로 300',      '02-502-0155', '두피 클리닉과 여성 디자인컷.',                           4.3, NULL, 37.5420, 126.8400, 'active'),
(56, 27, '아트헤어 서초',     '서울특별시 서초구 반포대로 150',    '02-502-0156', '아트 컬러와 부분 염색 전문.',                            4.5, NULL, 37.4880, 127.0000, 'active'),
(57, 27, '헤어살롱온 관악',   '서울특별시 관악구 관악로 200',      '02-502-0157', '학생 할인 상시 운영.',                                   3.9, NULL, 37.4820, 126.9530, 'active'),
(58, 27, '살롱파인 송파',     '서울특별시 송파구 송파대로 400',    '02-502-0158', '남성 그루밍과 두피 케어를 함께 봅니다.',                 4.2, NULL, 37.5000, 127.1180, 'active'),
(59, 27, '헤어클라우드 성북', '서울특별시 성북구 정릉로 200',      '02-502-0159', '볼륨매직과 셋팅펌 전문.',                                4.4, NULL, 37.6100, 127.0130, 'active'),
(60, 27, '살롱드에뜨 강동',   '서울특별시 강동구 상일로 100',      '02-502-0160', '조용한 주택가의 예약제 살롱.',                           4.6, NULL, 37.5500, 127.1650, 'active');

-- 추가 매장별 시술 3종 (컷/펌/염색). 가격은 salon_id 로 살짝 달리해 최저가가 매장마다 다르게.
INSERT INTO Services (salon_id, service_name, category, price, duration_minutes, description, concern)
SELECT s.salon_id, t.service_name, t.category,
       t.base_price + (s.salon_id * 300), t.duration_minutes, t.description, t.concern
FROM (SELECT salon_id FROM Salons WHERE activation_status = 'active' AND salon_id >= 5) s
CROSS JOIN (
    SELECT '커트'   AS service_name, '컷'   AS category, 18000  AS base_price, 40  AS duration_minutes, '기본 커트'          AS description, '기본 손질'        AS concern
    UNION ALL SELECT '일반펌',       '펌',   90000,  120, '자연스러운 웨이브 펌', '볼륨, 곱슬머리'
    UNION ALL SELECT '뿌리염색',     '염색', 50000,  90,  '뿌리 컬러 보정',       '새치, 뿌리 톤'
) t;

-- 추가 매장별 시술 3종 더 (클리닉/세트/디자인컷) — 컷·펌·염색만 있으면
-- 카테고리 필터에서 "클리닉"·"세트" 를 고르는 순간 추가 매장이 통째로 사라진다.
INSERT INTO Services (salon_id, service_name, category, price, duration_minutes, description, concern)
SELECT s.salon_id, t.service_name, t.category,
       t.base_price + (s.salon_id * 300), t.duration_minutes, t.description, t.concern
FROM (SELECT salon_id FROM Salons WHERE activation_status = 'active' AND salon_id >= 5) s
CROSS JOIN (
    SELECT '여성 디자인컷' AS service_name, '컷'   AS category, 32000 AS base_price, 60 AS duration_minutes, '얼굴형에 맞춘 디자인 커트' AS description, '얼굴형 보완, 볼륨' AS concern
    UNION ALL SELECT '헤어 클리닉',  '클리닉', 70000, 70, '손상모 집중 영양 트리트먼트', '손상모, 푸석함, 갈라짐'
    UNION ALL SELECT '드라이 세트',  '세트',   25000, 40, '행사·모임용 드라이 스타일링', '스타일링, 볼륨'
) t;

-- 매장 성격(Salons.description)에 맞춘 대표 시술 1종.
-- 전부 같은 메뉴만 갖고 있으면 매장 비교·AI 추천에서 답이 하나로 고정된다.
-- description 에 "바버샵"·"클리닉 전문" 이라고 써 놓고 해당 시술이 없으면 소개글이 거짓말이 된다.
INSERT INTO Services (salon_id, service_name, category, price, duration_minutes, description, concern) VALUES
(5,  '가르마펌',          '펌',     70000,  90,  '남성 가르마 라인 고정 펌',        '뻗침, 앞머리, 스타일링'),
(6,  '애쉬 탈색',         '염색',   180000, 240, '2회 탈색 후 애쉬 톤 마무리',      '탈색모, 컬러 유지'),
(7,  '디지털펌',          '펌',     160000, 200, '열펌으로 컬을 오래 유지',          '곱슬머리, 볼륨, 컬 유지'),
(8,  '남성 컷',           '컷',     22000,  40,  '두상에 맞춘 남성 커트',            '숱 많음, 뻗침'),
(9,  '두피 스케일링',     '클리닉', 58000,  50,  '두피 각질과 피지를 제거하는 케어', '두피 트러블, 비듬, 지성두피'),
(10, '웨딩 헤어 세트',    '세트',   120000, 90,  '예식·행사용 업스타일',             '스타일링, 행사'),
(11, '어르신 파마',       '펌',     45000,  100, '짧은 모발용 클래식 파마',          '볼륨, 새치'),
(12, '전체 염색',         '염색',   85000,  120, '뿌리부터 끝까지 균일한 컬러',      '새치, 컬러 유지'),
(13, '남성 다운펌',       '펌',     55000,  70,  '뜨는 옆머리를 눌러주는 펌',        '뻗침, 숱 많음'),
(14, '두피 집중 케어',    '클리닉', 130000, 90,  '두피 스케일링 + 앰플 관리 패키지', '탈모, 두피 트러블, 손상모'),
(15, '내추럴 볼륨펌',     '펌',     110000, 150, '뿌리 볼륨 위주의 자연스러운 펌',   '볼륨, 생머리'),
(16, '스피드 컷',         '컷',     15000,  25,  '예약 없이 빠르게 받는 커트',       '기본 손질'),
(17, '레이어드 컷',       '컷',     38000,  70,  '층을 낸 여성 커트',                '얼굴형 보완, 볼륨'),
(18, '학생 컷',           '컷',     14000,  30,  '학생증 제시 시 할인 커트',         '기본 손질'),
(19, '점심시간 컷',       '컷',     28000,  30,  '30분 안에 끝내는 직장인 커트',     '기본 손질, 스타일링'),
(20, '새치 염색',         '염색',   48000,  70,  '새치만 자연스럽게 커버',           '새치, 뿌리 톤'),
(21, '볼륨 매직',         '펌',     140000, 180, '뿌리 볼륨과 매직을 동시에',        '곱슬머리, 볼륨 다운, 뻗침'),
(22, '옴브레 염색',       '염색',   150000, 180, '뿌리에서 끝으로 흐르는 그라데이션','탈색모, 컬러 유지'),
(23, '남성 스포츠컷',     '컷',     20000,  30,  '짧고 단정한 남성 커트',            '숱 많음, 기본 손질'),
(24, '프라이빗 디자인컷', '컷',     55000,  80,  '1:1 상담 후 진행하는 디자인 커트', '얼굴형 보완, 손상모'),
(26, '가족 커트',         '컷',     16000,  30,  '아이·어르신까지 함께 받는 커트',   '기본 손질'),
(27, '프라이빗 디자인컷', '컷',     48000,  80,  '예약제로 진행하는 1:1 커트',       '얼굴형 보완'),
(28, '남성 스포츠컷',     '컷',     18000,  25,  '짧고 단정한 남성 커트',            '숱 많음, 기본 손질'),
(29, '비비드 컬러',       '염색',   170000, 210, '탈색 후 채도 높은 컬러 연출',      '탈색모, 컬러 유지'),
(30, '학생 커트',         '컷',     13000,  30,  '학생증 제시 시 할인 커트',         '기본 손질'),
(31, '두피 집중 케어',    '클리닉', 125000, 90,  '스케일링 + 앰플 관리 패키지',      '탈모, 두피 트러블'),
(32, '디지털펌',          '펌',     155000, 200, '열펌으로 컬을 오래 유지',          '곱슬머리, 볼륨, 컬 유지'),
(33, '어르신 파마',       '펌',     42000,  100, '짧은 모발용 클래식 파마',          '볼륨, 새치'),
(34, '탈모 두피 관리',    '클리닉', 110000, 80,  '두피 상태 진단 후 집중 관리',      '탈모, 두피 트러블, 비듬'),
(35, '웨딩 헤어 세트',    '세트',   130000, 90,  '예식·행사용 업스타일',             '스타일링, 행사'),
(36, '동네 커트',         '컷',     12000,  25,  '예약 없이 받는 기본 커트',         '기본 손질'),
(37, '가르마펌',          '펌',     68000,  90,  '남성 가르마 라인 고정 펌',         '뻗침, 앞머리, 스타일링'),
(38, '트렌드 컬러',       '염색',   95000,  140, '시즌 유행 컬러로 톤 변경',         '컬러 유지, 뿌리 톤'),
(39, '남성 클리퍼컷',     '컷',     24000,  35,  '클리퍼로 마무리하는 남성 커트',    '숱 많음, 뻗침'),
(40, '히피펌',            '펌',     125000, 150, '자연스러운 웨이브 연출',           '볼륨, 생머리, 스타일링'),
(41, '손상모 클리닉',     '클리닉', 88000,  80,  '끊어진 모발 집중 복구',            '손상모, 갈라짐, 푸석함'),
(42, '무대화 디자인컷',   '컷',     52000,  80,  '대화 없이 진행하는 조용한 커트',   '얼굴형 보완'),
(43, '자연주의 염색',     '염색',   78000,  110, '자극을 낮춘 저암모니아 염색',      '새치, 두피 트러블'),
(44, '클래식 셰이브',     '세트',   35000,  40,  '온타월 면도 서비스',               '스타일링'),
(45, '애쉬 탈색',         '염색',   185000, 240, '2회 탈색 후 애쉬 톤 마무리',       '탈색모, 컬러 유지'),
(46, '주부 파마',         '펌',     48000,  110, '손질이 쉬운 짧은 머리 파마',       '볼륨, 새치'),
(47, '레이어드 컷',       '컷',     36000,  70,  '층을 낸 여성 커트',                '얼굴형 보완, 볼륨'),
(48, '프라이빗 룸 시술',  '세트',   150000, 120, '독립 룸에서 진행하는 토탈 케어',   '스타일링, 손상모'),
(49, '오픈 기념 커트',    '컷',     15000,  35,  '신규 매장 오픈 기념 커트',         '기본 손질'),
(50, '가성비 커트',       '컷',     11000,  25,  '예약 없이 방문하는 빠른 커트',     '기본 손질'),
(51, '염색+클리닉 패키지','염색',   130000, 180, '염색과 트리트먼트를 함께',         '손상모, 컬러 유지'),
(52, '새치 염색',         '염색',   45000,  70,  '새치만 자연스럽게 커버',           '새치, 뿌리 톤'),
(53, '레트로 컬러',       '염색',   105000, 150, '빈티지 톤으로 잡는 컬러',          '컬러 유지, 탈색모'),
(54, '스피드 컷',         '컷',     13000,  20,  '20분 안에 끝내는 커트',            '기본 손질'),
(55, '두피 스케일링',     '클리닉', 56000,  50,  '두피 각질과 피지를 제거하는 케어', '두피 트러블, 비듬, 지성두피'),
(56, '부분 염색',         '염색',   72000,  100, '브릿지·투톤 등 포인트 염색',       '컬러 유지, 스타일링'),
(57, '학생 펌',           '펌',     62000,  110, '학생 할인이 적용되는 기본 펌',     '볼륨, 생머리'),
(58, '남성 그루밍 세트',  '세트',   58000,  70,  '커트와 두피 케어를 함께',          '두피 트러블, 스타일링'),
(59, '볼륨 매직',         '펌',     138000, 180, '뿌리 볼륨과 매직을 동시에',        '곱슬머리, 볼륨 다운, 뻗침'),
(60, '예약제 디자인컷',   '컷',     50000,  80,  '한 팀만 받는 예약제 커트',         '얼굴형 보완, 볼륨');

-- 추가 매장 영업시간 (7일)
INSERT INTO Salon_Operating_Hours (salon_id, day_of_week, open_time, close_time)
SELECT s.salon_id, d.day_of_week, d.open_time, d.close_time
FROM (SELECT salon_id FROM Salons WHERE activation_status = 'active' AND salon_id >= 5) s
CROSS JOIN (
    SELECT '월' AS day_of_week, '10:00:00' AS open_time, '20:00:00' AS close_time
    UNION ALL SELECT '화', '10:00:00', '20:00:00'
    UNION ALL SELECT '수', '10:00:00', '20:00:00'
    UNION ALL SELECT '목', '10:00:00', '20:00:00'
    UNION ALL SELECT '금', '10:00:00', '21:00:00'
    UNION ALL SELECT '토', '10:00:00', '19:00:00'
    UNION ALL SELECT '일', '11:00:00', '18:00:00'
) d;

-- 추가 매장별 디자이너 3명 (원장/실장/디자이너).
-- 1명뿐이면 예약 화면의 디자이너 선택 단계가 사실상 건너뛰어지고, 그 1명이 휴무인 날은
-- 매장 전체가 예약 불가로 보인다. 성(姓)은 salon_id 로 돌려 매장마다 다른 조합이 나온다.
-- 스케줄은 아래 공통 INSERT 가 Stylists 전체를 대상으로 한꺼번에 채운다.
INSERT INTO Stylists (salon_id, stylist_name, phone_number, description)
SELECT s.salon_id,
       CONCAT(ELT(MOD(s.salon_id * 3 + t.n, 12) + 1,
                  '김','이','박','최','정','강','조','윤','장','임','한','오'),
              t.title),
       CONCAT('010-2222-', LPAD(s.salon_id * 3 + t.n, 4, '0')),
       t.description
FROM (SELECT salon_id FROM Salons WHERE activation_status = 'active' AND salon_id >= 5) s
CROSS JOIN (
    SELECT 1 AS n, '원장'     AS title, '경력 12년 · 매장 총괄 · 커트 전문'  AS description
    UNION ALL SELECT 2, '실장',     '경력 7년 · 펌과 볼륨 매직 전문'
    UNION ALL SELECT 3, '디자이너', '경력 4년 · 컬러와 트렌드 스타일링'
) t
-- 디자이너 목록은 stylist_id 순으로 나온다. ORDER BY 가 없으면 원장이 맨 뒤로 밀린다.
ORDER BY s.salon_id, t.n;


-- ============================================================
--  Stylist_Schedules — 오늘부터 21일치
--  절대 날짜를 쓰면 안 된다. 발표일에 시간표가 비어버린다.
--  위에서 추가한 매장 디자이너까지 전부 한꺼번에 채운다 (Stylists 전체 대상).
-- ============================================================
INSERT INTO Stylist_Schedules (stylist_id, date, start_time, end_time, is_available)
WITH RECURSIVE days(n) AS (
    SELECT 0 UNION ALL SELECT n + 1 FROM days WHERE n < 20
)
SELECT s.stylist_id, CURDATE() + INTERVAL days.n DAY, '10:00:00', '20:00:00', 1
FROM Stylists s CROSS JOIN days;

-- 디자이너 휴무 시연용 — 이실장은 3일 뒤 휴무 (그날 시간표가 비는 것을 보여준다)
UPDATE Stylist_Schedules
   SET is_available = 0
 WHERE stylist_id = 2
   AND date = CURDATE() + INTERVAL 3 DAY;


-- ============================================================
--  SalonNotices
-- ============================================================
--  매장 3(준비중·필수정보 미입력)만 일부러 비워 둔다. 여기에 공지를 넣어도
--  필수정보 체크리스트(주소/영업시간/시술메뉴/디자이너)에는 안 잡히지만,
--  "아무것도 없는 매장" 이라는 시연 전제가 흐려진다.
INSERT INTO SalonNotices (notice_id, salon_id, title, content) VALUES
(1, 1, '8월 휴무 안내', '매주 셋째 주 화요일은 정기 휴무입니다. 예약에 참고해 주세요.'),
(2, 1, '신규 클리닉 오픈', '두피 스케일링 메뉴가 새로 추가되었습니다. 8월 한정 20% 할인.'),
(3, 2, '주차 안내', '건물 지하 2층 주차장 이용 시 2시간 무료입니다.'),
(4, 2, '컬러 시술 예약 안내', '탈색이 포함된 컬러는 시술 시간이 길어 마감 3시간 전까지만 예약을 받습니다.'),
(5, 4, '오픈 예정 안내', '성수점은 준비를 마치는 대로 오픈합니다. 오픈 첫 주 전 시술 10% 할인 예정입니다.');

-- 추가 매장 20곳 공지 2건씩. 매장 상세의 공지 탭이 전부 비어 있으면
-- 매장을 아무거나 눌러 보여 주는 시연에서 빈 화면이 나온다.
INSERT INTO SalonNotices (salon_id, title, content)
SELECT s.salon_id, t.title, CONCAT(s.salon_name, t.content)
FROM (SELECT salon_id, salon_name FROM Salons WHERE activation_status = 'active' AND salon_id >= 5) s
JOIN (
    SELECT 0 AS grp, '정기 휴무 안내'    AS title, ' 은 매월 첫째 주 월요일 정기 휴무입니다.'                      AS content
    UNION ALL SELECT 0, '신규 고객 이벤트', ' 첫 방문 고객께 트리트먼트 1회를 무료로 드립니다.'
    UNION ALL SELECT 1, '주차 안내',        ' 방문 고객께 인근 주차장 2시간 무료 주차권을 드립니다.'
    UNION ALL SELECT 1, '예약제 운영 안내', ' 은 100% 예약제로 운영됩니다. 방문 전 예약 부탁드립니다.'
) t ON t.grp = MOD(s.salon_id, 2);


-- ============================================================
--  Reservations
-- ============================================================
--  pending 은 일부러 넣지 않는다 — 생성 10분이 지난 pending 은
--  expireStalePending() 이 자동으로 접기 때문에 시연 시작 전에 사라진다.
--
--  1 완료(리뷰 있음)          2일 전
--  2 완료(리뷰 없음)          5일 전   → 예약내역의 "리뷰 없는 완료 건" 표시용.
--                                        리뷰 작성 시연에는 못 쓴다 — completed 라
--                                        리뷰 작성 목록에 안 뜬다. 그건 10번이 맡는다.
--  3 확정                     2일 뒤   → 도율 "거절" 시연 대상 (결제가 ZERO 라 환불 API 안 탐)
--  4 확정                     1일 전   → 도율 "노쇼" 시연 대상 (노쇼는 환불 없음)
--  5 확정                     5일 뒤   → 용찬 예약내역·캘린더용 (건드리지 않음)
--  6 확정                     8일 뒤   → 용찬 캘린더 다건 표시용 (KAKAOPAY 라 거절 대상으로 쓰면 안 됨)
--  7 취소(거절 + 사유)        7일 전   → 상태 이력 표시용
--  8 취소(노쇼)               9일 전   → 상태 이력 표시용
--  9 완료(리뷰 있음)          12일 전
INSERT INTO Reservations
    (reservation_id, user_id, salon_id, stylist_id, service_id, reservation_time, status, reject_reason, cancel_type) VALUES
(1, 5, 1, 1, 2,  CURDATE() - INTERVAL 2 DAY  + INTERVAL 14 HOUR, 'completed', NULL, NULL),
(2, 5, 1, 2, 3,  CURDATE() - INTERVAL 5 DAY  + INTERVAL 11 HOUR, 'completed', NULL, NULL),
(3, 5, 1, 1, 4,  CURDATE() + INTERVAL 2 DAY  + INTERVAL 15 HOUR, 'confirmed', NULL, NULL),
(4, 6, 1, 3, 2,  CURDATE() - INTERVAL 1 DAY  + INTERVAL 16 HOUR, 'confirmed', NULL, NULL),
(5, 5, 2, 4, 7,  CURDATE() + INTERVAL 5 DAY  + INTERVAL 13 HOUR, 'confirmed', NULL, NULL),
(6, 5, 1, 2, 6,  CURDATE() + INTERVAL 8 DAY  + INTERVAL 17 HOUR, 'confirmed', NULL, NULL),
(7, 6, 1, 1, 5,  CURDATE() - INTERVAL 7 DAY  + INTERVAL 12 HOUR, 'cancelled', '디자이너 개인 사정으로 부득이하게 취소되었습니다.', 'rejected'),
(8, 7, 1, 3, 2,  CURDATE() - INTERVAL 9 DAY  + INTERVAL 18 HOUR, 'cancelled', '예약 시간에 방문하지 않으셨습니다.', 'no_show'),
(9, 6, 2, 5, 8,  CURDATE() - INTERVAL 12 DAY + INTERVAL 14 HOUR, 'completed', NULL, NULL),
--  10 리뷰 작성 시연 — 19번(kyumi1003@naver.com) 이 강남점에서 볼륨 매직을 받은 건.
--
--  status 가 'confirmed' 인 것이 핵심이다. 리뷰 작성 목록(findReviewableReservations)은
--  "시각이 지난 confirmed + 리뷰 없음" 만 고른다. 방문 완료를 시스템이 알 수 없어
--  completed 전이를 두지 않았기 때문이다(ReviewMapper.xml 주석 참고).
--  그래서 'completed' 로 두면 리뷰를 쓸 수 없다 — 위 2번이 그 경우다.
--
--  Point_Transactions 도 만들지 않는다. 리뷰를 쓰면 ReviewService.write 가
--  pointService.earn(...'리뷰 작성 적립') 을 부르는데, (reservation_id, tx_type) 이
--  유니크라 여기서 미리 넣어두면 적립이 중복키로 실패한다.
(10, 19, 1, 2, 3, CURDATE() - INTERVAL 1 DAY + INTERVAL 14 HOUR, 'confirmed', NULL, NULL),
--  11 리뷰 작성 시연 — 손님1(user1@salu.com, 결제 시연 주인공) 몫.
--  10번과 일부러 다른 매장(홍대점)에 둔다. 같은 매장에 몰아두면 리뷰 작성을
--  두 계정으로 보여줄 때 강남점 리뷰 목록만 계속 길어진다.
--  손님1의 다른 예약과 날짜가 겹치지 않는 3일 전으로 잡았다
--  (1번이 2일 전 강남점이라, 같은 날 다른 구 매장을 붙이면 동선이 말이 안 된다).
(11, 5, 2, 7, 14, CURDATE() - INTERVAL 3 DAY + INTERVAL 15 HOUR, 'confirmed', NULL, NULL);


-- ============================================================
--  Coupons
-- ============================================================
--  3번(웰컴 1만원)은 앞머리 컷(10,000원)에만 쓰이는 쿠폰이라 최종 금액이 0원이 된다.
--  0원이면 CheckoutService 가 pg_provider 를 ZERO 로 잡아 카카오페이를 거치지 않는다.
--  결제창이 안 뜰 때의 백업 시연 경로.
INSERT INTO Coupons
    (coupon_id, salon_id, service_id, coupon_name, coupon_code, discount_type, discount_value,
     max_discount, min_order_amount, valid_from, valid_until, issue_type, once_per_user, is_active) VALUES
(1, NULL, NULL, '여름맞이 20% 할인',   NULL,      'percent', 20.00, 30000, 0,
    CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 60 DAY, 'admin',  0, 1),
(2, NULL, NULL, '신규 가입 5,000원',   NULL,      'amount',  5000.00, NULL, 20000,
    CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 60 DAY, 'signup', 1, 1),
(3, 1,    1,    '앞머리 컷 무료 쿠폰', NULL,      'amount',  10000.00, NULL, 0,
    CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 60 DAY, 'admin',  0, 1),
(4, NULL, NULL, '코드 등록 3,000원',   'SALU2026','amount',  3000.00, NULL, 10000,
    CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 60 DAY, 'code',   1, 1);

--  4번(코드형)은 일부러 발급하지 않는다 — 마이페이지에서 SALU2026 을 직접 등록하는 시연용.
INSERT INTO User_Coupons (user_coupon_id, user_id, coupon_id, status, expires_at) VALUES
(1, 5, 1, 'available', CURDATE() + INTERVAL 60 DAY),
(2, 5, 2, 'available', CURDATE() + INTERVAL 60 DAY),
(3, 5, 3, 'available', CURDATE() + INTERVAL 60 DAY),
(4, 6, 1, 'available', CURDATE() + INTERVAL 60 DAY);


-- ============================================================
--  Payments
-- ============================================================
--  3번 예약(도율 거절 시연 대상)만 pg_provider 를 ZERO 로 둔다.
--  KAKAOPAY 로 두면 거절 시 가짜 tid 로 카카오 취소 API 를 호출해 실패한다.
INSERT INTO Payments
    (payment_id, reservation_id, user_id, amount, original_amount, coupon_discount, point_used,
     user_coupon_id, pg_provider, payment_method, payment_status, transaction_id, paid_at) VALUES
(1, 1, 5, 35000,  35000,  0,     0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0001', CURDATE() - INTERVAL 2 DAY),
(2, 2, 5, 150000, 150000, 0,     0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0002', CURDATE() - INTERVAL 5 DAY),
(3, 3, 5, 0,      90000,  0, 90000, NULL, 'ZERO',     '전액 할인',   'completed', 'ZERO-3',        CURDATE() - INTERVAL 1 DAY),
(4, 4, 6, 35000,  35000,  0,     0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0004', CURDATE() - INTERVAL 3 DAY),
(5, 5, 5, 25000,  25000,  0,     0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0005', CURDATE() - INTERVAL 1 DAY),
(6, 6, 5, 80000,  80000,  0,     0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0006', CURDATE()),
(7, 7, 6, 60000,  60000,  0,     0, NULL, 'KAKAOPAY', '카카오페이', 'refunded',  'DEMO-TID-0007', CURDATE() - INTERVAL 8 DAY),
(8, 8, 7, 35000,  35000,  0,     0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0008', CURDATE() - INTERVAL 10 DAY),
(9, 9, 6, 120000, 120000, 0,     0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0009', CURDATE() - INTERVAL 12 DAY),
--  10번(리뷰 작성 시연 대상)의 결제. 볼륨 매직 150,000원 정가 결제.
--  transaction_id 가 4자리라 배경 예약 생성기가 쓰는 6자리('DEMO-TID-000011' 꼴)와 겹치지 않는다.
(10, 10, 19, 150000, 150000, 0, 0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0010', CURDATE() - INTERVAL 2 DAY),
--  11번(손님1 리뷰 작성 시연 대상)의 결제. 홍대점 헤어 클리닉 75,000원 정가 결제.
(11, 11, 5, 75000, 75000, 0, 0, NULL, 'KAKAOPAY', '카카오페이', 'completed', 'DEMO-TID-0011', CURDATE() - INTERVAL 3 DAY);


-- ============================================================
--  Point_Transactions — Users.point_balance 와 balance_after 가 맞아야 한다
-- ============================================================
--  손님1 : 5,000(리뷰) → 8,000(리뷰) = 잔액 8,000
--  손님2 : 1,500(관리자 지급)        = 잔액 1,500
--  적립금은 1,000원 미만이면 결제 화면에서 입력칸 자체가 열리지 않는다.
INSERT INTO Point_Transactions
    (user_id, reservation_id, tx_type, amount, balance_after, description, created_at) VALUES
(5, 1,    'earn', 5000, 5000, '리뷰 작성 적립',   CURDATE() - INTERVAL 2 DAY),
(5, NULL, 'admin', 3000, 8000, '이벤트 적립금 지급', CURDATE() - INTERVAL 1 DAY),
(6, 9,    'earn', 1500, 1500, '리뷰 작성 적립',   CURDATE() - INTERVAL 12 DAY);


-- ============================================================
--  Reviews — 2번 예약은 일부러 리뷰를 남기지 않는다 (예약내역에 리뷰 없는 완료 건을 두기 위해).
--  리뷰 작성 시연 자체는 10번 예약(지난 confirmed)으로 한다.
-- ============================================================
INSERT INTO Reviews (review_id, user_id, salon_id, reservation_id, rating, comment, created_at) VALUES
(1, 5, 1, 1, 5, '커트 상담을 꼼꼼히 해주셔서 만족스러웠습니다. 얼굴형에 딱 맞게 잘라주셨어요.', CURDATE() - INTERVAL 2 DAY),
(2, 6, 2, 9, 4, '히피펌 결이 자연스럽게 잘 나왔어요. 다만 대기 시간이 좀 길었습니다.',           CURDATE() - INTERVAL 11 DAY),
(3, 7, 1, 8, 3, '시술 자체는 괜찮았는데 예약 시간이 밀렸어요.',                                   CURDATE() - INTERVAL 9 DAY);


-- ============================================================
--  매장별 예약 이력 — 손님에게 노출되는 매장(active) 전부
-- ============================================================
--  위의 예약 1~9 는 시나리오가 정해진 시연용이라 손대지 않는다.
--  여기서는 매장 목록·상세·점주 대시보드가 비어 보이지 않도록 배경 예약을 깐다.
--
--  전부 배경 손님(guest%@salu.com) 명의다. 아래 결제·리뷰 INSERT 도 이 이메일 패턴
--  하나로 이 예약들만 골라낸다 — id 범위로 적으면 계정이 늘 때마다 어긋나고,
--  reservation_id > 9 같은 AUTO_INCREMENT 가정에도 기대지 않는다.
--
--  n 별 성격:
--    4,5,9,14,19,26,33,41,50 → 확정(미래)
--    7,22,37 → 취소(손님 자가취소)   12,29,45 → 취소(노쇼)   나머지 → 완료(과거)
--
--  건수는 매장 성격에 따라 나눈다:
--    1·2번(시연 본선 매장) 56건 — 점주 예약목록이 size=10 이라 51건부터 6페이지가 된다.
--    나머지 매장 10~16건 — 전 매장을 56건으로 깔면 예약이 3천 건을 넘어가고,
--    시드를 다시 돌릴 때마다 그만큼 느려진다. 점주 시연은 강남/홍대점에서 하므로
--    페이지네이션이 필요한 곳만 채운다.
--
--  건수를 10건 밑으로 줄이면 매장당 리뷰가 2~3건까지 떨어지고, 그러면 평균 별점이
--  표본이 작아 크게 튄다 (아래에서 평균을 다시 계산하므로 목록의 별점이 통째로 흔들린다).
INSERT INTO Reservations
    (user_id, salon_id, stylist_id, service_id, reservation_time, status, reject_reason, cancel_type)
WITH RECURSIVE seq(n) AS (
    SELECT 1 UNION ALL SELECT n + 1 FROM seq WHERE n < 56
),
guests AS (
    SELECT user_id, ROW_NUMBER() OVER (ORDER BY user_id) - 1 AS rn, COUNT(*) OVER () AS cnt
    FROM Users WHERE email LIKE 'guest%@salu.com'
),
sal AS (
    SELECT salon_id FROM Salons WHERE activation_status = 'active' AND closed_at IS NULL
),
st AS (
    SELECT salon_id, stylist_id,
           ROW_NUMBER() OVER (PARTITION BY salon_id ORDER BY stylist_id) AS rn,
           COUNT(*)     OVER (PARTITION BY salon_id)                     AS cnt
    FROM Stylists
),
sv AS (
    SELECT salon_id, service_id,
           ROW_NUMBER() OVER (PARTITION BY salon_id ORDER BY service_id) AS rn,
           COUNT(*)     OVER (PARTITION BY salon_id)                     AS cnt
    FROM Services
)
SELECT g.user_id,
       sal.salon_id,
       st.stylist_id,
       sv.service_id,
       CASE WHEN seq.n IN (4, 5, 9, 14, 19, 26, 33, 41, 50)
            --  미래 예약은 스타일리스트 스케줄이 깔린 21일 안에 들어와야 한다.
            THEN CURDATE() + INTERVAL (1 + MOD(seq.n * 3 + sal.salon_id, 20)) DAY
                           + INTERVAL (11 + MOD(sal.salon_id + seq.n, 7)) HOUR
            ELSE CURDATE() - INTERVAL (seq.n * 3 + MOD(sal.salon_id, 7)) DAY
                           + INTERVAL (11 + MOD(sal.salon_id + seq.n, 7)) HOUR
       END,
       CASE WHEN seq.n IN (4, 5, 9, 14, 19, 26, 33, 41, 50) THEN 'confirmed'
            WHEN seq.n IN (7, 12, 22, 29, 37, 45)            THEN 'cancelled'
            ELSE                                                  'completed' END,
       CASE WHEN seq.n IN (7, 22, 37)  THEN '고객 요청으로 취소되었습니다.'
            WHEN seq.n IN (12, 29, 45) THEN '예약 시간에 방문하지 않으셨습니다.'
            ELSE NULL END,
       CASE WHEN seq.n IN (7, 22, 37)  THEN 'user_cancelled'
            WHEN seq.n IN (12, 29, 45) THEN 'no_show'
            ELSE NULL END
FROM sal
CROSS JOIN seq
JOIN st ON st.salon_id = sal.salon_id AND st.rn = MOD(seq.n, st.cnt) + 1
JOIN sv ON sv.salon_id = sal.salon_id AND sv.rn = MOD(seq.n * 2, sv.cnt) + 1
JOIN guests g ON g.rn = MOD(sal.salon_id * 7 + seq.n * 3, g.cnt)
WHERE seq.n <= CASE WHEN sal.salon_id IN (1, 2) THEN 56
                    --  49번(헤어랩 성동)은 소개글부터 "신규 매장" 이다. 이번 달에 문을 연
                    --  매장으로 쓰려고 이력을 짧게 끊는다 — 예약이 두 달 전까지 있으면
                    --  아래에서 created_at 을 이번 달로 둘 수 없다(가입 전 예약이 된다).
                    WHEN sal.salon_id = 49 THEN 6
                    ELSE 10 + MOD(sal.salon_id, 7) END;


-- 배경 예약의 결제 — Payments 는 예약과 1:1 이라, 없으면 예약 상세에서 결제 정보가 빈다.
-- 쿠폰·적립금은 쓰지 않은 정가 결제로 둔다 (User_Coupons 재고를 건드리지 않기 위해서다).
-- paid_at 이 미래가 되지 않도록 NOW() 로 잘라 둔다 (확정 예약은 시술일이 아직 안 왔다).
INSERT INTO Payments
    (reservation_id, user_id, amount, original_amount, coupon_discount, point_used,
     user_coupon_id, pg_provider, payment_method, payment_status, transaction_id, paid_at)
SELECT r.reservation_id, r.user_id, sv.price, sv.price, 0, 0,
       NULL, 'KAKAOPAY', '카카오페이',
       -- 노쇼는 환불하지 않는다 (선불 금액을 매장이 정산한다) — 예약 1~9 의 8번과 같은 규칙
       CASE WHEN r.cancel_type = 'user_cancelled' THEN 'refunded' ELSE 'completed' END,
       CONCAT('DEMO-TID-', LPAD(r.reservation_id, 6, '0')),
       LEAST(r.reservation_time - INTERVAL 1 DAY, NOW())
FROM Reservations r
JOIN Services sv ON sv.service_id = r.service_id
WHERE r.user_id IN (SELECT user_id FROM Users WHERE email LIKE 'guest%@salu.com');


-- 배경 예약의 리뷰 — 완료 예약 중 6건에 1건은 일부러 리뷰를 비운다.
-- (전부 리뷰가 달려 있으면 "리뷰 작성 가능" 목록이 비어 리뷰 작성 시연을 못 한다)
-- 별점은 Salons.average_rating(위에서 손으로 정해 둔 목표값) 을 중심으로 흔들고,
-- 실제 평균은 이 블록 아래에서 다시 계산해 덮어쓴다.
INSERT INTO Reviews (user_id, salon_id, reservation_id, rating, comment, created_at)
SELECT t.user_id, t.salon_id, t.reservation_id, t.rating,
       CASE WHEN t.rating >= 4
            THEN ELT(MOD(t.reservation_id, 6) + 1,
                     '상담부터 마무리까지 꼼꼼하셨어요. 다음에도 여기로 올 것 같습니다.',
                     '원하는 스타일을 사진으로 보여드렸는데 거의 그대로 나왔어요.',
                     '매장이 깔끔하고 대기 없이 바로 시술 들어가서 좋았습니다.',
                     '가격 대비 만족도가 높아요. 주변에도 추천했습니다.',
                     '두피가 예민한 편인데 자극 없이 편하게 받았어요.',
                     '시술 후 홈케어 방법까지 알려주셔서 도움이 많이 됐습니다.')
            ELSE ELT(MOD(t.reservation_id, 3) + 1,
                     '결과는 무난했는데 예약 시간보다 조금 밀려서 기다렸습니다.',
                     '시술은 괜찮았지만 매장이 붐벼서 조금 정신없었어요.',
                     '나쁘지 않았어요. 다만 상담이 조금 더 자세했으면 좋았을 것 같습니다.')
       END,
       t.created_at
FROM (
    SELECT r.user_id, r.salon_id, r.reservation_id,
           -- 오프셋을 reservation_id 나머지로 잡으면 매장마다 +1/-1 개수가 안 맞아
           -- 평균이 목표값에서 0.5 넘게 밀린다. 매장 안에서의 순번으로 돌려 균형을 맞춘다.
           LEAST(5, GREATEST(1,
               CAST(ROUND(s.average_rating) AS SIGNED)
               + CASE MOD(ROW_NUMBER() OVER (PARTITION BY r.salon_id ORDER BY r.reservation_id), 4)
                      WHEN 1 THEN 1 WHEN 3 THEN -1 ELSE 0 END
           )) AS rating,
           r.reservation_time + INTERVAL 1 DAY AS created_at
    FROM Reservations r
    JOIN Salons s ON s.salon_id = r.salon_id
    WHERE r.user_id IN (SELECT user_id FROM Users WHERE email LIKE 'guest%@salu.com')
      AND r.status = 'completed'
      AND MOD(r.reservation_id, 6) <> 0
) t;


-- Salons.average_rating 는 Reviews 를 캐시한 값이다 (ReviewMapper.refreshSalonAverageRating
-- 과 같은 식으로 다시 계산한다). 위에서 손으로 적어 둔 목표값이 실제 리뷰와 어긋난 채
-- 남으면, 매장 목록의 별점과 상세의 리뷰 목록이 서로 다른 숫자를 말하게 된다.
UPDATE Salons s
   SET s.average_rating = COALESCE(
         (SELECT ROUND(AVG(rv.rating), 1) FROM Reviews rv WHERE rv.salon_id = s.salon_id), 0);


-- ============================================================
--  Wishlists
-- ============================================================
INSERT INTO Wishlists (user_id, salon_id) VALUES
(5, 1),
(5, 2),
(6, 1);


-- ============================================================
--  Chats / Messages — 수겸 1:1 상담 시연 (빈 방보다 대화가 있는 편이 자연스럽다)
-- ============================================================
INSERT INTO Chats (chat_id, user1_id, user2_id, salon_id) VALUES
(1, 5, 2, 1),
(2, 6, 2, 2);

INSERT INTO Messages (chat_id, sender_id, message_content, is_read, sent_at) VALUES
(1, 5, '안녕하세요, 볼륨 매직 시술 시간이 얼마나 걸릴까요?',              1, NOW() - INTERVAL 3 HOUR),
(1, 2, '안녕하세요! 모발 길이에 따라 다르지만 보통 3시간 정도 소요됩니다.', 1, NOW() - INTERVAL 2 HOUR),
(1, 5, '감사합니다. 주차도 가능한가요?',                                   0, NOW() - INTERVAL 1 HOUR),
(2, 6, '히피펌 예약하려는데 이번 주 토요일 가능할까요?',                   0, NOW() - INTERVAL 30 MINUTE);


-- ============================================================
--  Advertisements — 관리자가 등록하는 메인 배너
-- ============================================================
INSERT INTO Advertisements
    (advertisement_id, title, description, image_url, target_url, display_order, active) VALUES
(1, '여름맞이 펌 20% 할인', '살루 헤어 전 매장 · 8월 한정', '/resources/images/ad1.svg', '/common/home', 1, 1),
(2, '첫 예약 5,000원 쿠폰', '지금 가입하면 즉시 지급',       '/resources/images/ad2.svg', '/common/coupons', 2, 1),
(3, '리뷰 쓰면 1,000원 적립', '시술 후 사진 리뷰 이벤트',    '/resources/images/ad3.svg', '/common/my-reviews', 3, 1);


-- ============================================================
--  커뮤니티 — 병휴 시연 + 관리자 신고 처리 시연
-- ============================================================
--  관리자 커뮤니티 화면(AdminController.community)의 "신고된 게시글" 목록은
--  postService.getBlindedPosts() 라서 status='blinded' 인 글만 뜬다.
--  신고만 쌓이고 블라인드가 안 된 글은 관리자 화면에 나타나지 않는다.
--  반면 "신고된 댓글" 은 comment_reports 가 1건이라도 있으면 바로 뜬다(임계값 없음).
--
--  자동 블라인드 임계값은 PostServiceImpl.REPORT_BLIND_THRESHOLD = 5.
--  Posts.report_count 는 신고할 때마다 +1 되는 캐시 컬럼이라
--  post_reports 의 행 수와 정확히 같아야 한다 (아래에서 검증한다).
--
--  게시글 3번은 신고 4건 / visible 로 둔다 — 임계값 직전이라 시연 중 1건만 더
--  신고하면 그 자리에서 블라인드되고 관리자 큐에 나타난다.
--  그 시연을 하는 계정(19번 kyumi1003)은 어느 글에도 신고자로 넣지 않았다.
--  이미 신고한 계정은 reportPost 가 "이미 신고한 게시글입니다" 로 막는다.
INSERT INTO Posts (post_id, user_id, title, content, category, salon_id, view_count, like_count, dislike_count, report_count, status, created_at) VALUES
(1, 5, '강남에서 볼륨 매직 잘하는 곳 추천해주세요',
    '곱슬이 심한 편인데 자연스럽게 펴주는 곳 찾고 있습니다. 추천 부탁드려요!',
    '질문', NULL, 128, 5, 0, 0, 'visible', NOW() - INTERVAL 5 DAY),
(2, 6, '살루 헤어 강남점 후기 남깁니다',
    '박원장님께 커트 받았는데 상담부터 꼼꼼하셨어요. 재방문 의사 100%입니다.',
    '후기', 1, 342, 12, 1, 0, 'visible', NOW() - INTERVAL 3 DAY),
--  ↓ 신고 4건 / 임계값(5) 직전. 여기에 1건 더 신고하는 것이 시연의 핵심 동선이다.
(3, 7, '광고성 글입니다 클릭하세요 !!!!',
    '지금 바로 연락주세요 특가 진행중 010-0000-0000 링크 클릭 클릭 클릭',
    '자유', NULL, 57, 0, 8, 4, 'visible', NOW() - INTERVAL 1 DAY),
(4, 5, '염색 후 색 빠짐 관리 어떻게 하시나요',
    '애쉬 계열로 염색했는데 2주 만에 다 빠졌어요. 홈케어 팁 공유해주세요.',
    '질문', NULL, 89, 3, 0, 0, 'visible', NOW() - INTERVAL 12 HOUR),
(5, 6, '오늘 홍대점 다녀왔습니다',
    '히피펌 했는데 웨이브가 딱 원하던 느낌이에요. 사진은 나중에 올릴게요.',
    '후기', 2, 45, 2, 0, 0, 'visible', NOW() - INTERVAL 4 HOUR),

--  6~10 : 목록을 채우는 정상 글. 카테고리(질문/후기/자유)를 고르게 섞었다.
(6, 9, '남자 커트 보통 얼마 주고 자르세요?',
    '동네 미용실이 갑자기 5천원 올려서요. 다들 얼마 내시는지 궁금합니다.',
    '자유', NULL, 421, 18, 1, 0, 'visible', NOW() - INTERVAL 7 DAY),
(7, 11, '탈색 3회 했더니 머리가 녹았어요',
    '애쉬 만들려고 연달아 탈색했는데 끝이 다 끊어집니다. 살릴 방법 있을까요?',
    '질문', NULL, 233, 9, 0, 0, 'visible', NOW() - INTERVAL 4 DAY),
(8, 12, '성수동 근처 두피 케어 잘하는 곳 있나요',
    '지성두피라 여름만 되면 고생입니다. 스케일링 받아보신 분 추천 부탁드려요.',
    '질문', NULL, 178, 6, 0, 0, 'visible', NOW() - INTERVAL 3 DAY),
(9, 14, '컬러랩 청담 애쉬 염색 후기',
    '탈색 2회 후 애쉬 넣었는데 원하던 톤이 딱 나왔습니다. 시간은 4시간 걸렸어요.',
    '후기', 6, 396, 21, 0, 0, 'visible', NOW() - INTERVAL 2 DAY),
(10, 10, '집에서 앞머리 자르다 망한 사람 저뿐인가요',
    '유튜브 보고 따라 했는데 눈썹 위 3cm 가 됐습니다. 한 달만 버티면 되겠죠…',
    '자유', NULL, 512, 27, 0, 0, 'visible', NOW() - INTERVAL 30 HOUR),

--  11~15 : 신고가 임계값을 넘겨 이미 블라인드된 글 5건 = 관리자 신고 큐의 내용물.
--  신고 사유가 스팸/비방/개인정보로 갈려야 관리자 상세의 "사유 요약" 이 의미를 갖는다.
(11, 7, '★★★ 초저금리 대출 상담 문의 환영 ★★★',
    '당일 승인 가능합니다 지금 바로 연락주세요 010-0000-0000 카톡 상담 환영',
    '자유', NULL, 88, 0, 12, 6, 'blinded', NOW() - INTERVAL 6 DAY),
(12, 7, '지금 접속하면 사은품 100% 증정 이벤트',
    '아래 링크 눌러서 가입만 하면 됩니다 선착순 마감 임박 서두르세요',
    '자유', NULL, 64, 0, 9, 5, 'blinded', NOW() - INTERVAL 5 DAY),
(13, 13, '여기 사장 진짜 최악이네요 다들 거르세요',
    '말투부터 사람 무시하고 돈만 밝힙니다 이런 데는 망해야 정신 차리죠',
    '자유', NULL, 507, 3, 24, 7, 'blinded', NOW() - INTERVAL 4 DAY),
(14, 15, '(광고) 헤어 제품 공동구매 링크 남깁니다',
    '살롱 전용 트리트먼트 반값에 가져갑니다 재고 소진 시 마감이니 서두르세요',
    '자유', NULL, 71, 1, 6, 5, 'blinded', NOW() - INTERVAL 2 DAY),
(15, 16, '이 사람 연락처인데 다들 조심하세요',
    '예약 펑크 내고 연락 두절입니다 010-0000-0000 이 번호 기억해 두세요',
    '자유', NULL, 302, 2, 14, 5, 'blinded', NOW() - INTERVAL 8 HOUR),

--  16~18 : 19번(kyumi1003@naver.com) 이 쓴 글 = 마이페이지 "내가 쓴 글" 탭.
--  17·18 은 아래에서 다른 사람 댓글을 받아 "내 글에 달린 댓글" 탭도 채운다.
(16, 19, '펌 유지 기간 보통 얼마나 가나요?',
    '지난달에 볼륨매직 했는데 벌써 뿌리가 뜹니다. 다들 몇 개월에 한 번 하시나요?',
    '질문', NULL, 156, 7, 0, 0, 'visible', NOW() - INTERVAL 6 DAY),
(17, 19, '살루 헤어 강남점 볼륨매직 후기',
    '이실장님께 받았습니다. 3시간 걸렸지만 뻗침이 확실히 잡혀서 만족해요.',
    '후기', 1, 284, 15, 0, 0, 'visible', NOW() - INTERVAL 2 DAY),
(18, 19, '두피 스케일링 처음 받아봤는데 시원하네요',
    '지성두피라 반신반의했는데 받고 나니 머리가 가벼워요. 주기적으로 받아볼까 합니다.',
    '자유', NULL, 97, 4, 0, 0, 'visible', NOW() - INTERVAL 20 HOUR);


INSERT INTO Comments (comment_id, post_id, user_id, content, created_at) VALUES
(1, 1, 6, '살루 헤어 강남점 이실장님 추천드려요. 볼륨 매직 전문이세요.', NOW() - INTERVAL 4 DAY),
(2, 1, 7, '저도 거기 다녀왔는데 만족했습니다.',                          NOW() - INTERVAL 4 DAY),
(3, 2, 5, '후기 감사합니다! 저도 예약해봐야겠어요.',                      NOW() - INTERVAL 2 DAY),
(4, 3, 5, '신고했습니다.',                                                NOW() - INTERVAL 20 HOUR),
(5, 4, 6, '컬러 전용 샴푸 쓰시면 확실히 덜 빠져요.',                      NOW() - INTERVAL 6 HOUR),

--  6~20 : 새 글 6~15 에 1~2개씩. 7·12 는 19번이 단 댓글이다.
(6,  6,  12, '동네마다 다른데 저는 2만원 초반에 자릅니다.',                  NOW() - INTERVAL 7 DAY),
(7,  6,  19, '저도 그 정도 냅니다. 강남 쪽은 확실히 더 비싸더라고요.',       NOW() - INTERVAL 6 DAY),
(8,  7,  14, '탈색은 텀을 두셔야 해요. 우선 클리닉부터 받아보시길.',         NOW() - INTERVAL 4 DAY),
(9,  7,  9,  '저도 같은 경험 있는데 단백질 트리트먼트가 도움 됐습니다.',     NOW() - INTERVAL 3 DAY),
(10, 8,  15, '프리미엄 한남 두피 집중 케어 받아보세요. 저는 만족했어요.',    NOW() - INTERVAL 3 DAY),
(11, 9,  10, '색 진짜 예쁘게 나왔네요. 유지 관리는 어떻게 하세요?',          NOW() - INTERVAL 2 DAY),
(12, 9,  19, '저 여기 예약해뒀는데 후기 보니 더 기대되네요.',                NOW() - INTERVAL 1 DAY),
(13, 10, 8,  '앞머리는 그냥 미용실 가는 게 답입니다…',                       NOW() - INTERVAL 28 HOUR),
(14, 10, 13, '저도 어제 망해서 모자 쓰고 다녀요.',                           NOW() - INTERVAL 26 HOUR),
(15, 11, 8,  '신고합니다. 이런 글 계속 올라오네요.',                         NOW() - INTERVAL 6 DAY),
(16, 12, 9,  '링크 누르지 마세요. 전형적인 스팸입니다.',                     NOW() - INTERVAL 5 DAY),
(17, 13, 10, '근거 없는 비방은 좀 아닌 것 같습니다.',                        NOW() - INTERVAL 4 DAY),
(18, 13, 11, '저는 오히려 친절하게 상담받았는데요.',                         NOW() - INTERVAL 4 DAY),
(19, 14, 12, '광고글 신고할게요.',                                           NOW() - INTERVAL 2 DAY),
(20, 15, 14, '개인정보 올리시면 안 됩니다. 지워주세요.',                     NOW() - INTERVAL 7 HOUR),

--  21~22 : 19번이 남의 글에 단 댓글 (위 7·12 와 합쳐 "내가 쓴 댓글" 탭 4건)
(21, 1,  19, '저도 볼륨매직 알아보는 중인데 정보 감사합니다.',               NOW() - INTERVAL 4 DAY),
(22, 4,  19, '컬러 전용 샴푸에 냉수 헹굼 조합이 제일 낫더라고요.',           NOW() - INTERVAL 10 HOUR),

--  23~26 : 19번 글(16·17·18)에 달린 남의 댓글 = "내 글에 달린 댓글" 탭 4건.
--  findRepliesToUserPosts 가 c.user_id != 글쓴이 조건을 걸어서, 19번 본인 댓글은 여기 안 잡힌다.
(23, 16, 9,  '관리 잘하시면 6개월은 갑니다. 저는 4개월쯤 다시 했어요.',      NOW() - INTERVAL 5 DAY),
(24, 16, 15, '펌 종류마다 달라요. 히피펌은 좀 더 빨리 풀리더라고요.',        NOW() - INTERVAL 5 DAY),
(25, 17, 11, '후기 잘 봤습니다! 예약은 얼마나 미리 잡으셨나요?',             NOW() - INTERVAL 1 DAY),
(26, 18, 13, '두피 스케일링 시원하죠. 저도 두 달에 한 번씩 받습니다.',       NOW() - INTERVAL 12 HOUR),

--  27~28 : 신고 대상 댓글. 관리자 "신고된 댓글" 목록을 채운다.
(27, 2,  7,  '이 정도 후기면 알바 아닌가요? 믿고 거릅니다.',                 NOW() - INTERVAL 2 DAY),
(28, 10, 16, '글쓴이 사진 보니까 답이 없네요.',                              NOW() - INTERVAL 24 HOUR);


--  게시글 반응. 19번은 일부러 빼 두었다 — 시연 중 좋아요/싫어요를 직접 눌러야 하는데,
--  post_likes 는 (post_id, user_id) 가 유니크라 이미 행이 있으면 첫 클릭이 취소로 동작한다.
--  like_count/dislike_count 는 반응할 때마다 +1/-1 되는 캐시 컬럼이라 실제 행 수와
--  꼭 같지는 않다 (표시용 숫자를 크게 잡아 둔 글이 있다).
INSERT INTO post_likes (post_id, user_id, reaction_type) VALUES
(1, 6, 'like'),
(1, 7, 'like'),
(2, 5, 'like'),
(2, 7, 'like'),
(3, 5, 'dislike'),
(3, 6, 'dislike'),
(4, 6, 'like'),
(6, 10, 'like'), (6, 12, 'like'),
(7, 9, 'like'),
(8, 15, 'like'),
(9, 10, 'like'), (9, 11, 'like'),
(10, 8, 'like'), (10, 13, 'like'),
(11, 8, 'dislike'), (11, 9, 'dislike'),
(12, 9, 'dislike'),
(13, 10, 'dislike'), (13, 11, 'dislike'),
(14, 12, 'dislike'),
(15, 14, 'dislike'),
(16, 9, 'like'), (16, 15, 'like'),
(17, 11, 'like'),
(18, 13, 'like');


--  게시글 신고. post_reports 는 (post_id, user_id) 유니크라 한 글에 한 사람이 한 번만 신고한다.
--  행 수 = 그 글의 report_count 여야 한다 (아래 검증 쿼리가 어긋나면 잡아낸다).
--  글쓴이 본인은 신고자에 넣지 않았고, 19번(kyumi1003)은 어디에도 넣지 않았다.
INSERT INTO post_reports (post_id, user_id, reason, reason_detail) VALUES
--  3번 : 4건 (임계값 직전 — 여기에 19번이 1건 더 신고하면 블라인드된다)
(3, 5, 'spam',  NULL),
(3, 6, 'spam',  NULL),
(3, 2, 'other', '연락처를 반복해서 올리고 있습니다.'),
(3, 8, 'spam',  NULL),
--  11번 : 6건 (대출 스팸)
(11, 8, 'spam', NULL), (11, 9, 'spam', NULL), (11, 10, 'spam', NULL),
(11, 11, 'spam', NULL), (11, 12, 'illegal', NULL),
(11, 13, 'other', '같은 내용을 매일 올리고 있습니다.'),
--  12번 : 5건 (피싱성 링크)
(12, 8, 'spam', NULL), (12, 9, 'spam', NULL), (12, 10, 'illegal', NULL),
(12, 11, 'spam', NULL), (12, 14, 'spam', NULL),
--  13번 : 7건 (매장 비방) — 신고 수가 가장 많아 관리자 목록 맨 위에 온다
(13, 5, 'abuse', NULL), (13, 6, 'abuse', NULL), (13, 8, 'abuse', NULL),
(13, 9, 'abuse', NULL), (13, 10, 'abuse', NULL), (13, 11, 'abuse', NULL),
(13, 12, 'other', '특정 매장을 지목해 반복 비방합니다.'),
--  14번 : 5건 (상업 광고)
(14, 8, 'spam', NULL), (14, 9, 'spam', NULL), (14, 10, 'spam', NULL),
(14, 12, 'spam', NULL), (14, 13, 'spam', NULL),
--  15번 : 5건 (개인정보 노출)
(15, 8, 'privacy', NULL), (15, 11, 'privacy', NULL), (15, 13, 'privacy', NULL),
(15, 14, 'privacy', NULL),
(15, 17, 'other', '제3자 연락처를 그대로 적어두었습니다.');


--  신고된 댓글 3건. 임계값이 없어 1건만 쌓여도 관리자 목록에 뜬다.
--  신고 수 내림차순으로 정렬되므로 28 → 27 → 4 순으로 보인다.
INSERT INTO comment_reports (comment_id, user_id, reason, reason_detail) VALUES
(4, 7, 'abuse', NULL),
(27, 5, 'abuse', NULL), (27, 6, 'abuse', NULL),
(28, 8, 'abuse', NULL), (28, 9, 'abuse', NULL),
(28, 10, 'other', '작성자 외모를 조롱하고 있습니다.');


-- ============================================================
--  커뮤니티 목록 채우기 — 목록이 5페이지를 넘도록
-- ============================================================
--  CommunityController.list 는 size=10 고정이라 노출(visible) 글이 51건부터 6페이지가 된다.
--  위의 1~18 은 시나리오가 정해진 글이라 손대지 않고, 여기서 배경 글만 더 깐다.
--  제목/본문은 조합으로 만든다 — 45건을 손으로 쓰면 파일만 길어지고 고칠 때 다 손봐야 한다.
--  작성자는 배경 손님(guest%)이라 시연 계정들의 "내가 쓴 글" 탭이 더러워지지 않는다.
INSERT INTO Posts (user_id, title, content, category, salon_id,
                   view_count, like_count, dislike_count, report_count, status, created_at)
WITH RECURSIVE seq(n) AS (
    SELECT 1 UNION ALL SELECT n + 1 FROM seq WHERE n < 45
),
guests AS (
    SELECT user_id, ROW_NUMBER() OVER (ORDER BY user_id) - 1 AS rn, COUNT(*) OVER () AS cnt
    FROM Users WHERE email LIKE 'guest%@salu.com'
)
SELECT g.user_id,
       --  주제 9개 × 말끝 5개 = 45가지. seq.n 은 1~45 이고 9와 5가 서로소라
       --  (n mod 9, n mod 5) 조합이 45번 모두 다르게 나온다 — 제목이 하나도 겹치지 않는다.
       --  풀 하나만 쓰면 45건이 같은 제목 5개씩으로 갈려 목록이 대놓고 더미로 보인다.
       CONCAT(ELT(1 + MOD(seq.n, 9),
                  '커트 주기', '펌 관리', '염색 색 유지', '두피 건조', '앞머리 기르기',
                  '디자이너 변경', '가르마 방향', '헤어 에센스', '미용실에서 대화'),
              ELT(1 + MOD(seq.n, 5),
                  ' 어떻게 하세요?',
                  ' 다들 어떻게 하시나요',
                  ' 팁 좀 알려주세요',
                  ' 관련해서 질문드립니다',
                  ' 경험 공유 부탁드려요')),
       ELT(1 + MOD(seq.n * 3, 6),
           '검색해봐도 사람마다 말이 달라서요. 경험 있으신 분들 의견 궁금합니다.',
           '지난주에 시술받고 나서 계속 신경 쓰이는 부분이 있어 여쭤봅니다.',
           '처음이라 뭘 기준으로 골라야 할지 모르겠어요. 조언 부탁드립니다.',
           '비슷한 고민 하셨던 분들 어떻게 해결하셨는지 듣고 싶습니다.',
           '나름대로 찾아봤는데 확신이 안 서네요. 조금만 도와주세요.',
           '별거 아닌 것 같아도 매번 고민되는 부분이라 글 남깁니다.'),
       ELT(1 + MOD(seq.n, 3), '질문', '자유', '후기'),
       NULL,
       30 + MOD(seq.n * 37, 400),          -- 조회수
       MOD(seq.n * 5, 14),                 -- 좋아요
       MOD(seq.n, 3),                      -- 별로예요
       0, 'visible',
       --  1~45일 전으로 흩어 놓는다. 전부 같은 시각이면 최신순 정렬이 무의미해진다.
       NOW() - INTERVAL seq.n DAY - INTERVAL MOD(seq.n * 7, 24) HOUR
FROM seq
JOIN guests g ON g.rn = MOD(seq.n * 5, g.cnt);

--  배경 글마다 댓글 1~2개. 댓글이 0인 글만 늘어놓으면 목록의 댓글수가 전부 0으로 보인다.
INSERT INTO Comments (post_id, user_id, content, created_at)
SELECT p.post_id, g.user_id,
       ELT(1 + MOD(p.post_id * 3 + t.k, 7),
           '저도 같은 게 궁금했는데 댓글 보고 갑니다.',
           '사람마다 다르긴 한데 저는 두 달에 한 번 정도로 잡아요.',
           '디자이너분께 여쭤보니 모발 상태 따라 다르다고 하시더라고요.',
           '저는 이렇게 해서 효과 봤습니다. 참고만 하세요.',
           '공감돼서 댓글 남깁니다. 저만 그런 게 아니었네요.',
           '검색해서 들어왔는데 도움 많이 됐어요. 감사합니다.',
           '경험상 무리해서 바꾸는 것보다 천천히 가는 게 낫더라고요.'),
       p.created_at + INTERVAL (1 + t.k) HOUR
FROM Posts p
CROSS JOIN (SELECT 1 AS k UNION ALL SELECT 2) t
JOIN (SELECT user_id, ROW_NUMBER() OVER (ORDER BY user_id) - 1 AS rn, COUNT(*) OVER () AS cnt
      FROM Users WHERE email LIKE 'guest%@salu.com') g
  ON g.rn = MOD(p.post_id * 11 + t.k * 4, g.cnt)
WHERE p.post_id > 18                       -- 시나리오 글(1~18)의 댓글은 위에서 직접 넣었다
  AND (t.k = 1 OR MOD(p.post_id, 2) = 0);  -- 짝수 글만 댓글 2개


-- ============================================================
--  매장 이미지 — 파일명을 salon_id 에 맞춰 한꺼번에 정리한다
-- ============================================================
--  이미지 카드(SVG)에 매장명이 글자로 박혀 있다. 그래서 salon1.svg 를 여러 매장이
--  돌려 쓰면 "클래식 바버샵 강남" 카드에 "살루 헤어 강남점" 이라고 적힌 그림이 뜬다.
--  매장당 파일 하나(salon{id}.svg)로 두고, 파일은 sql/tools/gen_salon_images.py 가
--  DB 의 salon_name 을 읽어 만든다. 매장명을 고쳤으면 그 스크립트를 다시 돌릴 것.
--
--  25번(1차 승인 직후 매장)만 NULL 로 남긴다 — insertSalon 이 image_url 을 건드리지
--  않으므로, 값이 있으면 "승인 직후 상태" 재현이 깨진다.
UPDATE Salons
   SET image_url = CONCAT('/resources/images/salon', salon_id, '.svg')
 WHERE salon_id <> 25;


-- ============================================================
--  등록일(created_at) 흩기 — 관리자 통계 카드가 말이 되게
-- ============================================================
--  created_at 은 DEFAULT CURRENT_TIMESTAMP 라, 손대지 않으면 매장 60곳·회원 60명이
--  전부 "시드를 돌린 그 순간" 에 생긴 것이 된다. 그러면 관리자 화면에서
--    운영중인 매장 57 / 이번 달 신규 등록 60
--  처럼 신규가 전체보다 많아 보이는 카드가 나온다 (countNewSalonsThisMonth 가
--  이번 달에 만들어진 매장을 세는데, 그게 곧 전체이기 때문이다).
--
--  기준을 "며칠 전" 이 아니라 이번 달 1일로 잡는다. NOW() - INTERVAL n DAY 로 두면
--  시연을 매월 2~3일에 하는 순간 이번 달 신규가 0~1건으로 쪼그라든다.
--
--  이번 달 신규로 둘 매장: 준비중 3곳(3·4·25) + 49번(신규 오픈 매장).
--  나머지는 월초 이전으로 흩는다.
UPDATE Salons
   SET created_at = CASE
         WHEN salon_id IN (3, 4, 25, 49)
              -- 이번 달 1일 + 0~2일. 시연일이 1~2일이어도 미래가 되지 않게 NOW() 로 자른다.
              THEN LEAST(DATE_FORMAT(NOW(), '%Y-%m-01')
                         + INTERVAL MOD(salon_id, 3) DAY + INTERVAL 10 HOUR, NOW())
         ELSE DATE_FORMAT(NOW(), '%Y-%m-01')
              - INTERVAL (1 + MOD(salon_id * 29, 500)) DAY + INTERVAL 10 HOUR
       END;

--  이번 달 신규로 둘 회원: 18·19(실제 소셜 가입) + 20(1차 승인이 막 끝난 점주).
--  나머지는 월초 이전으로 흩는다.
UPDATE Users
   SET created_at = CASE
         WHEN user_id IN (18, 19, 20)
              THEN LEAST(DATE_FORMAT(NOW(), '%Y-%m-01')
                         + INTERVAL MOD(user_id, 3) DAY + INTERVAL 10 HOUR, NOW())
         ELSE DATE_FORMAT(NOW(), '%Y-%m-01')
              - INTERVAL (1 + MOD(user_id * 31, 600)) DAY + INTERVAL 10 HOUR
       END;

--  안전망: 가입일보다 먼저 잡힌 예약이 있으면 가입일을 그 앞으로 당긴다.
--  위 흩기는 id 로만 나눈 것이라, 예약 이력이 긴 계정/매장이 최근 등록으로 잡힐 수 있다.
--  "가입도 안 한 사람이 예약했다" 로 보이면 통계보다 더 눈에 띄는 문제가 된다.
UPDATE Users u
  JOIN (SELECT user_id, MIN(reservation_time) AS first_at FROM Reservations GROUP BY user_id) r
    ON r.user_id = u.user_id
   SET u.created_at = r.first_at - INTERVAL 7 DAY
 WHERE u.created_at > r.first_at;

UPDATE Salons s
  JOIN (SELECT salon_id, MIN(reservation_time) AS first_at FROM Reservations GROUP BY salon_id) r
    ON r.salon_id = s.salon_id
   SET s.created_at = r.first_at - INTERVAL 7 DAY
 WHERE s.created_at > r.first_at;


-- ============================================================
--  Notifications — 손님1 알림함
-- ============================================================
INSERT INTO Notifications (user_id, type, title, message, link_url, ref_id, is_read, created_at) VALUES
(5, 'RESERVATION', '예약이 확정되었습니다', '살루 헤어 강남점 · 전체 염색', '/common/reservation?category=1', 3, 0, NOW() - INTERVAL 1 DAY),
(5, 'COUPON',      '쿠폰이 발급되었습니다', '여름맞이 20% 할인 쿠폰이 도착했습니다', '/common/coupons', 1, 0, NOW() - INTERVAL 2 DAY),
(5, 'CHAT',        '새 메시지가 도착했습니다', '살루 헤어 강남점: 3시간 정도 소요됩니다', '/common/chat?chatId=1', 1, 1, NOW() - INTERVAL 2 HOUR),
(5, 'NOTICE',      '매장 새 공지사항', '살루 헤어 강남점 · 신규 클리닉 오픈', '/common/salonmap', 2, 0, NOW() - INTERVAL 6 HOUR);


-- ============================================================
--  적재 결과 요약 — 실행하면 그대로 화면에 찍힌다.
--  매장 3(준비중·필수정보 미입력)만 시술/디자이너/영업시간이 0 이어야 정상이다.
-- ============================================================
SELECT s.salon_id                                  AS id,
       s.salon_name                                AS 매장,
       s.activation_status                         AS 상태,
       (SELECT COUNT(*) FROM Services            x WHERE x.salon_id = s.salon_id) AS 시술,
       (SELECT COUNT(*) FROM Stylists            x WHERE x.salon_id = s.salon_id) AS 디자이너,
       (SELECT COUNT(*) FROM Salon_Operating_Hours x WHERE x.salon_id = s.salon_id) AS 영업요일,
       (SELECT COUNT(*) FROM SalonNotices        x WHERE x.salon_id = s.salon_id) AS 공지,
       (SELECT COUNT(*) FROM Reservations        x WHERE x.salon_id = s.salon_id) AS 예약,
       (SELECT COUNT(*) FROM Reviews             x WHERE x.salon_id = s.salon_id) AS 리뷰,
       s.average_rating                            AS 평점
FROM Salons s
ORDER BY s.salon_id;


-- ============================================================
--  관리자 통계 카드 — 화면에 그대로 찍히는 숫자
--  "이번 달 신규" 가 전체와 같으면 created_at 흩기가 안 먹은 것이다.
-- ============================================================
SELECT '매장 · 운영중'      AS 카드,
       (SELECT COUNT(*) FROM Salons WHERE closed_at IS NULL AND activation_status = 'active') AS 값
UNION ALL SELECT '매장 · 이번 달 신규 등록',
       (SELECT COUNT(*) FROM Salons WHERE closed_at IS NULL
          AND created_at >= DATE_FORMAT(NOW(), '%Y-%m-01'))
UNION ALL SELECT '  └ 그중 준비중(운영중 카드에는 안 잡힘)',
       (SELECT COUNT(*) FROM Salons WHERE closed_at IS NULL
          AND created_at >= DATE_FORMAT(NOW(), '%Y-%m-01') AND activation_status = 'preparing')
UNION ALL SELECT '매장 · 활성 예약',
       (SELECT COUNT(*) FROM Reservations WHERE status IN ('pending', 'confirmed'))
UNION ALL SELECT '회원 · 전체(미탈퇴)',
       (SELECT COUNT(*) FROM Users WHERE deleted_at IS NULL)
UNION ALL SELECT '회원 · 이번 달 신규',
       (SELECT COUNT(*) FROM Users WHERE deleted_at IS NULL
          AND created_at >= DATE_FORMAT(NOW(), '%Y-%m-01'))
UNION ALL SELECT '가입일 이후 예약 위반(0이어야 정상)',
       (SELECT COUNT(*) FROM Reservations r JOIN Users u ON u.user_id = r.user_id
         WHERE u.created_at > r.reservation_time)
UNION ALL SELECT '매장 등록일 이후 예약 위반(0이어야 정상)',
       (SELECT COUNT(*) FROM Reservations r JOIN Salons s ON s.salon_id = r.salon_id
         WHERE s.created_at > r.reservation_time);


-- ============================================================
--  페이지네이션 — 목록 화면들이 5페이지를 넘는지 (전부 size=10 고정)
-- ============================================================
SELECT '관리자 매장관리 (/admin/salons)'      AS 화면,
       COUNT(*)                                AS 건수,
       CEIL(COUNT(*) / 10)                     AS 페이지
FROM Salons
UNION ALL SELECT '관리자 회원관리 (/admin/members)',
       (SELECT COUNT(*) FROM Users WHERE deleted_at IS NULL),
       CEIL((SELECT COUNT(*) FROM Users WHERE deleted_at IS NULL) / 10)
UNION ALL SELECT '커뮤니티 목록 (/common/community)',
       (SELECT COUNT(*) FROM Posts WHERE status = 'visible'),
       CEIL((SELECT COUNT(*) FROM Posts WHERE status = 'visible') / 10)
UNION ALL SELECT '점주 예약목록 · 강남점(1)',
       (SELECT COUNT(*) FROM Reservations WHERE salon_id = 1),
       CEIL((SELECT COUNT(*) FROM Reservations WHERE salon_id = 1) / 10)
UNION ALL SELECT '점주 예약목록 · 홍대점(2)',
       (SELECT COUNT(*) FROM Reservations WHERE salon_id = 2),
       CEIL((SELECT COUNT(*) FROM Reservations WHERE salon_id = 2) / 10)
UNION ALL SELECT '(참고) 예약 전체',
       (SELECT COUNT(*) FROM Reservations), NULL
UNION ALL SELECT '(참고) 이미지 없는 매장 — 25번만 정상',
       (SELECT COUNT(*) FROM Salons WHERE image_url IS NULL), NULL;


-- ============================================================
--  점주 온보딩 큐 — 관리자 "심사 대기"(2차 승인) 화면에 뜨는 매장과 체크리스트 진행도.
--  25번이 0/4 로 나와야 온보딩을 처음부터 시연할 수 있다.
-- ============================================================
SELECT s.salon_id                                   AS id,
       s.salon_name                                 AS 매장,
       u.user_name                                  AS 점주,
       r.status                                     AS 승격요청,
       (CASE WHEN s.address IS NULL OR TRIM(s.address) = '' THEN 0 ELSE 1 END)
       + (SELECT COUNT(DISTINCT 1) FROM Salon_Operating_Hours x WHERE x.salon_id = s.salon_id)
       + (SELECT COUNT(DISTINCT 1) FROM Services            x WHERE x.salon_id = s.salon_id)
       + (SELECT COUNT(DISTINCT 1) FROM Stylists            x WHERE x.salon_id = s.salon_id)
                                                    AS 필수정보
FROM Salons s
JOIN Users u ON u.user_id = s.owner_id
LEFT JOIN OwnerRequests r ON r.user_id = s.owner_id AND r.salon_name = s.salon_name
WHERE s.activation_status = 'preparing'
ORDER BY s.salon_id;


-- ============================================================
--  커뮤니티 적재 결과 — 신고 시연 전제조건을 그대로 확인한다.
--  "report_count 불일치" 가 0 이 아니면 Posts.report_count 와 post_reports 행 수가
--  어긋난 것이다. 그 상태로는 신고를 한 번 더 했을 때 블라인드 시점이 어긋난다.
-- ============================================================
SELECT '게시글 전체'                k, COUNT(*) v FROM Posts
UNION ALL SELECT '  ├ 노출(visible)',   (SELECT COUNT(*) FROM Posts WHERE status = 'visible')
UNION ALL SELECT '  └ 블라인드(관리자 신고 큐)', (SELECT COUNT(*) FROM Posts WHERE status = 'blinded')
UNION ALL SELECT '임계값 직전(신고 4건·visible)', (SELECT COUNT(*) FROM Posts WHERE status = 'visible' AND report_count = 4)
UNION ALL SELECT 'report_count 불일치',  (SELECT COUNT(*) FROM Posts p
                                          WHERE p.report_count <>
                                                (SELECT COUNT(*) FROM post_reports r WHERE r.post_id = p.post_id))
UNION ALL SELECT '자기 글 신고(있으면 안 됨)', (SELECT COUNT(*) FROM post_reports r
                                          JOIN Posts p ON p.post_id = r.post_id WHERE p.user_id = r.user_id)
UNION ALL SELECT '댓글 전체',            (SELECT COUNT(*) FROM Comments)
UNION ALL SELECT '신고된 댓글(고유 댓글 수)', (SELECT COUNT(DISTINCT comment_id) FROM comment_reports)
UNION ALL SELECT '19번이 낸 신고(0 이어야 시연 가능)',
                                         (SELECT COUNT(*) FROM post_reports WHERE user_id = 19)
UNION ALL SELECT '19번 · 내가 쓴 글',    (SELECT COUNT(*) FROM Posts WHERE user_id = 19)
UNION ALL SELECT '19번 · 내가 쓴 댓글',  (SELECT COUNT(*) FROM Comments WHERE user_id = 19)
UNION ALL SELECT '리뷰 작성 가능 예약(지난 confirmed·리뷰없음)',
                                         (SELECT COUNT(*) FROM Reservations r
                                          LEFT JOIN Reviews rv ON rv.reservation_id = r.reservation_id
                                          WHERE r.status = 'confirmed' AND r.reservation_time < NOW()
                                            AND rv.review_id IS NULL)
UNION ALL SELECT '  ├ 그중 5번(user1·최손님) 것',
                                         (SELECT COUNT(*) FROM Reservations r
                                          LEFT JOIN Reviews rv ON rv.reservation_id = r.reservation_id
                                          WHERE r.status = 'confirmed' AND r.reservation_time < NOW()
                                            AND rv.review_id IS NULL AND r.user_id = 5)
UNION ALL SELECT '  └ 그중 19번(kyumi1003) 것',
                                         (SELECT COUNT(*) FROM Reservations r
                                          LEFT JOIN Reviews rv ON rv.reservation_id = r.reservation_id
                                          WHERE r.status = 'confirmed' AND r.reservation_time < NOW()
                                            AND rv.review_id IS NULL AND r.user_id = 19)
UNION ALL SELECT '19번 · 내 글에 달린 댓글', (SELECT COUNT(*) FROM Comments c JOIN Posts p ON p.post_id = c.post_id
                                          WHERE p.user_id = 19 AND c.user_id <> 19);

-- ============================================================
--  예약현황판 시연 — 강남점 오늘/내일/모레에 고정 슬롯을 깔아 둔다
-- ============================================================
--  박원장(1번)은 오늘부터 3일간 조기 마감으로 둔다. 현황판에서 오후 슬롯이
--  닫히는 모습을 보여주기 위한 것이다.
UPDATE Stylist_Schedules
   SET end_time = '14:30:00'
 WHERE stylist_id = 1
   AND date BETWEEN CURDATE() AND CURDATE() + INTERVAL 2 DAY;

--  reservation_id 를 적지 않는다. 위 배경 예약 생성기가 이미 800건 넘게 만들어서
--  292~296 같은 번호는 벌써 다른 매장 예약이 쓰고 있다 (중복키로 INSERT 가 죽는다).
--  번호가 필요하면 아래 Payments 처럼 "그 예약을 찾아서" 붙이는 편이 안전하다.
INSERT INTO Reservations
    (user_id, salon_id, stylist_id, service_id, reservation_time, status, reject_reason, cancel_type) VALUES
-- 오늘
(6, 1, 2, 3, CURDATE() + INTERVAL 11 HOUR, 'confirmed', NULL, NULL),
(5, 1, 1, 4, CURDATE() + INTERVAL 15 HOUR, 'confirmed', NULL, NULL),
-- 내일
(5, 1, 2, 3, CURDATE() + INTERVAL 1 DAY + INTERVAL 11 HOUR, 'confirmed', NULL, NULL),
(6, 1, 1, 4, CURDATE() + INTERVAL 1 DAY + INTERVAL 15 HOUR, 'confirmed', NULL, NULL),
-- 모레: 예약 3번은 기존 "환불 없는 거절" 모달 시연 대상이라 그대로 두고, 여기에 한 건 더 깐다
(6, 1, 2, 3, CURDATE() + INTERVAL 2 DAY + INTERVAL 11 HOUR, 'confirmed', NULL, NULL);

--  위 5건의 결제. Payments 는 예약과 1:1 이라 없으면 예약 상세에서 결제 정보가 빈다.
--  방금 넣은 건만 고르려고 "결제가 아직 없는 강남점 미래 확정 예약" 으로 찾는다.
INSERT INTO Payments
    (reservation_id, user_id, amount, original_amount, coupon_discount, point_used,
     user_coupon_id, pg_provider, payment_method, payment_status, transaction_id, paid_at)
SELECT r.reservation_id, r.user_id, sv.price, sv.price, 0, 0,
       NULL, 'KAKAOPAY', '카카오페이', 'completed',
       CONCAT('DEMO-TID-', LPAD(r.reservation_id, 6, '0')), NOW()
FROM Reservations r
JOIN Services sv ON sv.service_id = r.service_id
LEFT JOIN Payments p ON p.reservation_id = r.reservation_id
WHERE r.salon_id = 1
  AND r.status = 'confirmed'
  AND r.reservation_time >= CURDATE()
  AND p.payment_id IS NULL;
