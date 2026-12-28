import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../services/session.dart';
import 'role_tabs.dart';

/// Buka tautan dari notifikasi server, misalnya `/kontrak/abc`. Alamat yang tidak dikenal dilewati.
void openLink(BuildContext context, String link, UserRole role) {
  // server memakai satu alamat untuk orang tua dan psikolog
  final path = role == UserRole.psychologist && link.startsWith('/konsultasi/')
      ? '/psikolog$link'
      : link;
  final router = GoRouter.of(context);
  if (router.configuration.findMatch(Uri.parse(path)).isError) return;
  if (role.tabs.paths.contains(path)) {
    router.go(path);
  } else {
    router.push(path);
  }
}
