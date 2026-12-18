const Map<String, String> catLabels = <String, String>{
  'emergency': '지금 이야기할 수 있는 곳',
  'safety': '안전을 지켜주는 곳',
  'mind': '마음 돌봄',
  'school': '학교 생활 도움',
  'life': '생활 지원',
};

String catLabel(String cat) {
  return catLabels[cat] ?? '안내';
}
