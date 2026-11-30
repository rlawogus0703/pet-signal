class RuleItem {
  final String key;
  final String label;
  final int points;
  final int max;
  final String reason;

  const RuleItem({required this.key, required this.label, required this.points, required this.max, required this.reason});

  double get fraction => max == 0 ? 0 : points / max;

  factory RuleItem.fromJson(Map<String, dynamic> j) => RuleItem(
        key: j['key'] as String? ?? '',
        label: j['label'] as String? ?? '',
        points: (j['points'] as num?)?.toInt() ?? 0,
        max: (j['max'] as num?)?.toInt() ?? 0,
        reason: j['reason'] as String? ?? '',
      );
}


class ScoreBreakdown {
  static const defaultCaption = '품종·색상·거리·날짜·특징을 비교해 매긴 일치도예요. 같은 아이일 확률은 아니에요.';
  static const defaultNote = '거리는 실종 위치와 공고 발견 지역(시군구 중심 좌표)의 직선거리라 실제와 몇 km 다를 수 있어요. '
      '사진은 아직 점수에 넣지 않으니 사진은 직접 비교해 주세요. 구조 접수일은 실제 발견일과 다를 수 있어요.';
  static const defaultPhotoNote = '사진은 점수에 넣지 않아요 · 직접 비교해 주세요';


  final int? points;
  final int maxPoints;
  final List<RuleItem> items;
  final String caption;
  final String note;
  final String? summary;
  final String? grade;
  final String photoNote;

  final double breed;
  final double color;
  final double distance;
  final double date;
  final double features;
  final double age;

  final double? rule;
  final double? text;
  final double? image;
  final double total;

  final double? textKeyword;
  final double? textSemantic;
  final double? textAttribute;
  final String? textMethod;

  final String? imageMethod;
  final String? imageStatus;

  const ScoreBreakdown({
    this.points,
    this.maxPoints = 100,
    this.items = const [],
    this.caption = defaultCaption,
    this.note = defaultNote,
    this.summary,
    this.grade,
    this.photoNote = defaultPhotoNote,
    required this.breed,
    required this.color,
    required this.distance,
    required this.date,
    required this.features,
    required this.age,
    this.rule,
    this.image,
    this.text,
    required this.total,
    this.textKeyword,
    this.textSemantic,
    this.textAttribute,
    this.textMethod,
    this.imageMethod,
    this.imageStatus,
  });

  static double? _d(dynamic v) => (v as num?)?.toDouble();


  int get displayPoints => points ?? (total * 100).round();

  int get percent => maxPoints == 0 ? 0 : (displayPoints * 100 / maxPoints).round();

  String get gradeLabel {
    if (grade != null && grade!.isNotEmpty) return grade!;
    final p = percent;
    if (p >= 80) return '매우 높음';
    if (p >= 60) return '높음';
    if (p >= 40) return '보통';
    return '낮음';
  }

  RuleItem? item(String key) {
    for (final it in items) {
      if (it.key == key) return it;
    }
    return null;
  }

  factory ScoreBreakdown.fromJson(Map<String, dynamic> j) => ScoreBreakdown(
        points: (j['points'] as num?)?.toInt(),
        maxPoints: (j['max_points'] as num?)?.toInt() ?? 100,
        items: (j['items'] as List<dynamic>? ?? [])
            .map((e) => RuleItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        caption: j['caption'] as String? ?? defaultCaption,
        note: j['note'] as String? ?? defaultNote,
        summary: j['summary'] as String?,
        grade: j['grade'] as String?,
        photoNote: j['photo_note'] as String? ?? defaultPhotoNote,
        breed: _d(j['breed']) ?? 0,
        color: _d(j['color']) ?? 0,
        distance: _d(j['distance']) ?? 0,
        date: _d(j['date']) ?? 0,
        features: _d(j['features']) ?? 0,
        age: _d(j['age']) ?? 0,
        rule: _d(j['rule']),
        image: _d(j['image']),
        text: _d(j['text']),
        total: _d(j['total']) ?? 0,
        textKeyword: _d(j['text_keyword']),
        textSemantic: _d(j['text_semantic']),
        textAttribute: _d(j['text_attribute']),
        textMethod: j['text_method'] as String?,
        imageMethod: j['image_method'] as String?,
        imageStatus: j['image_status'] as String?,
      );
}
