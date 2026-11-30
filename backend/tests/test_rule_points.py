from datetime import date

from app.services.rule_points import MAX_POINTS, compute_rule_points, notice_region, region_key


def _pts(**kw):
    base = dict(
        dog_breed="포메라니안", dog_color="흰색", dog_features="빨간 목줄, 겁이 많음",
        dog_date=date(2026, 11, 1), dog_region="경기 오산시",
        notice_breed="포메라니안", notice_color="흰색", notice_features="온순함",
        notice_date=date(2026, 11, 4), notice_region="경기 연천군",
    )
    base.update(kw)
    return compute_rule_points(**base)


def test_app_example_graded():
    p = _pts(dist_km=62.0)
    assert MAX_POINTS == 100
    got = {i.key: (i.points, i.max, i.reason) for i in p.items}
    assert got["breed"] == (30, 30, "일치 (포메라니안)")
    assert got["color"] == (20, 20, "같은 색: 흰색")
    assert got["distance"] == (3, 20, "실종 위치에서 약 62km · 경기 연천군")
    assert got["date"] == (15, 15, "실종 3일 뒤 접수 (2026-11-04)")
    assert got["features"] == (0, 15, "공통 특징 단어 없음")
    assert p.total == 68
    assert [i.label for i in p.items] == ["품종", "색상", "거리", "날짜", "특징"]
    assert p.grade == "높음"
    assert p.summary == "품종·색상이 같고 실종 3일 뒤 접수."


def test_full_and_zero():
    full = _pts(dist_km=1.2, notice_features="목걸이 있음, 겁많음, 빨간색")
    assert full.item("features").reason.startswith("공통 특징 단어:")
    assert full.total == 100 and full.grade == "매우 높음"
    zero = _pts(notice_breed="진돗개", notice_color="검정", notice_date=date(2026, 10, 20), dist_km=300)
    assert zero.item("breed").points == 0 and zero.item("breed").reason == "다름 (포메라니안 / 진돗개)"
    assert zero.item("color").points == 0
    assert zero.item("date").points == 0 and zero.item("date").reason.startswith("실종일보다 12일 먼저")
    assert zero.total == 0 and zero.grade == "낮음"
    assert "직접 확인" in zero.summary
    assert zero.before_lost and "먼저 접수된 공고예요" in zero.summary
    assert not _pts(notice_date=date(2026, 10, 31)).before_lost


def test_partial_and_neighbor_colour():
    p = _pts(dog_color="흰색", notice_color="검정&흰색")
    assert p.item("color").points == 16 and p.item("color").reason == "일부 같은 색: 흰색"
    p = _pts(dog_color="흰색", notice_color="크림색")
    assert p.item("color").points == 10 and p.item("color").reason.startswith("비슷한 색")


def test_mix_breed_partial():
    p = _pts(notice_breed="믹스견")
    assert p.item("breed").points == 12


def test_distance_and_date_grades():
    assert [_pts(dist_km=k).item("distance").points for k in (0.5, 8, 15, 30, 70, 120)] == [20, 16, 12, 7, 3, 0]
    days = [0, 5, 10, 20, 45, 90]
    assert [_pts(notice_date=date(2026, 11, 1 + 0) if d == 0 else date.fromordinal(date(2026, 11, 1).toordinal() + d)).item("date").points for d in days] == [15, 12, 9, 6, 3, 0]


def test_same_day_counts_and_missing_info():
    assert _pts(notice_date=date(2026, 11, 1)).item("date").points == 15
    p = _pts(notice_date=None, notice_region=None)
    assert p.item("date").points == 0 and p.item("distance").points == 0
    p = _pts(notice_region="경기 오산시")
    assert p.item("distance").points == 14


def test_region_key_parsing():
    assert region_key("경기도 오산시 오산동 123") == "경기 오산시"
    assert region_key("경기도 수원시 영통구 매탄동") == "경기 수원시"
    assert region_key("서울특별시 강남구") == "서울 강남구"
    assert region_key("서울 서초구 동산로9 (양재동)") == "서울 서초구"
    assert region_key("전북특별자치도 전주시 완산구") == "전북 전주시"
    assert region_key("세종특별자치시") == "세종"
    assert region_key("상적동 96-7") is None
    assert region_key("") is None
    assert notice_region("경기도 연천군", "대신면 무촌리") == "경기 연천군"
    assert notice_region("", "경기도 성남시 상적동 96-7") == "경기 성남시"
    assert region_key("전남광주통합특별시 장흥군") == "전남광주통합특별시 장흥군"


def test_generic_feature_words_do_not_count():
    p = _pts(dog_features="소형, 겁이 많음", notice_features="경계심 많음")
    assert p.item("features").points == 0
    p = _pts(dog_features="소형, 겁이 많음", notice_features="겁이 많아요")
    assert p.item("features").points == 9 and p.item("features").reason == "공통 특징 단어: 겁이"
