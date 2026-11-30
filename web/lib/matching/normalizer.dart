class Normalizer {

  static const breedSynonyms = <String, String>{
    '말티즈': 'maltese',
    '말티스': 'maltese',
    'maltese': 'maltese',
    '토이푸들': 'poodle',
    '푸들': 'poodle',
    '포메라니안': 'pomeranian',
    '포메': 'pomeranian',
    '시츄': 'shih_tzu',
    '시추': 'shih_tzu',
    '치와와': 'chihuahua',
    '진돗개': 'jindo',
    '진도': 'jindo',
    '래브라도': 'labrador',
    '리트리버': 'retriever',
    '비글': 'beagle',
    '요크셔': 'yorkie',
    '비숑': 'bichon',
    '코기': 'corgi',
    '닥스훈트': 'dachshund',
    '시바': 'shiba',
    '코카': 'cocker',
    '프렌치불독': 'french_bulldog',
    '불독': 'bulldog',
    '슈나우저': 'schnauzer',
    '스피츠': 'spitz',
    '페키니즈': 'pekingese',
    '보더콜리': 'border_collie',
    '셰퍼드': 'shepherd',
    '세퍼드': 'shepherd',
    '허스키': 'husky',
    '사모예드': 'samoyed',
    '풍산': 'pungsan',
    '삽살': 'sapsal',
    '퍼그': 'pug',
    '핀셔': 'minpin',
    '미니핀': 'minpin',
    '파피용': 'papillon',
    '잭러셀': 'jack_russell',
    '말라뮤트': 'malamute',
    '도베르만': 'doberman',
    '브리티시숏헤어': 'british_shorthair',
    '브리티쉬숏헤어': 'british_shorthair',
    '아메리칸숏헤어': 'american_shorthair',
    '코리안숏헤어': 'korean_shorthair',
    '코리안쇼트헤어': 'korean_shorthair',
    '코숏': 'korean_shorthair',
    '한국고양이': 'korean_shorthair',
    '도메스틱': 'korean_shorthair',
    '러시안블루': 'russian_blue',
    '페르시안': 'persian',
    '스코티시폴드': 'scottish_fold',
    '스코티쉬폴드': 'scottish_fold',
    '먼치킨': 'munchkin',
    '샴': 'siamese',
    '렉돌': 'ragdoll',
    '랙돌': 'ragdoll',
    '노르웨이숲': 'norwegian_forest',
    '아비시니안': 'abyssinian',
    '벵갈': 'bengal',
    '뱅갈': 'bengal',
    '터키시앙고라': 'turkish_angora',
    '터키쉬앙고라': 'turkish_angora',
    '앙고라': 'turkish_angora',
    '메인쿤': 'maine_coon',
    '스핑크스': 'sphynx',
    '요키': 'yorkie',
    '말티푸': 'maltipoo',
    '폼피츠': 'pomspitz',
    '믹스': 'mix',
    '잡종': 'mix',
    '혼종': 'mix',
    'mix': 'mix',
  };

  static const colorSynonyms = <String, String>{
    '흰': 'white',
    '하얀': 'white',
    '화이트': 'white',
    '백색': 'white',
    '크림': 'cream',
    '아이보리': 'cream',
    '베이지': 'cream',
    '노란': 'yellow',
    '노랑': 'yellow',
    '누렁': 'yellow',
    '황': 'yellow',
    '골드': 'yellow',
    '금색': 'yellow',
    '적갈': 'brown',
    '갈': 'brown',
    '브라운': 'brown',
    '초코': 'brown',
    '밤색': 'brown',
    '레드': 'brown',
    '검': 'black',
    '흑': 'black',
    '블랙': 'black',
    '까만': 'black',
    '회': 'gray',
    '그레이': 'gray',
    '실버': 'gray',
    '삼색': 'tricolor',
    '얼룩': 'spotted',
    '점박이': 'spotted',
    '바둑': 'spotted',
    '카라멜': 'brown',
    '캬라멜': 'brown',
    '오렌지': 'yellow',
    '주황': 'yellow',
    '은색': 'gray',
    '블루': 'gray',
    '치즈': 'yellow',
    '고등어': 'gray',
    '턱시도': 'black',
  };

  static const _neighborPairs = <(String, String)>[
    ('white', 'cream'),
    ('cream', 'yellow'),
    ('yellow', 'brown'),
    ('brown', 'black'),
    ('white', 'gray'),
    ('gray', 'black'),
  ];


  static final Map<String, Set<String>> colorNeighbors = () {
    final m = <String, Set<String>>{};
    for (final (a, b) in _neighborPairs) {
      m.putIfAbsent(a, () => {}).add(b);
      m.putIfAbsent(b, () => {}).add(a);
    }
    return m;
  }();

  static const stopwords = {
    '에', '의', '을', '를', '이', '가', '은', '는', '과', '와', '및', '등', '있음', '없음', '한', '함',
    '있고', '있는', '있어요', '같음', '보임', '추정',
  };

  static const featureSynonyms = <String, String>{
    '목줄': '목걸이',
    '인식표': '목걸이',
    '소형견': '소형',
    '초소형': '소형',
    '중형견': '중형',
    '대형견': '대형',
    '옷을': '옷',
    '의류': '옷',
    '착용': '옷',
    '처짐': '접힘',
    '처진': '접힘',
    '접힌': '접힘',
  };

  static String _clean(String raw) => raw.trim().toLowerCase().replaceAll(' ', '');

  static String normBreed(String raw) {
    final t = _clean(raw);
    for (final e in breedSynonyms.entries) {
      if (t.contains(e.key.toLowerCase())) return e.value;
    }
    return t;
  }


  static List<String> colorSet(String raw) {
    final t = _clean(raw);
    final found = <(int, String)>[];
    for (final e in colorSynonyms.entries) {
      final i = t.indexOf(e.key.toLowerCase());
      if (i >= 0 && !found.any((f) => f.$2 == e.value)) found.add((i, e.value));
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final f in found) f.$2];
  }

  static String normColor(String raw) {
    final cs = colorSet(raw);
    return cs.isNotEmpty ? cs.first : _clean(raw);
  }


  static double? parseAgeYears(String? raw, {DateTime? today}) {
    if (raw == null || raw.trim().isEmpty) return null;
    if (raw.contains('일미만') || raw.contains('일 미만')) return 0.1;
    final nums = RegExp(r'(\d+(?:\.\d+)?)').allMatches(raw).map((m) => double.parse(m.group(1)!)).toList();
    if (nums.isEmpty) {
      if (raw.contains('개월') || raw.contains('puppy') || raw.contains('새끼') || raw.contains('자견')) return 0.5;
      return null;
    }
    if (nums.first >= 1990 && (raw.contains('년생') || nums.first <= 2100)) {
      final ref = (today ?? DateTime.now()).year;
      final v = ref - nums.first;
      return v < 0.25 ? 0.25 : v;
    }
    if (raw.contains('개월')) return nums.first / 12.0;
    if (nums.length >= 2) return (nums[0] + nums[1]) / 2.0;
    return nums.first;
  }

  static double? parseWeightKg(String? raw) {
    if (raw == null) return null;
    final m = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(raw);
    return m == null ? null : double.parse(m.group(1)!);
  }

  static List<String> featureTokens(String text) {

    final cleaned = text.toLowerCase().replaceAll(RegExp(r'[^\w가-힣\s]', unicode: true), ' ');
    final out = <String>[];
    for (final t in cleaned.split(RegExp(r'\s+'))) {
      if (t.length < 2 || stopwords.contains(t)) continue;
      out.add(featureSynonyms[t] ?? t);
    }
    return out;
  }
}
