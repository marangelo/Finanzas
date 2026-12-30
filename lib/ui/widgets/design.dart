import 'package:flutter/material.dart';

import '../theme.dart';

/// Encabezado grande de pantalla: título en negrita y subtítulo gris,
/// con botón atrás circular opcional y acciones a la derecha.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.showBack = false});

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBack || actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  if (showBack)
                    IconButton(
                      tooltip: 'Atrás',
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                  const Spacer(),
                  for (final a in actions) Padding(padding: const EdgeInsets.only(left: 8), child: a),
                ],
              ),
            ),
          Text(title, style: text.headlineMedium?.copyWith(fontSize: 30)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
          ],
        ],
      ),
    );
  }
}

/// AppBar para pantallas secundarias: botón atrás circular y título grande.
PreferredSizeWidget appBar(BuildContext context, String title, {List<Widget> actions = const []}) {
  final canPop = Navigator.of(context).canPop();
  return AppBar(
    toolbarHeight: 68,
    leadingWidth: canPop ? 68 : null,
    leading: canPop
        ? Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Center(
              child: IconButton(
                tooltip: 'Atrás',
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back),
              ),
            ),
          )
        : null,
    title: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 22)),
    actions: [...actions, const SizedBox(width: 12)],
  );
}

/// Contenedor blanco redondeado con borde suave y sombra opcional.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.gradient,
    this.shadow = false,
    this.radius = 22,
    this.borderColor,
    this.border = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradient;
  final bool shadow;
  final double radius;
  final Color? borderColor;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? AppColors.surface) : null,
        gradient: gradient,
        borderRadius: shape,
        border: border ? Border.all(color: borderColor ?? AppColors.border) : null,
        boxShadow: shadow ? kSoftShadow : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: shape,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Agrupa filas (ListTile) dentro de una tarjeta, separadas por líneas.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children, this.margin = const EdgeInsets.symmetric(horizontal: 16)});

  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(const Divider(indent: 16, endIndent: 16));
      items.add(children[i]);
    }
    return Padding(
      padding: margin,
      child: SoftCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: items),
      ),
    );
  }
}

/// Opción seleccionable en forma de tarjeta (como "Video Call / In-Person").
class OptionItem<T> {
  const OptionItem({required this.value, required this.label, this.icon, this.caption});
  final T value;
  final String label;
  final IconData? icon;
  final String? caption;
}

class OptionTiles<T> extends StatelessWidget {
  const OptionTiles({super.key, required this.items, required this.value, this.onChanged, this.label});

  final List<OptionItem<T>> items;
  final T value;
  final ValueChanged<T>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) FieldLabel(label!),
        Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: _tile(context, items[i])),
            ],
          ],
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, OptionItem<T> item) {
    final selected = item.value == value;
    final enabled = onChanged != null;
    final fg = selected ? AppColors.primary : (enabled ? AppColors.text : AppColors.textMuted);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: selected ? AppColors.tint.withValues(alpha: 0.55) : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.6 : 1),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: enabled ? () => onChanged!(item.value) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.icon != null) ...[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, size: 22, color: selected ? AppColors.onPrimary : AppColors.text),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                ),
                if (item.caption != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.caption!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Etiqueta pequeña sobre un grupo de campos.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 2),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
    );
  }
}

/// Acceso rápido: cuadro blanco con ícono y texto (como "Quick Access").
class QuickAction extends StatelessWidget {
  const QuickAction({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      radius: 20,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.2),
          ),
        ],
      ),
    );
  }
}

/// Botón principal de ancho completo, en píldora, con flecha opcional.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon, this.arrow = true});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool arrow;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
          Text(label),
          if (arrow) ...[const SizedBox(width: 8), const Icon(Icons.arrow_forward, size: 20)],
        ],
      ),
    );
  }
}

/// Píldora pequeña de texto (etiquetas tipo "Confirmed", "24/7 Care").
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color, this.background, this.icon});
  final String text;
  final Color? color;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Text(
            text,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

/// Fondo neutro con degradado para tarjetas destacadas (hero).
LinearGradient get kTintGradient => LinearGradient(
  colors: AppColors.dark ? const [Color(0xFF2B2B30), Color(0xFF1C1C20)] : const [Color(0xFFE6E6EA), Color(0xFFF1F1F3)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
