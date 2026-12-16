import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/ui/farm_design.dart';
import '../features/knowledge/data/knowledge_repository.dart';
import '../features/knowledge/presentation/knowledge_view_model.dart';
import '../features/knowledge/presentation/knowledge_screens.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/models/account.dart';
import '../features/auth/presentation/account_screen.dart';
import '../features/auth/presentation/form_elements.dart';
import '../features/auth/presentation/form_view_model.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/password_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/farms/data/farms_repository.dart';
import '../core/network/api_client.dart';
import '../features/activities/data/activities_repository.dart';
import '../features/activities/data/reminder_coordinator.dart';
import '../features/activities/presentation/activities_view_model.dart';
import '../features/activities/presentation/activity_screens.dart';
import '../features/cycles/data/cycles_repository.dart';
import '../features/harvests/data/harvest_repository.dart';
import '../features/harvests/presentation/harvest_view_model.dart';
import '../features/harvests/presentation/harvest_editor.dart';
import '../features/harvests/presentation/harvest_screen.dart';
import '../features/harvests/presentation/loss_screen.dart';
import '../features/expenses/data/expense_repository.dart';
import '../features/expenses/presentation/expense_view_model.dart';
import '../features/expenses/presentation/expense_screen.dart';
import '../features/expenses/presentation/expense_editor.dart';
import '../features/expenses/presentation/crop_share_screen.dart';
import '../features/cycles/presentation/cycles_view_model.dart';
import '../features/cycles/presentation/cycle_screen.dart';
import '../features/cycles/presentation/cycle_editor.dart';
import '../features/farms/presentation/farm_editor.dart';
import '../features/farms/presentation/farm_screens.dart';
import '../features/farms/presentation/farms_view_model.dart';
import '../l10n/app_localizations.dart';
import 'session_controller.dart';
import '../features/reports/data/report_repository.dart';
import '../features/reports/presentation/report_view_model.dart';
import '../features/reports/presentation/report_screen.dart';
import '../features/reports/presentation/advice_screen.dart';
import '../features/home/data/dashboard_repository.dart';
import '../features/home/presentation/dashboard_view_model.dart';
import '../features/sales/data/sale_repository.dart';
import '../features/sales/presentation/sale_view_model.dart';
import '../features/sales/presentation/sale_screens.dart';
import '../features/sales/data/comparison_repository.dart';
import '../features/sales/presentation/comparison_view_model.dart';
import '../features/sales/presentation/comparison_screen.dart';
import '../features/marketplace/data/market_repository.dart';
import '../features/marketplace/presentation/crop_listing_editor.dart';
import '../features/marketplace/presentation/listing_detail.dart';
import '../features/marketplace/presentation/enquiry_screen.dart';
import '../features/marketplace/presentation/offer_screens.dart';
import '../features/marketplace/presentation/market_screens.dart';
import '../features/marketplace/presentation/market_view_model.dart';

Widget _knowledge(BuildContext context, {int? id}) {
  final session = context.read<SessionController>();
  return ChangeNotifierProvider(
    create: (c) => KnowledgeViewModel(
      KnowledgeRepository(c.read<ApiClient>()),
      session.language,
      session.handleProtectedFailure,
      id: id,
    )..load(),
    child: const FarmDesign(child: KnowledgeScreen()),
  );
}

Widget _market(Widget child) => ChangeNotifierProvider(
  create: (c) => MarketViewModel(MarketRepository(c.read<ApiClient>())),
  child: FarmDesign(child: child),
);

