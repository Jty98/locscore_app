import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'locscore.dart';

/// 단독 앱. 모듈 자체는 locscore.dart — 다른 앱에 넣을 때는 이 파일이 필요 없다.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy(); // 웹 주소창: /place?address=… (# 없이)
  const config = LocscoreConfig.fromEnvironment();
  await Locscore.init(config);
  runApp(const LocscoreScope(config: config, child: LocscoreApp()));
}
