import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:crystal_navigation_bar/crystal_navigation_bar.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/quick_action_sheet.dart';

/// Shell principal que contiene la barra inferior de navegación y el botón "+" flotante central.
/// Sigue las especificaciones de Diseno.md §2 y §3.
/// Usa [CrystalNavigationBar] para el efecto de cristal/blur.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _showQuickActions(BuildContext context) {
    QuickActionSheet.show(
      context,
      onRegisterWithAi: () {
        context.push('/ai-entry');
      },
      onScanReceipt: () {
        context.push('/ocr-scan');
      },
      onAddExpense: () {
        context.push('/add-transaction?type=expense');
      },
      onAddIncome: () {
        context.push('/add-transaction?type=income');
      },
    );
  }

  /// Mapea el índice de navegación (0-3) al índice de la barra (0-4 con el "+" en el centro).
  int _navToBar(int navIndex) => navIndex < 2 ? navIndex : navIndex + 1;

  /// Mapea el índice de la barra (0-4) al índice de navegación (0-3), saltando el centro (2).
  int _barToNav(int barIndex) => barIndex < 2 ? barIndex : barIndex - 1;

  @override
  Widget build(BuildContext context) {
    final navIndex = navigationShell.currentIndex;
    final barIndex = _navToBar(navIndex);

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true, // Requerido para el efecto blur de CrystalNavigationBar
      body: Padding(
        padding: const EdgeInsets.only(bottom: 108), // Espacio para que el nav bar no tape el contenido
        child: navigationShell,
      ),
      bottomNavigationBar: CrystalNavigationBar(
        currentIndex: barIndex,
        onTap: (i) {
          if (i == 2) {
            // Centro: botón "+" — abre el quick action sheet, no cambia de pestaña
            _showQuickActions(context);
          } else {
            navigationShell.goBranch(
              _barToNav(i),
              initialLocation: _barToNav(i) == navIndex,
            );
          }
        },
        height: 86,
        backgroundColor: AppColors.surface.withValues(alpha: 0.85),
        borderRadius: 30, // Bordes muy redondeados → efecto píldora/cápsula
        borderWidth: 1.5,
        outlineBorderColor: AppColors.borderStrong,
        enableFloatingNavBar: true, // Barra flotante con bordes circulares
        blurSigma: 10,
        showLabels: true,
        selectedItemColor: AppColors.income,
        unselectedItemColor: AppColors.textMuted,
        indicatorColor: AppColors.income.withValues(alpha: 0.15),
        marginR: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        paddingR: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), // Respiro entre ítems, evita overflow
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
        items: [
          CrystalNavigationBarItem(
            icon: LucideIcons.layoutGrid,
            selectedColor: AppColors.income,
            unselectedColor: AppColors.textMuted,
            label: 'Inicio',
          ),
          CrystalNavigationBarItem(
            icon: LucideIcons.receipt,
            selectedColor: AppColors.income,
            unselectedColor: AppColors.textMuted,
            label: 'Historial',
          ),
          CrystalNavigationBarItem(
            icon: LucideIcons.plus,
            selectedColor: AppColors.income,
            unselectedColor: AppColors.income, // Siempre verde
            label: '',
          ),
          CrystalNavigationBarItem(
            icon: LucideIcons.droplet,
            selectedColor: AppColors.income,
            unselectedColor: AppColors.textMuted,
            label: 'Ahorro',
          ),
          CrystalNavigationBarItem(
            icon: LucideIcons.repeat,
            selectedColor: AppColors.income,
            unselectedColor: AppColors.textMuted,
            label: 'Suscripciones',
          ),
        ],
      ),
    );
  }
}
