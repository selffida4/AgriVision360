import 'package:integration_test/integration_test.dart';

import '../test/stage_eight_flows_test.dart' show roleFlows;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  roleFlows();
}
