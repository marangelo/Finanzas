import 'package:flutter/material.dart';

/// Íconos disponibles para las categorías. Se guardan por clave (texto) para
/// que el tree-shaking de íconos funcione en el build de release.
const Map<String, IconData> kCategoryIcons = {
  'restaurant': Icons.restaurant,
  'cart': Icons.shopping_cart,
  'car': Icons.directions_car,
  'gas': Icons.local_gas_station,
  'bolt': Icons.bolt,
  'water': Icons.water_drop,
  'wifi': Icons.wifi,
  'phone': Icons.smartphone,
  'health': Icons.local_hospital,
  'pharmacy': Icons.medication,
  'school': Icons.school,
  'movie': Icons.movie,
  'clothes': Icons.checkroom,
  'home': Icons.home,
  'subscriptions': Icons.subscriptions,
  'pets': Icons.pets,
  'gift': Icons.card_giftcard,
  'travel': Icons.flight,
  'fitness': Icons.fitness_center,
  'beauty': Icons.content_cut,
  'kids': Icons.child_friendly,
  'bank': Icons.account_balance,
  'salary': Icons.payments,
  'money': Icons.attach_money,
  'savings': Icons.savings,
  'work': Icons.work,
  'tools': Icons.build,
  'coffee': Icons.local_cafe,
  'bus': Icons.directions_bus,
  'other': Icons.category,
};

IconData categoryIcon(String key) => kCategoryIcons[key] ?? Icons.category;

const List<int> kPalette = [
  0xFF12855B, // verde principal
  0xFF0B3D2E, // verde oscuro
  0xFF1F2933, // grafito
  0xFF00897B, // teal
  0xFF1E88E5, // azul
  0xFF3949AB, // índigo
  0xFF8E24AA, // morado
  0xFFD81B60, // rosa
  0xFFE53935, // rojo
  0xFFF4511E, // naranja
  0xFFFFB300, // ámbar
  0xFF7CB342, // verde claro
  0xFF43A047, // verde
  0xFF6D4C41, // café
  0xFF546E7A, // gris azulado
];
