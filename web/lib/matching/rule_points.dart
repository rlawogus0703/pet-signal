import '../models/score_breakdown.dart';
import 'normalizer.dart';
import 'text_similarity.dart';


class RulePoints {
  static const points = <String, int>{'breed': 30, 'color': 20, 'distance': 20, 'date': 15, 'features': 15};
  static const labels = <String, String>{'breed': '품종', 'color': '색상', 'distance': '거리', 'date': '날짜', 'features': '특징'};
  static const maxPoints = 100;

  static const colorLabels = <String, String>{
    'white': '흰색',
    'cream': '크림색',
    'yellow': '노란색',
    'brown': '갈색',
    'black': '검은색',
    'gray': '회색',
    'tricolor': '삼색',
    'spotted': '얼룩',
  };

  static const _sido = <String, String>{
    '서울특별시': '서울', '서울시': '서울', '서울': '서울',
    '부산광역시': '부산', '부산시': '부산', '부산': '부산',
    '대구광역시': '대구', '대구시': '대구', '대구': '대구',
    '인천광역시': '인천', '인천시': '인천', '인천': '인천',
    '광주광역시': '광주', '광주': '광주',
    '대전광역시': '대전', '대전시': '대전', '대전': '대전',
    '울산광역시': '울산', '울산시': '울산', '울산': '울산',
    '세종특별자치시': '세종', '세종시': '세종', '세종': '세종',
    '경기도': '경기', '경기': '경기',
    '강원도': '강원', '강원특별자치도': '강원', '강원': '강원',
    '충청북도': '충북', '충북': '충북',
    '충청남도': '충남', '충남': '충남',
    '전라북도': '전북', '전북특별자치도': '전북', '전북': '전북',
    '전라남도': '전남', '전남': '전남',
    '경상북도': '경북', '경북': '경북',
    '경상남도': '경남', '경남': '경남',
    '제주특별자치도': '제주', '제주도': '제주', '제주': '제주',
  };
  static final _sigungu = RegExp(r'^[가-힣]+(시|군|구)$');

  static final _sidoLike = RegExp(r'^[가-힣]{2,}(특별시|광역시|특별자치시|특별자치도|통합특별시|도)$');


  static const genericFeatureWords = <String>{
    '많음', '많아요', '많고', '많은', '적음', '조금', '약간', '매우', '아주', '편임', '편이에요', '정도',
    '상태', '보통', '양호', '있어요', '없어요', '같아요', '보이는', '추정됨',
  };


  static String? regionKey(String? text) {
    final tokens = (text ?? '').replaceAll(',', ' ').split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return null;
    final sido = _sido[tokens[0]] ?? (_sidoLike.hasMatch(tokens[0]) ? tokens[0] : null);
    if (sido == null) return null;
    for (final t in tokens.skip(1).take(2)) {
      if (_sigungu.hasMatch(t)) return '$sido $t';
    }
    return sido == '세종' ? sido : null;
  }

  static RuleItem _item(String key, int pts, String reason) {
    final mx = points[key]!;
    return RuleItem(key: key, label: labels[key]!, points: pts.clamp(0, mx), max: mx, reason: reason);
  }

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String km(double v) => v < 1 ? '1km 이내' : (v < 10 ? '약 ${v.toStringAsFixed(1)}km' : '약 ${v.round()}km');

  static int distancePoints(double km) {
    if (km <= 3) return 20;
    if (km <= 10) return 16;
    if (km <= 20) return 12;
    if (km <= 40) return 7;
    if (km <= 80) return 3;
    return 0;
  }

  static int datePoints(int dd) {
    if (dd < 0) return 0;
    if (dd <= 3) return 15;
    if (dd <= 7) return 12;
    if (dd <= 14) return 9;
    if (dd <= 30) return 6;
    if (dd <= 60) return 3;
    return 0;
  }

  static String grade(int total) {
    if (total >= 80) return '매우 높음';
    if (total >= 60) return '높음';
    if (total >= 40) return '보통';
    return '낮음';
  }

  static String summary(List<RuleItem> items) {
    final same = <String>[];
    final rest = <String>[];
    for (final it in items) {
      if (it.points <= 0) continue;
      switch (it.key) {
        case 'breed':
          if (it.points >= it.max) same.add('품종');
        case 'color':
          if (it.points >= 16) same.add('색상');
        case 'distance':
          if (it.points >= 12) {
            final i = it.reason.indexOf(' · ');
            rest.add(i < 0 ? it.reason : it.reason.substring(0, i));
          }
        case 'date':
          if (it.points >= 9) {
            final i = it.reason.indexOf(' (');
            rest.add(i < 0 ? it.reason : it.reason.substring(0, i));
          }
        case 'features':
          final words = it.reason.replaceFirst('공통 특징 단어: ', '').split(', ').take(2).toList();
          rest.add("특징 '${words.join("', '")}'");
      }
    }
    final String text;
    if (same.isNotEmpty && rest.isNotEmpty) {
      text = '${same.join('·')}이 같고 ${rest.join(', ')}.';
    } else if (same.isNotEmpty) {
      text = '${same.join('·')}이 같아요.';
    } else if (rest.isNotEmpty) {
      text = '${rest.join(', ')}.';
    } else {
      text = '겹치는 정보가 적어요. 사진과 공고 내용을 직접 확인해 주세요.';
    }
    for (final it in items) {
      final m = RegExp(r'^실종일보다 (\d+)일 먼저').firstMatch(it.reason);
      if (it.key == 'date' && m != null && int.parse(m.group(1)!) > 1) {
        return '$text 다만 실종일보다 먼저 접수된 공고라 순위를 뒤로 내렸어요.';
      }
    }
    return text;
  }

