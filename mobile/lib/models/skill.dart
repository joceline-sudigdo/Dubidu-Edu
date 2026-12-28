/// Bidang keahlian teacher dan kebutuhan anak. Nama enum sama dengan kunci di server.
enum Skill {
  speech('Speech Delay'),
  communication('Komunikasi'),
  adhd('ADHD & Fokus'),
  sensory('Sensori'),
  social('Interaksi Sosial'),
  autism('Autisme'),
  academic('Akademik');

  const Skill(this.label);

  final String label;

  static List<Skill> listFromJson(Object? json) => [
    for (final key in json as List? ?? const []) ?values.asNameMap()[key],
  ];

  static Map<Skill, int> levelsFromJson(Object? json) {
    final levels = json as Map? ?? const {};
    return {for (final skill in values) skill: (levels[skill.name] as num? ?? 0).round()};
  }
}

/// "ADHD & Fokus & Sensori"
String joinSkills(Iterable<Skill> skills) => skills.map((skill) => skill.label).join(' & ');
