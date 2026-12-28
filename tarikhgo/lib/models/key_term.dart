class KeyTerm {
  const KeyTerm({
    required this.term,
    required this.definition,
  });

  final String term;
  final String definition;

  factory KeyTerm.fromJson(Map<String, dynamic> json) {
    return KeyTerm(
      term: json['term'] as String? ?? '',
      definition: json['definition'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'term': term,
      'definition': definition,
    };
  }
}
