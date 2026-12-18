// 성장 단계(움이·싹이·봄이)별 색. 레퍼런스 시안: 움이=갈색, 싹이=초록, 봄이=자주.
// 단계가 바뀌면 헤더·카드·버튼·말풍선 색이 함께 바뀐다.
import 'package:flutter/material.dart';

import '../models/growth.dart';

class StageTheme {
  const StageTheme({
    required this.header,
    required this.card,
    required this.soft,
    required this.accent,
    required this.characterAsset,
  });

  /// 홈 상단 헤더·강조 버튼·내 말풍선 색(진한 색).
  final Color header;

  /// 캐릭터 카드·카드 행 배경(연한 색).
  final Color card;

  /// 챗봇 대화 배경(아주 연한 색).
  final Color soft;

  /// 글자·테두리 강조색.
  final Color accent;

  /// 얼굴 이미지(챗봇 버튼·챗봇 상단에 쓴다).
  final String characterAsset;

  static const StageTheme seed = StageTheme(
    header: Color(0xFFA9562B),
    card: Color(0xFFFBE6D8),
    soft: Color(0xFFFDF3EC),
    accent: Color(0xFF8A4520),
    characterAsset: 'assets/characters/seed_smile.png',
  );

  static const StageTheme sprout = StageTheme(
    header: Color(0xFF375E2B),
    card: Color(0xFFEAF2E1),
    soft: Color(0xFFF4F8EF),
    accent: Color(0xFF2F5324),
    characterAsset: 'assets/characters/sprout_smile.png',
  );

  static const StageTheme flower = StageTheme(
    header: Color(0xFF7A3354),
    card: Color(0xFFFBE8EE),
    soft: Color(0xFFFFF4F7),
    accent: Color(0xFF7A3354),
    characterAsset: 'assets/characters/flower_smile.png',
  );

  static StageTheme of(GrowthStage stage) {
    switch (stage) {
      case GrowthStage.seed:
        return seed;
      case GrowthStage.sprout:
        return sprout;
      case GrowthStage.flower:
        return flower;
    }
  }

  /// 앱 기본 테마 위에 단계 색을 입힌다. 카드·칩·버튼이 따로 손대지 않아도 같은 색을 쓴다.
  ThemeData apply(ThemeData base) {
    final ColorScheme scheme = ColorScheme.fromSeed(seedColor: header).copyWith(
      primary: header,
      onPrimary: Colors.white,
      primaryContainer: card,
      onPrimaryContainer: accent,
      surface: Colors.white,
      surfaceContainerHighest: card,
    );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.white,
    );
  }
}
