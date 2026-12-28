import 'package:flutter/foundation.dart';

/// Tautan yang membuka halaman [path]: alamat situs di web, tautan aplikasi di HP.
String appLink(String path) => kIsWeb ? '${Uri.base.origin}$path' : 'dubidu://$path';
