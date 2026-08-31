import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/providers/app_settings_provider.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/domain/entities/stock_entry.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/domain/repositories/stock_entry_repository.dart';
import 'package:souq_live_app/features/warehouse/presentation/receive_stock_view.dart';
import 'package:souq_live_app/features/warehouse/presentation/today_received_view.dart';
import 'package:souq_live_app/features/warehouse/presentation/low_stock_view.dart';
import 'package:souq_live_app/features/warehouse/presentation/stock_take_view.dart';
import 'package:souq_live_app/features/warehouse/presentation/warehouse_all_products_screen.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/biometric_dialog.dart';

class WarehouseDashboard extends StatefulWidget {
  const WarehouseDashboard({super.key});

  @override
  State<WarehouseDashboard> createState() => _WarehouseDashboardState();
}

class _WarehouseDashboardState extends State<WarehouseDashboard> {
  int _currentIndex = 0;
  String? _prefilledBarcode;

  void _navigateToReceiveTabWithBarcode(String barcode) {
    setState(() {
      _prefilledBarcode = barcode;
      _currentIndex = 1; // Index of Receive Stock
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    final List<Widget> views = [
      const _WarehouseOverviewView(),
      ReceiveStockView(initialBarcode: _prefilledBarcode),
      const TodayReceivedView(),
      LowStockView(onReceiveRequested: _navigateToReceiveTabWithBarcode),
      const StockTakeView(),
    ];

    final List<String> titles = [
      isAr ? 'لوحة تحكم المستودع' : 'Warehouse Dashboard',
      isAr ? 'استلام بضاعة' : 'Receive Stock',
      isAr ? 'الوارد اليوم' : "Today's Receipts",
      isAr ? 'تنبيهات نواقص المخزون' : 'Low Stock Alerts',
      isAr ? 'الجرودات والمراجعة' : 'Stock Take Control',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        actions: [
          IconButton(
            icon: const Icon(Icons.fingerprint),
            onPressed: () => showBiometricSettingsDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.language),
            onPressed: () {
              context.read<AppSettingsProvider>().toggleLocale();
            },
          ),
          IconButton(
            icon: const Icon(Icons.brightness_6),
            onPressed: () {
              context.read<AppSettingsProvider>().toggleThemeMode();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthService>().signOut(),
          ),
        ],
      ),
      body: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: views[_currentIndex],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
            // Clear barcode if we change tabs manually
            if (index != 1) _prefilledBarcode = null;
          });
        },
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.dashboard_outlined),
            activeIcon: const Icon(Icons.dashboard),
            label: isAr ? 'الرئيسية' : 'Overview',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.add_box_outlined),
            activeIcon: const Icon(Icons.add_box),
            label: isAr ? 'استلام' : 'Receive',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.history),
            activeIcon: const Icon(Icons.history_toggle_off),
            label: isAr ? 'الوارد' : 'Today',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.warning_amber_outlined),
            activeIcon: const Icon(Icons.warning),
            label: isAr ? 'النواقص' : 'Alerts',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.fact_check_outlined),
            activeIcon: const Icon(Icons.fact_check),
            label: isAr ? 'الجرودات' : 'Stock Take',
          ),
        ],
      ),
    );
  }
}

class _WarehouseOverviewView extends StatelessWidget {
  const _WarehouseOverviewView();

  @override
  Widget build(BuildContext context) {
    final productRepo = context.read<ProductRepository>();
    final entryRepo = context.read<StockEntryRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return Padding(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isAr ? 'ملخص المستودع والمخزون' : 'System Snapshot',
            style: AppTypography.headlineMedium,
          ),
          const SizedBox(height: AppDimensions.md),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: AppDimensions.md,
              mainAxisSpacing: AppDimensions.md,
              children: [
                StreamBuilder<List<dynamic>>(
                  stream: productRepo.watchProducts(),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.length ?? 0;
                    return _OverviewCard(
                      title: isAr ? 'إجمالي المنتجات النشطة' : 'Total Active Products',
                      value: Money.formatQuantity(count, locale: lang),
                      icon: Icons.inventory_2,
                      color: Theme.of(context).colorScheme.primary,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const WarehouseAllProductsScreen(),
                          ),
                        );
                      },
                    );
                  },
                ),
                StreamBuilder<List<dynamic>>(
                  stream: productRepo.watchLowStockProducts(),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.length ?? 0;
                    return _OverviewCard(
                      title: isAr ? 'تنبيهات النواقص' : 'Low Stock Alerts',
                      value: Money.formatQuantity(count, locale: lang),
                      icon: Icons.warning_amber_rounded,
                      color: count > 0 ? AppColors.error : AppColors.success,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => Scaffold(
                              appBar: AppBar(
                                title: Text(isAr ? 'تنبيهات نواقص المخزون' : 'Low Stock Alerts'),
                              ),
                              body: const LowStockView(),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                StreamBuilder<List<StockEntry>>(
                  stream: entryRepo.watchTodayEntries(),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.length ?? 0;
                    return _OverviewCard(
                      title: isAr ? 'الواردات اليوم' : "Today's Receipts",
                      value: Money.formatQuantity(count, locale: lang),
                      icon: Icons.receipt_long_outlined,
                      color: Theme.of(context).colorScheme.primary,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => Scaffold(
                              appBar: AppBar(
                                title: Text(isAr ? 'الوارد اليوم' : "Today's Receipts"),
                              ),
                              body: const TodayReceivedView(),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                StreamBuilder<List<dynamic>>(
                  stream: productRepo.watchProducts(),
                  builder: (context, snapshot) {
                    final products = snapshot.data ?? [];
                    final totalValuePiastres = products.fold(0, (sum, p) => sum + (p.stockValue as int));
                    return _OverviewCard(
                      title: isAr ? 'قيمة المخزون بالتكلفة' : 'Inventory Cost Value',
                      value: Money.formatEGP(totalValuePiastres, locale: lang),
                      icon: Icons.monetization_on_outlined,
                      color: AppColors.accentDark,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const WarehouseAllProductsScreen(),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _OverviewCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: color),
              const SizedBox(height: AppDimensions.xs),
              Text(
                value,
                style: AppTypography.kpiMedium.copyWith(color: color),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                title,
                style: AppTypography.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