  static List<RuleItem> compute({
    required String dogBreed,
    required String dogColor,
    required String dogFeatures,
    required DateTime? dogDate,
    required String? dogRegion,
    required String noticeBreed,
    required String noticeColor,
    required String noticeFeatures,
    required DateTime? noticeDate,
    required String? noticeRegion,
    double? distKm,
  }) {
    final items = <RuleItem>[];
    String dash(String s) => s.trim().isEmpty ? '-' : s.trim();

    final nbA = Normalizer.normBreed(dogBreed), nbB = Normalizer.normBreed(noticeBreed);
    final shownBreed = (noticeBreed.trim().isNotEmpty ? noticeBreed : dogBreed).trim();
    if (nbA.isNotEmpty && nbA == nbB) {
      items.add(_item('breed', 30, '일치 ($shownBreed)'));
    } else if (nbA.isNotEmpty && nbB.isNotEmpty && (nbA == 'mix' || nbB == 'mix')) {
      items.add(_item('breed', 12, '믹스견이라 일부 반영 (${dash(dogBreed)} / ${dash(noticeBreed)})'));
    } else {
      items.add(_item('breed', 0, '다름 (${dash(dogBreed)} / ${dash(noticeBreed)})'));
    }

    final ca = Normalizer.colorSet(dogColor), cb = Normalizer.colorSet(noticeColor);
    final common = [for (final c in ca) if (cb.contains(c)) c];
    String lab(Iterable<String> cs) => cs.map((c) => colorLabels[c] ?? c).join(', ');
    if (ca.isEmpty || cb.isEmpty) {
      final ta = dogColor.trim(), tb = noticeColor.trim();
      items.add(ta.isNotEmpty && ta == tb
          ? _item('color', 20, '같은 색: $ta')
          : _item('color', 0, '공통 색상 없음 (${dash(ta)} / ${dash(tb)})'));
    } else if (common.isNotEmpty && ca.toSet().length == cb.toSet().length && ca.toSet().containsAll(cb)) {
      items.add(_item('color', 20, '같은 색: ${lab(common)}'));
    } else if (common.isNotEmpty) {
      items.add(_item('color', 16, '일부 같은 색: ${lab(common)}'));
    } else {
      (String, String)? near;
      for (final x in ca) {
        for (final y in cb) {
          if (near == null && (Normalizer.colorNeighbors[x]?.contains(y) ?? false)) near = (x, y);
        }
      }
      items.add(near != null
          ? _item('color', 10, '비슷한 색 (${colorLabels[near.$1] ?? near.$1} / ${colorLabels[near.$2] ?? near.$2})')
          : _item('color', 0, '공통 색상 없음 (${dogColor.trim()} / ${noticeColor.trim()})'));
    }

    if (distKm != null) {
      final where = noticeRegion != null ? ' · $noticeRegion' : '';
      items.add(_item('distance', distancePoints(distKm), '실종 위치에서 ${km(distKm)}$where'));
    } else if (dogRegion != null && noticeRegion != null && dogRegion == noticeRegion) {
      items.add(_item('distance', 14, '같은 시군구 ($dogRegion) · 좌표 없음'));
    } else {
      items.add(_item('distance', 0, '거리 계산 불가 (${dogRegion ?? '-'} / ${noticeRegion ?? '-'})'));
    }

    if (noticeDate == null || dogDate == null) {
      items.add(_item('date', 0, '구조 접수일 정보 없음'));
    } else {
      final nd = DateTime(noticeDate.year, noticeDate.month, noticeDate.day);
      final ld = DateTime(dogDate.year, dogDate.month, dogDate.day);
      final dd = nd.difference(ld).inDays;
      if (dd < 0) {
        items.add(_item('date', 0, '실종일보다 ${-dd}일 먼저 접수 (${_ymd(nd)})'));
      } else {
        final when = dd == 0 ? '실종 당일 접수' : '실종 $dd일 뒤 접수';
        items.add(_item('date', datePoints(dd), '$when (${_ymd(nd)})'));
      }
    }

    final words = [
      for (final w in TextSimilarity.keywordMatches(dogFeatures, noticeFeatures))
        if (!genericFeatureWords.contains(w)) w
    ];
    items.add(words.isNotEmpty
        ? _item('features', words.length >= 2 ? 15 : 9, '공통 특징 단어: ${words.take(5).join(', ')}')
        : _item('features', 0, '공통 특징 단어 없음'));
    return items;
  }

  static int total(List<RuleItem> items) => items.fold(0, (s, i) => s + i.points);
}
