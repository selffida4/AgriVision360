import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/models/account.dart';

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

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<SessionController>().account;
    if (account == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final sections = account.role == AccountRole.farmer
        ? [
            (l10n.dueActivities, Icons.event_outlined),
            (l10n.budget, Icons.account_balance_wallet_outlined),
            (l10n.harvest, Icons.grass_outlined),
            (l10n.offers, Icons.local_offer_outlined),
          ]
        : [
            (l10n.myListings, Icons.list_alt_outlined),
            (l10n.cropDiscovery, Icons.search),
            (l10n.offers, Icons.local_offer_outlined),
          ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(account.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          for (final (label, icon) in sections)
            Card(
              child: ListTile(
                leading: Icon(icon),
                title: Text(label),
                subtitle:
                    [
                      l10n.offers,
                      l10n.myListings,
                      l10n.cropDiscovery,
                    ].contains(label)
                    ? null
                    : Text(l10n.stageOneEmpty),
                onTap:
                    account.role == AccountRole.farmer &&
                        label == l10n.dueActivities
                    ? () => context.push('/activities')
                    : label == l10n.offers
                    ? () => context.push('/offers')
                    : label == l10n.myListings
                    ? () => context.go('/listings')
                    : label == l10n.cropDiscovery
                    ? () => context.go('/marketplace')
                    : null,
              ),
            ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text(l10n.mkNotice),
            onTap: () => context.push('/notifications'),
          ),
        ],
      ),
    );
  }
}

class DashboardEmpty extends StatelessWidget {
  const DashboardEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          AppLocalizations.of(context).stageOneEmpty,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