GoRouter createRouter(SessionController session) => GoRouter(
  initialLocation: '/session',
  refreshListenable: session,
  redirect: (_, state) {
    final path = state.uri.path;
    if (session.status == SessionStatus.checking ||
        session.status == SessionStatus.offline) {
      return path == '/session' ? null : '/session';
    }
    const public = {'/login', '/register', '/recovery'};
    if (session.status == SessionStatus.signedOut) {
      return public.contains(path) ? null : '/login';
    }
    if (session.account!.mustChangePassword) {
      return path == '/change-password' ? null : '/change-password';
    }
    if (path == '/session' || public.contains(path)) return '/home';
    if ((path.startsWith('/sales') || path.startsWith('/sale-cycles')) &&
        session.account!.role != AccountRole.farmer) {
      return '/home';
    }
    if ((path == '/farm' ||
            path.startsWith('/farm/') ||
            path == '/activities' ||
            path.startsWith('/activities/')) &&
        session.account!.role != AccountRole.farmer) {
      return '/home';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/crop-advice',
      redirect: (_, _) =>
          session.account?.role == AccountRole.farmer ? null : '/home',
      builder: (c, _) => ChangeNotifierProvider(
        create: (_) => AdviceViewModel(ReportRepository(c.read<ApiClient>())),
        child: const FarmDesign(child: AdviceScreen()),
      ),
    ),
    for (final suffix in ['summary', 'closure'])
      GoRoute(
        path: '/crop-reports/:cycle/$suffix',
        redirect: (_, _) =>
            session.account?.role == AccountRole.farmer ? null : '/home',
        builder: (c, s) => ChangeNotifierProvider(
          create: (_) => ReportViewModel(ReportRepository(c.read<ApiClient>())),
          child: FarmDesign(
            child: ReportScreen(
              int.tryParse(s.pathParameters['cycle']!) ?? 0,
              checklist: suffix == 'closure',
            ),
          ),
        ),
      ),
    for (final path in [
      '/sales',
      '/sales/:sale',
      '/sales/:sale/correct',
      '/sale-cycles/:cycle',
      '/sale-cycles/:cycle/new',
      '/sale-cycles/:cycle/expenses/:expense',
    ])
      GoRoute(
        path: path,
        builder: (c, s) => ChangeNotifierProvider(
          create: (_) => SaleViewModel(SaleRepository(c.read<ApiClient>())),
          child: FarmDesign(
            child: SaleScreen(
              cycle: int.tryParse(s.pathParameters['cycle'] ?? ''),
              sale: int.tryParse(s.pathParameters['sale'] ?? ''),
              expense: int.tryParse(s.pathParameters['expense'] ?? ''),
              offer: int.tryParse(s.uri.queryParameters['offer'] ?? ''),
              create: path.endsWith('/new'),
              correcting: path.endsWith('/correct'),
            ),
          ),
        ),
      ),
    GoRoute(
      path: '/marketplace/listing/:id/compare',
      redirect: (_, _) =>
          session.account?.role == AccountRole.farmer ? null : '/home',
      builder: (c, s) => ChangeNotifierProvider(
        create: (_) => ComparisonViewModel(
          ComparisonRepository(c.read<ApiClient>()),
          int.tryParse(s.pathParameters['id']!) ?? 0,
        ),
        child: const FarmDesign(child: ComparisonScreen()),
      ),
    ),
    GoRoute(
      path: '/offers',
      builder: (_, s) =>
          _market(OfferHub(listing: s.uri.queryParameters['listing'] ?? '')),
    ),
    GoRoute(
      path: '/offers/:id',
      builder: (_, s) =>
          _market(OfferHub(id: int.tryParse(s.pathParameters['id']!) ?? 0)),
    ),
    GoRoute(
      path: '/notifications',
      builder: (_, _) => _market(const OfferHub(notifications: true)),
    ),
    GoRoute(
      path: '/marketplace/listing/:id/offer',
      builder: (_, s) =>
          _market(OfferEditor(int.tryParse(s.pathParameters['id']!) ?? 0)),
    ),
    GoRoute(
      path: '/enquiries',
      builder: (_, _) => _market(const EnquiryScreen()),
    ),
    GoRoute(
      path: '/enquiries/:id',
      builder: (_, s) => _market(
        EnquiryScreen(enquiry: int.tryParse(s.pathParameters['id']!) ?? 0),
      ),
    ),
    GoRoute(
      path: '/marketplace/listing/:id/enquire',
      builder: (_, s) => _market(
        EnquiryScreen(listing: int.tryParse(s.pathParameters['id']!) ?? 0),
      ),
    ),
    GoRoute(
      path: '/marketplace/listing/:id',
      builder: (_, s) =>
          _market(ListingDetail(int.tryParse(s.pathParameters['id']!) ?? 0)),
    ),
    GoRoute(
      path: '/listings/editor',
      builder: (_, s) => _market(
        session.account?.role == AccountRole.farmer
            ? CropListingEditor(row: s.extra as MarketListing?)
            : MarketFormScreen.editor(listing: s.extra as MarketListing?),
      ),
    ),
    GoRoute(
      path: '/reports/:type/:id',
      builder: (c, s) {
        final id = int.tryParse(s.pathParameters['id']!);
        if (id == null ||
            !{'listing', 'offer', 'user'}.contains(s.pathParameters['type'])) {
          return const InvalidReportTarget();
        }
        return _market(
          MarketFormScreen.report(type: s.pathParameters['type'], id: id),
        );
      },
    ),
    for (final suffix in [
      '',
      '/new',
      '/:expense/edit',
      '/:expense/shares',
      '/:expense',
    ])
      GoRoute(
        path: '/farm/:farmId/fields/:fieldId/cycles/:cycleId/expenses$suffix',
        pageBuilder: (c, s) {
          final params = s.pathParameters,
              f = int.tryParse(params['farmId']!),
              p = int.tryParse(params['fieldId']!),
              cycle = int.tryParse(params['cycleId']!),
              id = int.tryParse(params['expense'] ?? '');
          if (f == null ||
              p == null ||
              cycle == null ||
              (params.containsKey('expense') && id == null)) {
            return MaterialPage(
              key: s.pageKey,
              child: Scaffold(
                body: Center(
                  child: Text(AppLocalizations.of(c).checkFarmValue),
                ),
              ),
            );
          }
          final path = '/farm/$f/fields/$p/cycles/$cycle/expenses';
          return _farmPage(
            c,
            s,
            ChangeNotifierProvider(
              create: (ctx) => ExpenseViewModel(
                ExpenseRepository(
                  ctx.read<ApiClient>(),
                  '/farms/$f/fields/$p/cycles/$cycle/expenses',
                ),
                ctx.read<SessionController>().handleProtectedFailure,
              ),
              child: FarmDesign(
                child: suffix == '/new' || suffix.endsWith('/edit')
                    ? ExpenseEditor(id: id)
                    : suffix.endsWith('/shares')
                    ? CropShareScreen(id: id!)
                    : ExpenseScreen(path: path, cycle: cycle, id: id),
              ),
            ),
          );
        },
      ),
    for (final suffix in [
      '',
      '/new',
      '/:batch/edit',
      '/:batch/losses',
      '/:batch',
    ])
      GoRoute(
        path: '/farm/:farmId/fields/:fieldId/cycles/:cycleId/harvests$suffix',
        pageBuilder: (c, s) {
          final params = s.pathParameters;
          final farm = int.tryParse(params['farmId']!);
          final field = int.tryParse(params['fieldId']!);
          final cycle = int.tryParse(params['cycleId']!);
          final batch = int.tryParse(params['batch'] ?? '');
          if (farm == null ||
              field == null ||
              cycle == null ||
              (params.containsKey('batch') && batch == null)) {
            return MaterialPage(
              key: s.pageKey,
              child: Scaffold(
                body: Center(
                  child: Text(AppLocalizations.of(c).checkFarmValue),
                ),
              ),
            );
          }
          final path = '/farm/$farm/fields/$field/cycles/$cycle/harvests';
          return _farmPage(
            c,
            s,
            ChangeNotifierProvider(
              create: (context) => HarvestViewModel(
                HarvestRepository(
                  context.read<ApiClient>(),
                  '/farms/$farm/fields/$field/cycles/$cycle/harvests',
                ),
                context.read<SessionController>().handleProtectedFailure,
              ),
              child: FarmDesign(
                child: suffix == '/new' || suffix.endsWith('/edit')
                    ? HarvestEditor(id: batch)
                    : suffix.endsWith('/losses')
                    ? LossScreen(batch: batch!)
                    : HarvestScreen(path: path, id: batch),
              ),
            ),
          );
        },
      ),
    GoRoute(
      path: '/activities',
      pageBuilder: (c, s) =>
          _farmPage(c, s, _activityView(const ActivityCalendar())),
    ),
    GoRoute(
      path: '/activities/:activity',
      builder: (c, s) {
        final id = int.tryParse(s.pathParameters['activity']!);
        return id == null
            ? Scaffold(
                body: Center(
                  child: Text(AppLocalizations.of(c).checkFarmValue),
                ),
              )
            : _activityView(ActivityScreen(id: id));
      },
    ),
    for (final create in [true, false])
      GoRoute(
        path:
            '/farm/:farmId/fields/:fieldId/cycles/:cycleId/calendar${create ? '/new' : ''}',
        pageBuilder: (c, s) {
          final f = int.tryParse(s.pathParameters['farmId']!),
              p = int.tryParse(s.pathParameters['fieldId']!),
              id = int.tryParse(s.pathParameters['cycleId']!);
          if (f == null || p == null || id == null) {
            return MaterialPage(
              key: s.pageKey,
              child: Scaffold(
                body: Center(
                  child: Text(AppLocalizations.of(c).checkFarmValue),
                ),
              ),
            );
          }
          final path = '/farm/$f/fields/$p/cycles/$id/calendar/new';
          final child = _activityView(
            create
                ? ActivityScreen(farm: f, field: p, cycle: id)
                : ActivityCalendar(
                    cycle: id,
                    createPath: s.uri.queryParameters['readonly'] == '1'
                        ? null
                        : path,
                  ),
          );
          return create
              ? MaterialPage(key: s.pageKey, child: child)
              : _farmPage(c, s, child);
        },
      ),
    for (final suffix in ['', '/new', '/:cycleId/edit', '/:cycleId'])
      GoRoute(
        path: '/farm/:farmId/fields/:fieldId/cycles$suffix',
        pageBuilder: (context, state) {
          final f = int.tryParse(state.pathParameters['farmId']!);
          final p = int.tryParse(state.pathParameters['fieldId']!);
          final raw = state.pathParameters['cycleId'],
              id = int.tryParse(raw ?? '');
          if (f == null || p == null || (raw != null && id == null)) {
            return MaterialPage(
              key: state.pageKey,
              child: Scaffold(
                body: Center(
                  child: Text(AppLocalizations.of(context).checkFarmValue),
                ),
              ),
            );
          }
          final path = '/farm/$f/fields/$p/cycles';
          final child = ChangeNotifierProvider(
            create: (c) => CyclesViewModel(
              CyclesRepository(c.read<ApiClient>(), f, p),
              c.read<SessionController>().handleProtectedFailure,
            ),
            child: suffix.endsWith('/edit') || suffix == '/new'
                ? FarmDesign(child: CycleEditor(id: id))
                : CycleScreen(
                    path: path,
                    id: id,
                    readOnly: state.uri.queryParameters['readonly'] == '1',
                  ),
          );
          return suffix == '/:cycleId'
              ? _farmPage(context, state, child)
              : MaterialPage(key: state.pageKey, child: child);
        },
      ),
    GoRoute(
      path: '/knowledge/:id',
      builder: (context, state) => _knowledge(
        context,
        id: int.tryParse(state.pathParameters['id']!) ?? 0,
      ),
    ),
    GoRoute(path: '/session', builder: (_, _) => const _SessionScreen()),
    GoRoute(path: '/login', builder: (_, _) => _form(const LoginScreen())),
    GoRoute(path: '/register', builder: (_, _) => _form(const AccountScreen())),
    GoRoute(
      path: '/recovery',
      builder: (_, _) => _form(const PasswordScreen(recovery: true)),
    ),
    GoRoute(
      path: '/change-password',
      builder: (_, _) => _form(const PasswordScreen()),
    ),
    ShellRoute(
      builder: (_, state, child) =>
          DashboardScaffold(currentPath: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: '/home',
          builder: (c, _) => ChangeNotifierProvider(
            create: (_) =>
                DashboardViewModel(DashboardRepository(c.read<ApiClient>())),
            child: const HomeScreen(),
          ),
        ),
        GoRoute(
          path: '/farm',
          builder: (_, _) => _farmView(const FarmScreen()),
        ),
        for (final path in ['/marketplace', '/listings'])
          GoRoute(
            path: path,
            builder: (_, _) => _market(
              MarketIndexScreen(key: ValueKey(path), mine: path == '/listings'),
            ),
          ),
        GoRoute(
          path: '/knowledge',
          builder: (context, _) => _knowledge(context),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, _) {
            final account = context.read<SessionController>().account;
            if (account == null) return const SizedBox.shrink();
            return _form(
              AccountScreen(key: ValueKey(account.id), account: account),
            );
          },
        ),
      ],
    ),
    GoRoute(
      path: '/farm/new',
      builder: (_, _) => _farmView(const FarmEditor()),
    ),
    GoRoute(
      path: '/farm/:farmId',
      builder: (_, s) => _farmRoute(s, (f, _) => FarmScreen(farmId: f)),
    ),
    GoRoute(
      path: '/farm/:farmId/edit',
      builder: (_, s) => _farmRoute(s, (f, _) => FarmEditor(farmId: f)),
    ),
    GoRoute(
      path: '/farm/:farmId/fields/new',
      builder: (_, s) =>
          _farmRoute(s, (f, _) => FarmEditor(farmId: f, isField: true)),
    ),
    GoRoute(
      path: '/farm/:farmId/fields/:fieldId',
      builder: (_, s) =>
          _farmRoute(s, (f, p) => FarmScreen(farmId: f, fieldId: p)),
    ),
    GoRoute(
      path: '/farm/:farmId/fields/:fieldId/edit',
      builder: (_, s) => _farmRoute(
        s,
        (f, p) => FarmEditor(farmId: f, fieldId: p, isField: true),
      ),
    ),
  ],
);

