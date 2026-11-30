import 'package:flutter/material.dart';

import '../models/candidate.dart';
import '../models/lost_dog.dart';
import '../models/score_breakdown.dart';
import 'scorer.dart';


class ScoreItem {
  const ScoreItem(this.label, this.icon, this.value, this.weight, {this.ai = false, this.note});
  final String label;
  final IconData icon;
  final double? value;
  final double weight;
  final bool ai;
  final String? note;
}


List<RuleItem> ruleItemsOf(Candidate c) => c.score.items;

IconData ruleIcon(String key) => switch (key) {
      'breed' => Icons.pets_rounded,
      'color' => Icons.palette_outlined,
      'region' || 'distance' => Icons.near_me_outlined,
      'photo' => Icons.photo_outlined,
      'features' => Icons.label_outline_rounded,
      'date' => Icons.event_outlined,
      _ => Icons.check_rounded,
    };


String ruleChipLabel(RuleItem it) {
  final full = it.points >= it.max;
  return switch (it.key) {
    'breed' => full ? '품종 일치' : '품종 일부',
    'color' => full ? '색상 일치' : (it.points >= 16 ? '색상 일부 일치' : '비슷한 색'),
    'region' => '같은 시군구',
    'distance' => _distChip(it),
    'features' => '특징 단어 일치',
    'date' => it.reason.split(' (').first,
    _ => it.label,
  };
}

String _distChip(RuleItem it) {
  if (it.reason.contains('1km 이내')) return '1km 이내';
  final m = RegExp(r'약 ([0-9.]+km)').firstMatch(it.reason);
  if (m != null) return '${m.group(1)} 거리';
  return it.reason.startsWith('같은 시군구') ? '같은 시군구' : '거리';
}

Color gradeColor(int percent) {
  if (percent >= 80) return const Color(0xFF0F9D7A);
  if (percent >= 60) return const Color(0xFF2E7DD7);
  if (percent >= 40) return const Color(0xFFE08A1E);
  return const Color(0xFF8A94A6);
}


double? distanceKm(LostDog d, Candidate c) {
  if (c.foundLat == null || c.foundLng == null) return null;
  return RuleScorer.haversineKm(d.lostLat, d.lostLng, c.foundLat!, c.foundLng!);
}

int dayDiff(LostDog d, Candidate c) => c.foundDate.difference(d.lostDate).inDays;
