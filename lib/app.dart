import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/notifications/reminder_service.dart';
import 'core/providers.dart';
import 'core/theme.dart';
import 'features/analytics/presentation/analytics_page.dart';
import 'features/costing/presentation/costing_page.dart';
import 'features/customers/presentation/customers_page.dart';
import 'features/prices/presentation/prices_page.dart';
import 'features/recipes/presentation/recipes_page.dart';
import 'features/schedule/presentation/order_detail_page.dart';
import 'features/schedule/presentation/schedule_page.dart';
import 'features/settings/data/settings.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void openOrder(int orderId) => navigatorKey.currentState?.push(
    MaterialPageRoute<void>(builder: (_) => OrderDetailPage(orderId: orderId)));

class OrderbookApp extends ConsumerWidget {
  const OrderbookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Any change to orders, including a restore, refreshes the reminders.
    ref.listen(ordersProvider, (_, orders) {
      if (orders.hasValue) ref.read(reminderServiceProvider).sync(orders.requireValue);
    });
    return MaterialApp(
      title: 'Orderbook',
      navigatorKey: navigatorKey,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: ref.watch(settingsProvider).theme,
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _tabs = [
    (label: 'Schedule', icon: Icons.calendar_month_outlined, page: SchedulePage()),
    (label: 'Prices', icon: Icons.sell_outlined, page: PricesPage()),
    (label: 'Recipes', icon: Icons.menu_book_outlined, page: RecipesPage()),
    (label: 'Costing', icon: Icons.shopping_basket_outlined, page: CostingPage()),
    (label: 'Customers', icon: Icons.people_outline, page: CustomersPage()),
    (label: 'Analytics', icon: Icons.insights_outlined, page: AnalyticsPage()),
  ];

  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: _tabs[_index].page,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            for (final t in _tabs)
              NavigationDestination(icon: Icon(t.icon), label: t.label),
          ],
        ),
      );
}
