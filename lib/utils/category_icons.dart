import 'package:flutter/material.dart';

class CategoryIcons {
  static const Map<String, IconData> iconMap = {
    'fastfood': Icons.fastfood_rounded,
    'shopping_cart': Icons.shopping_cart_rounded,
    'directions_car': Icons.directions_car_rounded,
    'home': Icons.home_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'local_gas_station': Icons.local_gas_station_rounded,
    'medical_services': Icons.medical_services_rounded,
    'school': Icons.school_rounded,
    'movie': Icons.movie_rounded,
    'flight': Icons.flight_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'savings': Icons.savings_rounded,
    'work': Icons.work_rounded,
    'pets': Icons.pets_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
  };

  static const List<int> colorPalette = [
    0xFF6366F1, // Indigo
    0xFF8B5CF6, // Purple
    0xFFEC4899, // Pink
    0xFFEF4444, // Red
    0xFFF97316, // Orange
    0xFFF59E0B, // Amber
    0xFF10B981, // Emerald
    0xFF14B8A6, // Teal
    0xFF06B6D4, // Cyan
    0xFF3B82F6, // Blue
    0xFF64748B, // Slate
    0xFF78350F, // Warm Brown
  ];

  static IconData getIcon(String? iconName) {
    if (iconName != null && iconMap.containsKey(iconName)) {
      return iconMap[iconName]!;
    }
    return Icons.account_balance_wallet_rounded;
  }

  static Color getColor(int? colorHex, {bool isClosable = false}) {
    if (colorHex != null) {
      return Color(colorHex);
    }
    return isClosable ? const Color(0xFF6B21A8) : const Color(0xFFF59E0B);
  }
}

