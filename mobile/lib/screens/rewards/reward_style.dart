import 'package:flutter/widgets.dart';

import '../../models/tone.dart';
import '../../theme/app_icons.dart';

/// Ikon dan warna hadiah berdasarkan nama ikon yang dipilih di web admin.
(IconData, Tone) rewardStyle(String? icon) => switch (icon) {
  'coffee' => (Feather.coffee, Tone.yellow),
  'shopping-bag' => (Feather.shoppingBag, Tone.green),
  'percent' => (Feather.percent, Tone.blue),
  'activity' => (Feather.activity, Tone.red),
  'heart' => (Feather.heart, Tone.red),
  'trending-up' => (Feather.trendingUp, Tone.green),
  'award' => (Feather.award, Tone.red),
  _ => (Feather.gift, Tone.yellow),
};
