import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/io_client.dart';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'app/session_controller.dart';
import 'core/auth/token_storage.dart';
import 'core/network/api_client.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/farms/data/farms_repository.dart';
import 'core/device/activity_reminders.dart';
import 'features/activities/data/activities_repository.dart';
import 'features/activities/data/reminder_coordinator.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final tokens = TokenStorage();
  const evaluationCA = String.fromEnvironment('FYP_EVALUATION_CA');
  final client = evaluationCA.isEmpty
      ? http.Client()
      : IOClient(
          HttpClient(
            context: SecurityContext(withTrustedRoots: false)
              ..setTrustedCertificatesBytes(base64Decode(evaluationCA)),
          ),
        );
  const apiBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: kDebugMode ? 'http://127.0.0.1:8000/api/v1' : '',
  );
  final api = ApiClient(
    baseUrl: apiBase,
    client: client,
    token: () => tokens.token,
  );
  final auth = AuthRepository(api);

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: auth),
        Provider<ApiClient>.value(value: api),
        Provider<ActivitiesRepository>(
          create: (_) => ActivitiesRepository(api),
        ),
        ChangeNotifierProvider<ReminderCoordinator>(
          create: (c) => ReminderCoordinator(
            c.read<ActivitiesRepository>(),
            ActivityReminders(),
          ),
        ),
        Provider<FarmsRepository>(create: (_) => FarmsRepository(api)),
        ChangeNotifierProvider<SessionController>(
          create: (_) {
            final session = SessionController(auth, tokens);
            unawaited(session.restore());
            return session;
          },
        ),
      ],
      child: const AgriVisionApp(),
    ),
  );
}
