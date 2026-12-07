#!/usr/bin/env python3
"""매장 이미지(SVG) 생성기.

매장 카드 이미지에는 매장명이 글자로 박혀 있다. 그래서 salon1.svg 를 여러 매장이
돌려 쓰면 "클래식 바버샵 강남" 카드에 "살루 헤어 강남점" 이라고 적힌 그림이 뜬다.
매장 하나에 파일 하나(salon{id}.svg)를 두고, 이름은 DB 에서 읽어 박는다.

실행:
    python sql/tools/gen_salon_images.py

시드(sql/seed_demo.sql)를 돌린 뒤에 실행할 것 — DB 의 salon_name 을 읽어 만든다.
매장명을 바꿨거나 매장을 추가했으면 다시 돌리면 된다.
seed_demo.sql 끝에서 image_url 을 '/resources/images/salon{id}.svg' 로 맞춰두므로,
파일명 규칙을 바꾸려면 양쪽을 같이 고쳐야 한다.

DB 접속 정보는 src/main/resources/properties/db.properties 에서 읽는다
(팀이 공유하는 개발 DB 계정이라 저장소에 함께 들어 있다).
"""

import os
import re
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(ROOT, "src", "main", "webapp", "resources", "images")
DB_PROPS = os.path.join(ROOT, "src", "main", "resources", "properties", "db.properties")

# 매장 성격별 배경색. 이름과 소개글에서 아래 키워드를 앞에서부터 찾아 처음 걸리는 색을 쓴다.
THEMES = [
    (("바버", "남성", "그루밍", "스포츠컷", "클리퍼"), "#334155"),  # 남성 전문 — 슬레이트
    (("컬러", "염색", "탈색", "애쉬", "옴브레", "브릿지"), "#7c3aed"),  # 컬러 — 보라
    (("펌", "매직", "웨이브", "셋팅"), "#b45309"),                      # 펌 — 앰버
    (("클리닉", "두피", "스칼프", "케어", "탈모", "트리트먼트"), "#0d9488"),  # 케어 — 틸
    (("웨딩", "행사", "세트", "업스타일"), "#be123c"),                  # 세트 — 로즈
]
DEFAULT_COLOR = "#4f46e5"

# 1~4 번은 기존 파일 색을 그대로 유지한다 — 시연 화면 캡처와 색이 달라지지 않게.
COLOR_OVERRIDES = {1: "#4f46e5", 2: "#0d9488", 3: "#64748b", 4: "#b45309"}

TEMPLATE = (
    '<svg xmlns="http://www.w3.org/2000/svg" width="600" height="400" viewBox="0 0 600 400">'
    '<rect width="600" height="400" fill="{color}"/>'
    '<circle cx="300" cy="165" r="58" fill="#ffffff33"/>'
    '<text x="300" y="182" text-anchor="middle" '
    'font-family="Malgun Gothic,sans-serif" font-size="48" fill="#fff">✂</text>'
    '<text x="300" y="282" text-anchor="middle" '
    'font-family="Malgun Gothic,sans-serif" font-size="{size}" font-weight="700" '
    'fill="#fff">{name}</text>'
    "</svg>"
)


def read_db_props():
    props = {}
    with open(DB_PROPS, encoding="utf-8") as fp:
        for line in fp:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            props[key.strip()] = value.strip()
    url = props["db.url"]                      # jdbc:mysql://host:port/dbname?params
    match = re.search(r"//([^:/]+):(\d+)/([^?]+)", url)
    if not match:
        raise SystemExit("db.url 을 해석하지 못했습니다: " + url)
    return {
        "host": match.group(1),
        "port": int(match.group(2)),
        "database": match.group(3),
        "user": props["db.username"],
        "password": props["db.password"],
    }


def pick_color(salon_id, name, description):
    if salon_id in COLOR_OVERRIDES:
        return COLOR_OVERRIDES[salon_id]
    haystack = (name or "") + " " + (description or "")
    for keywords, color in THEMES:
        if any(keyword in haystack for keyword in keywords):
            return color
    return DEFAULT_COLOR


def font_size(name):
    # 600px 폭을 넘기면 글자가 잘린다. 긴 이름만 줄인다.
    length = len(name)
    if length <= 11:
        return 32
    if length <= 14:
        return 27
    return 22


def fetch_salons():
    try:
        import pymysql
    except ImportError:
        raise SystemExit(
            "pymysql 이 필요합니다.  pip install pymysql  로 설치한 뒤 다시 실행하세요."
        )
    config = read_db_props()
    conn = pymysql.connect(charset="utf8mb4", **config)
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT salon_id, salon_name, description FROM Salons ORDER BY salon_id"
            )
            return cur.fetchall()
    finally:
        conn.close()


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    salons = fetch_salons()
    if not salons:
        raise SystemExit("Salons 가 비어 있습니다. 먼저 sql/seed_demo.sql 을 실행하세요.")

    written = 0
    for salon_id, name, description in salons:
        name = (name or "").strip()
        if not name:
            continue
        svg = TEMPLATE.format(
            color=pick_color(salon_id, name, description),
            size=font_size(name),
            name=escape(name),
        )
        path = os.path.join(OUT_DIR, "salon{}.svg".format(salon_id))
        with open(path, "w", encoding="utf-8", newline="") as fp:
            fp.write(svg)
        written += 1

    print("{}개 매장 이미지를 만들었습니다 -> {}".format(written, OUT_DIR))


if __name__ == "__main__":
    sys.exit(main())
