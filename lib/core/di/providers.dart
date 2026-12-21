import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/api/locscore_api.dart';
import '../../data/local/device_location.dart';
import '../../data/local/favorite_store.dart';
import '../../data/local/photo/photo_store.dart';
import '../../data/local/recent_search_store.dart';
import '../../data/local/store_area_store.dart';
import '../../data/repositories/map_repository_impl.dart';
import '../../data/repositories/score_repository_impl.dart';
import '../../domain/repositories/favorite_repository.dart';
import '../../domain/repositories/map_repository.dart';
import '../../domain/repositories/photo_repository.dart';
import '../../domain/repositories/score_repository.dart';
import '../../domain/usecases/compare_many.dart';
import '../../domain/usecases/compare_place.dart';
import '../../domain/usecases/get_area_hint.dart';
import '../../domain/usecases/get_biz_score.dart';
import '../../domain/usecases/get_biz_types.dart';
import '../../domain/usecases/get_map_circles.dart';
import '../../domain/usecases/get_nearby_better.dart';
import '../../domain/usecases/suggest_address.dart';
import '../config/app_config.dart';
import '../network/dio_client.dart';

// 의존성 연결. 시험에서는 scoreRepositoryProvider 등을 overrides 로 바꾼다.

/// 모듈 설정. 다른 앱에 넣을 때는 이 provider 를 override 한다(`LocscoreScope` 가 해 준다).
final locscoreConfigProvider = Provider<LocscoreConfig>((ref) => const LocscoreConfig.fromEnvironment());

final dioProvider = Provider<Dio>((ref) => createDio(ref.watch(locscoreConfigProvider)));

final locscoreApiProvider = Provider<LocscoreApi>((ref) => LocscoreApi(ref.watch(dioProvider)));

final scoreRepositoryProvider = Provider<ScoreRepository>((ref) => ScoreRepositoryImpl(ref.watch(locscoreApiProvider)));

final comparePlaceProvider = Provider((ref) => ComparePlace(ref.watch(scoreRepositoryProvider)));
final compareManyProvider = Provider((ref) => CompareMany(ref.watch(scoreRepositoryProvider)));
final getBizScoreProvider = Provider((ref) => GetBizScore(ref.watch(scoreRepositoryProvider)));
final getBizTypesProvider = Provider((ref) => GetBizTypes(ref.watch(scoreRepositoryProvider)));
final getAreaHintProvider = Provider((ref) => GetAreaHint(ref.watch(scoreRepositoryProvider)));
final getNearbyBetterProvider = Provider((ref) => GetNearbyBetter(ref.watch(scoreRepositoryProvider)));
final suggestAddressProvider = Provider((ref) => SuggestAddress(ref.watch(scoreRepositoryProvider)));

final recentSearchStoreProvider = Provider((ref) => RecentSearchStore(SharedPreferencesAsync()));
final storeAreaStoreProvider = Provider((ref) {
  try {
    return StoreAreaStore(SharedPreferencesAsync());
  } catch (_) {
    return StoreAreaStore(null); // 저장소 없는 환경(시험 등)
  }
});
final deviceLocationProvider = Provider((ref) => const DeviceLocation());
final favoriteRepositoryProvider = Provider<FavoriteRepository>((ref) => FavoriteStore(SharedPreferencesAsync()));
final photoRepositoryProvider = Provider<PhotoRepository>((ref) => PhotoStore(SharedPreferencesAsync()));

final mapRepositoryProvider =
    Provider<MapRepository>((ref) => MapRepositoryImpl(ref.watch(locscoreApiProvider), SharedPreferencesAsync()));
final getMapLayersProvider = Provider((ref) => GetMapLayers(ref.watch(mapRepositoryProvider)));
final getMapCirclesProvider = Provider((ref) => GetMapCircles(ref.watch(mapRepositoryProvider)));
