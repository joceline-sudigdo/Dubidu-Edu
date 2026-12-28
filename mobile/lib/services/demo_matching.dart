import '../data/demo_teachers.dart';
import '../models/child.dart';
import '../models/skill.dart';
import '../models/teacher.dart';
import '../utils/format.dart';
import 'matching.dart';

final String demoTopTeacherId = demoTeachers.first.id;
const demoTopScore = demoTopMatch;
const demoTeacherReviews = demoReviews;

/// Teacher contoh, atau `null` kalau [id] milik teacher sungguhan.
Teacher? demoTeacherById(String id) => demoTeachers.where((t) => t.id == id).firstOrNull;

/// Antrean teacher dan jatah skip untuk akun demo, dihitung di perangkat supaya alur
/// skip 5× → halaman batas → Dubidu Plus selalu bisa diperlihatkan.
class DemoMatching {
  final Map<String, List<Teacher>> _queues = {};
  DateTime _day = _today();
  int _used = 0;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  int get skipsLeft {
    if (_day != _today()) {
      _day = _today();
      _used = 0;
    }
    return (maxSkips - _used).clamp(0, maxSkips);
  }

  List<Teacher> all(Child child) => _queues[child.id] ?? const [];

  List<Teacher> shown(Child child) => all(child).take(matchCount).toList();

  /// Gabungkan teacher dari server dengan teacher contoh, urutan yang sudah berjalan dipertahankan.
  List<Teacher> merge(Child child, List<Teacher> server) {
    final names = {for (final teacher in server) withoutTitle(teacher.name)};
    final extras = [
      for (final teacher in demoTeachers)
        if (!names.contains(withoutTitle(teacher.name))) _explain(teacher, child),
    ];
    final fresh = {for (final teacher in server) teacher.id: teacher};
    final queue = _queues[child.id];
    _queues[child.id] = queue == null
        ? [
            ...extras.where((t) => t.id == demoTopTeacherId),
            ...server,
            ...extras.where((t) => t.id != demoTopTeacherId),
          ]
        : [for (final teacher in queue) fresh.remove(teacher.id) ?? teacher, ...fresh.values];
    return shown(child);
  }

  /// Pindahkan ke belakang antrean. `false` kalau jatah hari ini habis.
  bool skip(Child child, Teacher teacher, {required bool unlimited}) {
    if (!unlimited) {
      if (skipsLeft == 0) return false;
      _used++;
    }
    _queues[child.id] = [
      for (final other in all(child))
        if (other.id != teacher.id) other,
      teacher,
    ];
    return true;
  }

  Teacher _explain(Teacher teacher, Child child) {
    String level(Skill skill) => '${skill.label} (${teacher.skills[skill]})';
    return teacher.withReasons([
      'Kuat di ${teacher.rankedSkills.take(2).map(level).join(' & ')}, '
          'sesuai kebutuhan ${child.name}',
      'Berdomisili di ${teacher.city}',
      'Rating ${teacher.ratingText} dari ${teacher.reviews} ulasan orang tua',
    ]);
  }
}
