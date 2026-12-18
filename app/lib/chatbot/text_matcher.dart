// 아이가 입력한 글을 분류한다. 외부 호출 없음, 저장·로그 없음.
// 순서가 중요하다: 1) 위기 단어 → 2) 카테고리 단어 → 3) 모름.

/// 카테고리 단어 표 (내부 용도, 화면에 나오지 않음). 공백 없이 적는다.
const Map<String, List<String>> categoryWords = {
  'mind': ['잠', '악몽', '우울', '불안', '무기력', '눈물', '외로'],
  'school': ['학교', '친구', '왕따', '따돌', '선생님', '숙제'],
  'life': ['밥', '배고', '돈', '옷', '집이없'],
};

sealed class InputResult {
  const InputResult();
}

/// 위기 단어가 포함됨 → 고정 긴급 안내 + onCrisis
class CrisisResult extends InputResult {
  const CrisisResult();
}

/// 카테고리 단어가 포함됨 → 해당 카테고리 기관 카드
class CategoryResult extends InputResult {
  const CategoryResult(this.cats);
  final List<String> cats;
}

/// 둘 다 아님 → templates.unknown
class UnknownResult extends InputResult {
  const UnknownResult();
}

String _normalize(String s) => s.replaceAll(RegExp(r'\s'), '');

InputResult classifyInput(String input, List<String> crisisWords) {
  final text = _normalize(input);
  if (text.isEmpty) return const UnknownResult();

  // 1. 위기 단어 검사 — 항상 가장 먼저. 걸리면 아래로 내려가지 않는다.
  for (final w in crisisWords) {
    if (w.isNotEmpty && text.contains(w)) return const CrisisResult();
  }

  // 2. 카테고리 단어 매칭
  final cats = <String>[];
  categoryWords.forEach((cat, words) {
    if (words.any(text.contains)) cats.add(cat);
  });
  if (cats.isNotEmpty) return CategoryResult(cats);

  // 3. 모름
  return const UnknownResult();
}
