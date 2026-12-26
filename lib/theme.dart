import 'package:flutter/widgets.dart';

const ink = Color(0xFF15173A);
const white = Color(0xFFFFFFFF);
const coral = Color(0xFFFF6B57);
const yellow = Color(0xFFFFC531);
const sky = Color(0xFF7FD3FF);
const pink = Color(0xFFFFC4E1);
const mint = Color(0xFFA9E6D3);
const cloud = Color(0xFFEDEDF2);

/// Colori di sfondo e degli 8 liquidi.
class GameTheme {
  const GameTheme(this.name, this.ground, this.liquids);
  final String name;
  final Color ground;
  final List<Color> liquids;
}

const themes = [
  GameTheme('Agrumi', Color(0xFF2B3BE8), [
    Color(0xFFFF6B57),
    Color(0xFFFFC531),
    Color(0xFF0FA37F),
    Color(0xFF7FD3FF),
    Color(0xFF5B2A9D),
    Color(0xFFFF9FD0),
    Color(0xFF8A4B2A),
    Color(0xFFB9C2CC),
  ]),
  GameTheme('Laguna', Color(0xFF0B5D4B), [
    Color(0xFFFF8A70),
    Color(0xFFFFE08A),
    Color(0xFF2F9E5B),
    Color(0xFF7FD3FF),
    Color(0xFF2A3E9E),
    Color(0xFFE7A6E0),
    Color(0xFFB3261E),
    Color(0xFFAEBBB6),
  ]),
  GameTheme('Granita', Color(0xFF8A1F4B), [
    Color(0xFFFF7A3D),
    Color(0xFFFFD84D),
    Color(0xFF3FA66B),
    Color(0xFF9BE3F0),
    Color(0xFF4B3BB0),
    Color(0xFFFFB3D6),
    Color(0xFF6E3B22),
    Color(0xFFC4BFD0),
  ]),
  GameTheme('Notte', Color(0xFF23253F), [
    Color(0xFFFF7B7B),
    Color(0xFFFFD166),
    Color(0xFF3DB88B),
    Color(0xFF5FD0E6),
    Color(0xFF5A48C8),
    Color(0xFFB79CFF),
    Color(0xFF9C5A33),
    Color(0xFFC3CAD6),
  ]),
];

const colorNames = [
  'corallo',
  'giallo',
  'verde',
  'azzurro',
  'viola',
  'rosa',
  'marrone',
  'grigio',
];

const title = TextStyle(
  fontFamily: 'Unbounded',
  fontWeight: FontWeight.w700,
  fontSize: 32,
  height: 1.12,
);
const body = TextStyle(
  fontFamily: 'Figtree',
  fontWeight: FontWeight.w500,
  fontSize: 16,
  height: 1.35,
);
const strong = TextStyle(
  fontFamily: 'Figtree',
  fontWeight: FontWeight.w700,
  fontSize: 16,
  height: 1.25,
);
