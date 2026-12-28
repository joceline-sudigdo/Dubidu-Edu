import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// Yang bisa dilaporkan. Laporan masuk antrian moderasi di web admin.
enum ReportTarget {
  post('POST'),
  comment('COMMENT'),
  user('USER'),
  conversation('CONVERSATION');

  const ReportTarget(this.code);

  /// Nama jenis di server.
  final String code;
}

final contentReportsProvider = Provider((ref) => ContentReports(ref.watch(apiProvider)));

class ContentReports {
  const ContentReports(this._api);

  final ApiClient _api;

  Future<void> send(ReportTarget target, String id, String reason) =>
      _api.post('/content-reports', {'targetType': target.code, 'targetId': id, 'reason': reason});
}
