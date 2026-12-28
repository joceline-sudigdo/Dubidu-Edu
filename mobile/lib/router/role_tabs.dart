import '../services/session.dart';
import '../widgets/role_tab_bar.dart';

/// Tab tiap peran. Alamatnya `<awalan>/<nama tab>`, misalnya `/teacher/jadwal`.
enum RoleTabs {
  parent('', [AppTab.beranda, AppTab.chat, AppTab.jadwal, AppTab.riwayat, AppTab.komunitas]),
  teacher('/teacher', [
    AppTab.beranda,
    AppTab.chat,
    AppTab.jadwal,
    AppTab.riwayat,
    AppTab.komunitas,
  ]),
  psychologist('/psikolog', [
    AppTab.beranda,
    AppTab.chat,
    AppTab.verifikasi,
    AppTab.jadwal,
    AppTab.komunitas,
  ]);

  const RoleTabs(this.prefix, this.tabs);

  final String prefix;
  final List<AppTab> tabs;

  String get home => '$prefix/beranda';

  Iterable<String> get paths => tabs.map((tab) => '$prefix/${tab.name}');
}

extension UserRoleTabs on UserRole {
  RoleTabs get tabs => switch (this) {
    UserRole.parent => RoleTabs.parent,
    UserRole.teacher => RoleTabs.teacher,
    UserRole.psychologist => RoleTabs.psychologist,
  };
}
