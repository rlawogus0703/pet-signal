from __future__ import annotations

import re
from dataclasses import dataclass, field
from datetime import date

from app.ai.text_similarity import keyword_matches
from app.services.normalizer import COLOR_NEIGHBORS, color_set, norm_breed

RULE_POINTS: dict[str, int] = {"breed": 30, "color": 20, "distance": 20, "date": 15, "features": 15}
RULE_LABELS: dict[str, str] = {"breed": "품종", "color": "색상", "distance": "거리", "date": "날짜", "features": "특징"}
MAX_POINTS = sum(RULE_POINTS.values())
RULE_VERSION = 4

CAPTION = "품종·색상·거리·날짜·특징을 비교해 매긴 일치도예요. 같은 아이일 확률은 아니에요."
NOTE = (
    "거리는 실종 위치와 공고 발견 지역(시군구 중심 좌표)의 직선거리라 실제와 몇 km 다를 수 있어요. "
    "사진은 아직 점수에 넣지 않으니 사진은 직접 비교해 주세요. 구조 접수일은 실제 발견일과 다를 수 있어요."
)
PHOTO_NOTE = "사진은 점수에 넣지 않아요 · 직접 비교해 주세요"

COLOR_LABELS = {
    "white": "흰색",
    "cream": "크림색",
    "yellow": "노란색",
    "brown": "갈색",
    "black": "검은색",
    "gray": "회색",
    "tricolor": "삼색",
    "spotted": "얼룩",
}

SIDO_SHORT = {
    "서울특별시": "서울", "서울시": "서울", "서울": "서울",
    "부산광역시": "부산", "부산시": "부산", "부산": "부산",
    "대구광역시": "대구", "대구시": "대구", "대구": "대구",
    "인천광역시": "인천", "인천시": "인천", "인천": "인천",
    "광주광역시": "광주", "광주": "광주",
    "대전광역시": "대전", "대전시": "대전", "대전": "대전",
    "울산광역시": "울산", "울산시": "울산", "울산": "울산",
    "세종특별자치시": "세종", "세종시": "세종", "세종": "세종",
    "경기도": "경기", "경기": "경기",
    "강원도": "강원", "강원특별자치도": "강원", "강원": "강원",
    "충청북도": "충북", "충북": "충북",
    "충청남도": "충남", "충남": "충남",
    "전라북도": "전북", "전북특별자치도": "전북", "전북": "전북",
    "전라남도": "전남", "전남": "전남",
    "경상북도": "경북", "경북": "경북",
    "경상남도": "경남", "경남": "경남",
    "제주특별자치도": "제주", "제주도": "제주", "제주": "제주",
}
_SIGUNGU = re.compile(r"^[가-힣]+(시|군|구)$")
_SIDO_LIKE = re.compile(r"^[가-힣]{2,}(특별시|광역시|특별자치시|특별자치도|통합특별시|도)$")

GENERIC_FEATURE_WORDS = {
    "많음", "많아요", "많고", "많은", "적음", "조금", "약간", "매우", "아주", "편임", "편이에요", "정도",
    "상태", "보통", "양호", "있어요", "없어요", "같아요", "보이는", "추정됨",
}


def region_key(text: str | None) -> str | None:
    tokens = (text or "").replace(",", " ").split()
    if not tokens:
        return None
    sido = SIDO_SHORT.get(tokens[0])
    if not sido and _SIDO_LIKE.match(tokens[0]):
        sido = tokens[0]
    if not sido:
        return None
    for t in tokens[1:3]:
        if _SIGUNGU.match(t):
            return f"{sido} {t}"
    return sido if sido == "세종" else None


def notice_region(org_nm: str | None, found_address: str | None) -> str | None:
    return region_key(org_nm) or region_key(found_address)


@dataclass
class RuleItem:
    key: str
    label: str
    points: int
    max: int
    reason: str

    def as_dict(self) -> dict:
        return {"key": self.key, "label": self.label, "points": self.points, "max": self.max, "reason": self.reason}


@dataclass
class RulePoints:
    total: int
    items: list[RuleItem] = field(default_factory=list)
    max: int = MAX_POINTS
    summary: str = ""
    grade: str = ""
    before_lost: bool = False

    def item(self, key: str) -> RuleItem:
        return next(i for i in self.items if i.key == key)

    def fraction(self, key: str) -> float:
        it = self.item(key)
        return it.points / it.max if it.max else 0.0

    def as_dict(self) -> dict:
        return {
            "version": RULE_VERSION,
            "total": self.total,
            "max": self.max,
            "items": [i.as_dict() for i in self.items],
            "summary": self.summary,
            "grade": self.grade,
            "photo": PHOTO_NOTE,
            "before_lost": self.before_lost,
        }


def _item(key: str, points: int, reason: str) -> RuleItem:
    mx = RULE_POINTS[key]
    return RuleItem(key=key, label=RULE_LABELS[key], points=max(0, min(mx, int(points))), max=mx, reason=reason)


def _km(km: float) -> str:
    if km < 1:
        return "1km 이내"
    return f"약 {km:.1f}km" if km < 10 else f"약 {km:.0f}km"


def distance_points(km: float) -> int:
    if km <= 3:
        return 20
    if km <= 10:
        return 16
    if km <= 20:
        return 12
    if km <= 40:
        return 7
    if km <= 80:
        return 3
    return 0