Page<void> _farmPage(BuildContext context, GoRouterState state, Widget child) {
  final duration = FarmMotion.duration(context, FarmMotion.page);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (c, animation, secondary, child) => FadeTransition(
      opacity: animation.drive(CurveTween(curve: FarmMotion.curve)),
      child: child,
    ),
  );
}

Widget _farmRoute(GoRouterState state, Widget Function(int, int?) build) {
  final farmId = int.tryParse(state.pathParameters['farmId'] ?? '');
  final rawField = state.pathParameters['fieldId'];
  final fieldId = int.tryParse(rawField ?? '');
  if (farmId == null ||
      farmId <= 0 ||
      (rawField != null && (fieldId == null || fieldId <= 0))) {
    return Builder(
      builder: (context) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(AppLocalizations.of(context).checkFarmValue)),
      ),
    );
  }
  return _farmView(build(farmId, fieldId));
}

Widget _activityView(Widget screen) => ChangeNotifierProvider(
  create: (c) => ActivitiesViewModel(
    c.read<ActivitiesRepository>(),
    c.read<ReminderCoordinator>(),
    c.read<SessionController>().handleProtectedFailure,
  ),
  child: FarmDesign(child: screen),
);

Widget _farmView(Widget screen) => ChangeNotifierProvider(
  create: (context) => FarmsViewModel(
    context.read<FarmsRepository>(),
    context.read<SessionController>().handleProtectedFailure,
  ),
  child: FarmDesign(child: screen),
);

Widget _form(Widget child) => ChangeNotifierProvider<FormViewModel>(
  create: (context) => FormViewModel(
    context.read<SessionController>(),
    context.read<AuthRepository>(),
  ),
  child: child,
);

class _SessionScreen extends StatelessWidget {
  const _SessionScreen();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final l10n = AppLocalizations.of(context);
    final failure = session.restoreError;
    return Scaffold(
      appBar: AppBar(title: const Text('AgriVision360')),
      body: FormColumn(
        children: [
          if (failure == null) ...[
            const LinearProgressIndicator(),
            Text(l10n.connecting),
          ] else ...[
            Text(requestError(l10n, failure)),
            FilledButton(onPressed: session.restore, child: Text(l10n.retry)),
          ],
        ],
      ),
    );
  }
}
