import 'package:flutter/widgets.dart';

import '../../domain/entities/map_layer.dart';
import '../../util/lat_lng.dart';
import 'place_map.dart' show MapCircleSpec, MapPin;

Future<void> initPlatformMap(String clientId) async {}

Widget buildPlatformMap({
  required LatLng center,
  LatLng? marker,
  List<MapPin> pins = const [],
  required double zoom,
  required void Function(LatLng) onTap,
  List<MapCircleSpec> circles = const [],
  void Function(String id)? onCircleTap,
  void Function(MapViewport)? onViewport,
  int recenter = 0,
  double focusY = 0.5,
  LatLng? myLocation,
  String? markerLabel,
  String? markerValue,
  String? markerNote,
  Color? markerColor,
  double? fitRadiusM,
  EdgeInsets fitPadding = EdgeInsets.zero,
}) =>
    const Center(child: Text('이 플랫폼은 지도를 지원하지 않아요.'));