def date_points(day_diff: int) -> int:
    if day_diff < 0:
        return 0
    if day_diff <= 3:
        return 15
    if day_diff <= 7:
        return 12
    if day_diff <= 14:
        return 9
    if day_diff <= 30:
        return 6
    if day_diff <= 60:
        return 3
    return 0


def grade(total: int) -> str:
    if total >= 80:
        return "매우 높음"
    if total >= 60:
        return "높음"
    if total >= 40:
        return "보통"
    return "낮음"


def compute_rule_points(
    *,
    dog_breed: str,
    dog_color: str,
    dog_features: str,
    dog_date: date | None,
    dog_region: str | None,
    notice_breed: str,
    notice_color: str,
    notice_features: str,
    notice_date: date | None,
    notice_region: str | None,
    dist_km: float | None = None,
) -> RulePoints:
    items: list[RuleItem] = []
    summary: list[str] = []

    nb_dog, nb_notice = norm_breed(dog_breed), norm_breed(notice_breed)
    if nb_dog and nb_dog == nb_notice:
        items.append(_item("breed", 30, f"일치 ({(notice_breed or dog_breed).strip()})"))
        summary.append("품종")
    elif nb_dog and nb_notice and "mix" in (nb_dog, nb_notice):
        items.append(_item("breed", 12, f"믹스견이라 일부 반영 ({(dog_breed or '-').strip()} / {(notice_breed or '-').strip()})"))
    else:
        items.append(_item("breed", 0, f"다름 ({(dog_breed or '-').strip()} / {(notice_breed or '-').strip()})"))

    ca, cb = color_set(dog_color), color_set(notice_color)
    common = [c for c in ca if c in cb]
    if not ca or not cb:
        ta, tb = (dog_color or "").strip(), (notice_color or "").strip()
        if ta and ta == tb:
            items.append(_item("color", 20, f"같은 색: {ta}"))
            summary.append("색상")
        else:
            items.append(_item("color", 0, f"공통 색상 없음 ({ta or '-'} / {tb or '-'})"))
    elif common and set(ca) == set(cb):
        items.append(_item("color", 20, "같은 색: " + ", ".join(COLOR_LABELS.get(c, c) for c in common)))
        summary.append("색상")
    elif common:
        items.append(_item("color", 16, "일부 같은 색: " + ", ".join(COLOR_LABELS.get(c, c) for c in common)))
        summary.append("색상")
    else:
        near = [(x, y) for x in ca for y in cb if y in COLOR_NEIGHBORS.get(x, set())]
        if near:
            x, y = near[0]
            items.append(_item("color", 10, f"비슷한 색 ({COLOR_LABELS.get(x, x)} / {COLOR_LABELS.get(y, y)})"))
        else:
            items.append(_item("color", 0, f"공통 색상 없음 ({dog_color.strip()} / {notice_color.strip()})"))

    if dist_km is not None:
        pts = distance_points(dist_km)
        where = f" · {notice_region}" if notice_region else ""
        items.append(_item("distance", pts, f"실종 위치에서 {_km(dist_km)}{where}"))
        if pts >= 12:
            summary.append(f"실종 위치에서 {_km(dist_km)}")
    elif dog_region and notice_region and dog_region == notice_region:
        items.append(_item("distance", 14, f"같은 시군구 ({dog_region}) · 좌표 없음"))
        summary.append("같은 시군구")
    else:
        items.append(_item("distance", 0, f"거리 계산 불가 ({dog_region or '-'} / {notice_region or '-'})"))

    before_lost = False
    if notice_date is None or dog_date is None:
        items.append(_item("date", 0, "구조 접수일 정보 없음"))
    else:
        dd = (notice_date - dog_date).days
        before_lost = dd < -1
        if dd < 0:
            items.append(_item("date", 0, f"실종일보다 {-dd}일 먼저 접수 ({notice_date.isoformat()})"))
        else:
            pts = date_points(dd)
            when = "실종 당일 접수" if dd == 0 else f"실종 {dd}일 뒤 접수"
            items.append(_item("date", pts, f"{when} ({notice_date.isoformat()})"))
            if pts >= 9:
                summary.append(when)

    words = [w for w in keyword_matches(dog_features or "", notice_features or "") if w not in GENERIC_FEATURE_WORDS]
    if words:
        pts = 15 if len(words) >= 2 else 9
        items.append(_item("features", pts, "공통 특징 단어: " + ", ".join(words[:5])))
        summary.append("특징 '" + "', '".join(words[:2]) + "'")
    else:
        items.append(_item("features", 0, "공통 특징 단어 없음"))

    total = sum(i.points for i in items)
    text = _summary(summary)
    if before_lost:
        text += " 다만 실종일보다 먼저 접수된 공고라 순위를 뒤로 내렸어요."
    return RulePoints(total=total, items=items, summary=text, grade=grade(total), before_lost=before_lost)


def _summary(parts: list[str]) -> str:
    same = [p for p in parts if p in ("품종", "색상")]
    rest = [p for p in parts if p not in ("품종", "색상")]
    if same and rest:
        return "·".join(same) + "이 같고 " + ", ".join(rest) + "."
    if same:
        return "·".join(same) + "이 같아요."
    if rest:
        return ", ".join(rest) + "."
    return "겹치는 정보가 적어요. 사진과 공고 내용을 직접 확인해 주세요."
