import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/models/account.dart';
import 'dashboard_view_model.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/form_elements.dart';
import '../../marketplace/presentation/offer_screens.dart' show offerLabel;
import '../../expenses/presentation/expense_screen.dart' show money;

class DashboardScaffold extends StatelessWidget {
  const DashboardScaffold({
    super.key,
    required this.currentPath,
    required this.child,
  });

  final String currentPath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = context.watch<SessionController>().account;
    if (account == null) return const SizedBox.shrink();
    final farmer = account.role == AccountRole.farmer;
    final destinations = [
      (path: '/home', label: l10n.home, icon: Icons.home_outlined),
      if (farmer)
        (path: '/farm', label: l10n.myFarm, icon: Icons.agriculture_outlined),
      (
        path: '/marketplace',
        label: l10n.marketplace,
        icon: Icons.storefront_outlined,
      ),
      (
        path: '/listings',
        label: l10n.myListings,
        icon: Icons.list_alt_outlined,
      ),
      (
        path: '/knowledge',
        label: l10n.knowledge,
        icon: Icons.menu_book_outlined,
      ),
      (path: '/profile', label: l10n.profile, icon: Icons.person_outline),
    ];
    final selected = destinations.indexWhere(
      (value) => value.path == currentPath,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          currentPath == '/home'
              ? (farmer ? l10n.farmerHome : l10n.providerHome)
              : destinations[selected < 0 ? 0 : selected].label,
        ),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            children: [
              ListTile(
                title: Text(account.name),
                subtitle: Text(farmer ? l10n.farmer : l10n.serviceProvider),
              ),
              const Divider(),
              for (final item in destinations)
                ListTile(
                  leading: Icon(item.icon),
                  title: Text(item.label),
                  selected: item.path == currentPath,
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(item.path);
                  },
                ),
            ],
          ),
        ),
      ),
      body: child,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  List<String> get keys =>
      context.read<SessionController>().account?.role == AccountRole.farmer
      ? [
          'activities',
          'recommendations',
          'budget',
          'stock',
          'offers',
          'enquiries',
          'notifications',
        ]
      : ['listings', 'discovery', 'offers', 'notifications'];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) refresh();
    });
  }

  Future<void> refresh() async {
    final vm = context.read<DashboardViewModel>();
    await Future.wait(keys.map(vm.load));
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<SessionController>().account;
    if (account == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context),
        vm = context.watch<DashboardViewModel>();
    final config = {
      'activities': (l.dueActivities, Icons.event_outlined, '/activities'),
      'recommendations': (
        l.cropAdvice,
        Icons.lightbulb_outline,
        '/crop-advice',
      ),
      'budget': (l.budget, Icons.account_balance_wallet_outlined, '/farm'),
      'stock': (l.harvest, Icons.grass_outlined, '/farm'),
      'offers': (l.offers, Icons.local_offer_outlined, '/offers'),
      'enquiries': (l.marketEnquiries, Icons.mail_outline, '/enquiries'),
      'notifications': (
        l.mkNotice,
        Icons.notifications_outlined,
        '/notifications',
      ),
      'listings': (l.myListings, Icons.list_alt_outlined, '/listings'),
      'discovery': (l.cropDiscovery, Icons.search, '/marketplace'),
    };
    String label(String key) => switch (key) {
      'planned_pkr' => l.budgetHeading,
      'estimated_pkr' => l.expEstimatedOne,
      'actual_pkr' => l.expSpent,
      'missing_plans' => l.missingPlans,
      'sold_kg' => l.soldQuantity,
      'reserved_kg' => l.mkReserve,
      'remaining_kg' => l.remainingQuantity,
      'harvested_kg' => l.recordedHarvest,
      'due' => l.dueActivities,
      'overdue' => l.overdueLabel,
      'incoming' => l.marketIncoming,
      'eligible' => l.cropDiscovery,
      'unread' => l.mkUnread,
      'current' => l.cropAdvice,
      _ => offerLabel(l, key),
    };
    Future<void> open(String path) async {
      await context.push(path);
      if (mounted) await refresh();
    }

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              account.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            for (final key in keys)
              Card(
                child: ListTile(
                  leading: Icon(config[key]!.$2),
                  title: Text(config[key]!.$1),
                  onTap: () => open(config[key]!.$3),
                  subtitle: vm.errors[key] != null
                      ? TextButton(
                          onPressed: () => vm.load(key),
                          child: Text(l.retry),
                        )
                      : vm.data[key] == null
                      ? const LinearProgressIndicator()
                      : vm.data[key]!.isEmpty
                      ? Text(l.dashboardEmpty)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final item in vm.data[key]!)
                              Text(
                                '${label(item.label)} · ${item.money ? money(l, item.value) : item.value ?? l.notRecorded}${item.kg ? ' ${l.unitKg}' : ''}',
                              ),
                          ],
                        ),
                ),
              ),
            if (account.role == AccountRole.farmer)
              Wrap(
                children: [
                  for (final a in [
                    ('crop', l.addCropCycle),
                    ('expenses', l.expCreate),
                    ('harvests', l.recordHarvest),
                  ])
                    TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(a.$2),
                      onPressed: () async {
                        try {
                          final targets = await vm.targets(a.$1);
                          if (!context.mounted) return;
                          final path = await showDialog<String>(
                            context: context,
                            builder: (c) => SimpleDialog(
                              title: Text(a.$2),
                              children: [
                                if (targets.isEmpty)
                                  SimpleDialogOption(
                                    onPressed: () => Navigator.pop(c, '/farm'),
                                    child: Text(l.myFarm),
                                  ),
                                for (final t in targets)
                                  SimpleDialogOption(
                                    onPressed: () => Navigator.pop(c, t.path),
                                    child: Text(t.label),
                                  ),
                              ],
                            ),
                          );
                          if (context.mounted && path != null) await open(path);
                        } on ApiFailure catch (e) {
                          if (context.mounted) {
                            showStatus(context, requestError(l, e));
                          }
                        }
                      },
                    ),
                ],
              ),
            if (account.role == AccountRole.farmer)
              OutlinedButton.icon(
                onPressed: () => open('/sales'),
                icon: const Icon(Icons.receipt_long),
                label: Text(l.salesTitle),
              ),
          ],
        ),
      ),
    );
  }
}

class InvalidReportTarget extends StatelessWidget {
  const InvalidReportTarget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            AppLocalizations.of(context).invalidReportTarget,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
