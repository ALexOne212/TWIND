import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

import '../core/l10n/l10n.dart';
IconData placeCategoryIcon(String c) {
  switch (c) {
    case 'cafe':
      return Icons.local_cafe_rounded;
    case 'view':
      return Icons.landscape_rounded;
    case 'road':
      return Icons.route_rounded;
    case 'wash':
      return Icons.local_car_wash_rounded;
    case 'service':
      return Icons.build_rounded;
    case 'fuel':
      return Icons.local_gas_station_rounded;
    case 'nature':
      return Icons.park_rounded;
    case 'photo':
      return Icons.photo_camera_rounded;
    default:
      return Icons.place_rounded;
  }
}

Color placeCategoryColor(String c) {
  switch (c) {
    case 'cafe':
      return AppColors.orange;
    case 'view':
    case 'nature':
      return AppColors.green;
    case 'road':
    case 'photo':
      return AppColors.purple;
    case 'fuel':
    case 'wash':
      return AppColors.info;
    default:
      return AppColors.warning;
  }
}

IconData helpCategoryIcon(String c) {
  switch (c) {
    case 'fuel':
      return Icons.local_gas_station_rounded;
    case 'tire':
      return Icons.tire_repair_rounded;
    case 'tools':
      return Icons.handyman_rounded;
    case 'tow':
      return Icons.local_shipping_rounded;
    case 'company':
      return Icons.people_alt_rounded;
    default:
      return Icons.help_outline_rounded;
  }
}

Color helpStatusColor(String status) {
  switch (status) {
    case 'onway':
      return AppColors.warning;
    case 'resolved':
      return AppColors.green;
    default:
      return AppColors.orange;
  }
}

String helpStatusLabel(String status) {
  switch (status) {
    case 'onway':
      return tr('Помощь в пути');
    case 'resolved':
      return tr('Решено');
    default:
      return tr('Нужна помощь');
  }
}

IconData questIcon(String key) {
  switch (key) {
    case 'road':
      return Icons.add_road_rounded;
    case 'camera':
      return Icons.photo_camera_rounded;
    case 'hand':
      return Icons.volunteer_activism_rounded;
    case 'team':
      return Icons.groups_rounded;
    case 'flag':
      return Icons.flag_rounded;
    default:
      return Icons.emoji_events_rounded;
  }
}

IconData achievementIcon(String key) {
  switch (key) {
    case 'spark':
      return Icons.auto_awesome_rounded;
    case 'wrench':
      return Icons.build_rounded;
    case 'flag':
      return Icons.flag_rounded;
    case 'road':
      return Icons.add_road_rounded;
    case 'route':
      return Icons.route_rounded;
    case 'mountain':
      return Icons.terrain_rounded;
    case 'map':
      return Icons.map_rounded;
    case 'hand':
      return Icons.volunteer_activism_rounded;
    case 'camera':
      return Icons.photo_camera_rounded;
    case 'team':
      return Icons.groups_rounded;
    case 'pen':
      return Icons.edit_note_rounded;
    default:
      return Icons.star_rounded;
  }
}

IconData notificationIcon(String kind) {
  switch (kind) {
    case 'like':
      return Icons.favorite_rounded;
    case 'comment':
      return Icons.mode_comment_rounded;
    case 'follow':
      return Icons.person_add_alt_1_rounded;
    case 'quest':
      return Icons.emoji_events_rounded;
    case 'garage':
      return Icons.build_rounded;
    case 'help':
      return Icons.volunteer_activism_rounded;
    case 'club':
      return Icons.groups_rounded;
    case 'trip':
      return Icons.route_rounded;
    default:
      return Icons.notifications_rounded;
  }
}

Color notificationColor(String kind) {
  switch (kind) {
    case 'like':
    case 'comment':
    case 'trip':
      return AppColors.orange;
    case 'follow':
    case 'club':
      return AppColors.green;
    case 'quest':
      return AppColors.purple;
    case 'garage':
      return AppColors.info;
    case 'help':
      return AppColors.warning;
    default:
      return AppColors.textDim;
  }
}

IconData trackMoodIcon(int _) => Icons.graphic_eq_rounded;
