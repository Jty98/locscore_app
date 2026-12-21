import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/address_suggestion.dart';
import '../../domain/entities/place_query.dart';
import '../../presentation/favorites/favorites_notifier.dart';
import '../../presentation/multi/compare_tray_notifier.dart';
import '../../presentation/search/full_address.dart';
import '../../presentation/search/search_notifier.dart';
import '../../util/lat_lng.dart';
import '../map/layer_circles.dart';
import '../widgets/map_layers_ui.dart';
import '../map/place_map.dart';
import '../router.dart';
import '../widgets/place_actions.dart';
import '../widgets/place_number.dart';
import '../widgets/section_card.dart';

/// 찾기: 좁은 화면은 지도가 화면 전체이고 주소 검색·업종 알약·버튼이 지도 위에 떠 있다. 검색 중에는 지도 위를 덮는 후보 목록.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> with LayerCircles {
  final _text = TextEditingController();
  final _focus = FocusNode();
  LatLng _center = LatLng.seoulCityHall;
  LatLng? _picked;

  /// 내 위치(파란 점). 위치를 받은 적이 있을 때만.
  LatLng? _me;

  /// 값이 바뀌면 지도가 [_center] 로 부드럽게 돌아간다("핀으로 이동").
  int _recenter = 0;

  /// 사용자가 이미 지도를 만졌으면(누름·내 위치) 시작 위치로 덮어쓰지 않는다.
  bool _userMoved = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {})); // 검색 중에는 지도 대신 후보 목록
    // 첫 화면이 뜬 뒤 내 위치로 지도 중심을 옮긴다(권한이 없거나 실패하면 서울시청 그대로).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = await ref.read(searchProvider.notifier).initialCenter();
      if (!mounted || p == null) return;
      setState(() {
        _me = p;
        if (!_userMoved) _center = p;
      });
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  SearchNotifier get _n => ref.read(searchProvider.notifier);

  void _open(PlaceQuery place, {LatLng? position}) {
    if (ref.read(searchProvider).multiMode) {
      final r = ref
          .read(compareTrayProvider.notifier)
          .add(place, position: position);
      if (place is AddressQuery) _n.remember(place.address);
      _n.clearSuggestions();
      if (place is AddressQuery) _text.clear();
      _focus.unfocus(); // 지도로 돌아가 담긴 수를 보여 준다
      setState(() => _picked = null);
      showTraySnack(context, ref, r);
      return;
    }
    if (place is AddressQuery) _n.remember(place.address);
    _n.clearSuggestions();
    _focus.unfocus();
    // 늘 자리 화면으로(지도·즐겨찾기·비교 담기가 거기 있다). 내 업종을 정했으면 그 결과가 맨 위에 나온다.
    context.push(compareLocation(place));
  }

  Future<void> _submitText() async {
    final a = _text.text.trim();
    if (a.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('도로명주소를 건물번호까지 입력해 주세요. 예: 서울특별시 중구 세종대로 110'),
        ),
      );
      return;
    }
    // "명동8나길 51"처럼 시·구 없이 친 주소는 도움말 후보가 하나뿐이면 전체 주소로 바꿔 보낸다.
    final full = await ref.read(fullAddressProvider)(a);
    if (!mounted) return;
    if (full != a) _text.text = full;
    _open(AddressQuery(full));
  }

  void _pickSuggestion(AddressSuggestion s) {
    if (s.hasBuildingNumber) {
      _text.text = s.address;
      _open(AddressQuery(s.address));
      return;
    }
    // 도로명까지만 — 건물번호를 더 치게 한다.
    final v = '${s.address} ';
    _text.value = TextEditingValue(
      text: v,
      selection: TextSelection.collapsed(offset: v.length),
    );
    _n.onQueryChanged(v);
    _focus.requestFocus();
  }

  Future<void> _locate() async {
    final p = await _n.locateMe();
    if (!mounted) return;
    if (p == null) {
      final msg = ref.read(searchProvider).locationError;
      if (msg != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
      return;
    }
    setState(() {
      _userMoved = true;
      _me = p;
      _center = p;
      _picked = p;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(searchProvider);
    final t = Theme.of(context).textTheme;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (wide) {
      // 넓은 화면: 왼쪽에 검색·업종, 오른쪽 전부 지도.
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppTheme.seed,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              const Text('입지점수'),
            ],
          ),
          actions: [..._actions(), const SizedBox(width: 4)],
        ),
        body: Row(
          children: [
            SizedBox(
              width: 440,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(
                    s.multiMode ? '비교할 자리를 추가해 주세요' : '어디에 가게를 열 계획인가요?',
                    style: t.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  _modeToggle(s),
                  const SizedBox(height: 12),
                  _field(s, searching: false),
                  _panel(s),
                  if (s.multiMode) ...[
                    const SizedBox(height: 12),
                    const _TrayPanel(),
                  ],
                  const SizedBox(height: 16),
                  Text('업종', style: t.titleSmall),
                  const SizedBox(height: 8),
                  _BizPicker(
                    selected: s.bizCode,
                    onSelected: _n.selectBiz,
                    wrap: true,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 20, 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  child: _map(context, wide: true),
                ),
              ),
            ),
          ],
        ),
      );
    }
    // 좁은 화면: 지도가 화면 전체. 검색·업종·버튼은 지도 위에 떠 있다(지도 앱처럼).
    final searching = _focus.hasFocus;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Positioned.fill(
              child: _map(context, wide: false, searching: searching),
            ),
            if (searching)
              const Positioned.fill(child: ColoredBox(color: AppTheme.bg)),
            Positioned.fill(
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: _searchBar(s, searching: searching),
                    ),
                    if (searching)
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.fromLTRB(
                            12,
                            0,
                            12,
                            16 + MediaQuery.viewInsetsOf(context).bottom,
                          ),
                          children: [_panel(s)],
                        ),
                      )
                    else
                      SizedBox(
                        height: 48,
                        child: _BizPicker(
                          selected: s.bizCode,
                          onSelected: _n.selectBiz,
                          lead: _modeChip(s),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions() {
    final favCount = ref.watch(favoritesProvider).value?.length ?? 0;
    return [
      IconButton(
        tooltip: '즐겨찾기',
        visualDensity: VisualDensity.compact,
        icon: Badge.count(
          count: favCount,
          isLabelVisible: favCount > 0,
          child: const Icon(Icons.star_outline_rounded),
        ),
        onPressed: () => context.push(LocscorePaths.favorites),
      ),
      IconButton(
        tooltip: '서비스 안내',
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.info_outline_rounded),
        onPressed: () => context.push(LocscorePaths.about),
      ),
    ];
  }

  /// 지도 위에 뜬 검색 칸: 검색 · 주소 · (즐겨찾기 · 안내).
  Widget _searchBar(SearchState s, {required bool searching}) => Material(
    color: Colors.white,
    elevation: searching ? 0 : 3,
    shadowColor: Colors.black38,
    borderRadius: BorderRadius.circular(14),
    child: Row(
      children: [
        Expanded(child: _field(s, searching: searching, floating: true)),
        if (!searching) ..._actions(),
        const SizedBox(width: 2),
      ],
    ),
  );

  /// 한 곳 분석 ↔ 여러 곳 비교. 지도 위에서는 켜고 끄는 알약 하나.
  Widget _modeChip(SearchState s) => FilterChip(
    avatar: s.multiMode
        ? null
        : const Icon(Icons.compare_arrows_rounded, size: 18),
    label: const Text('여러 곳 비교'),
    selected: s.multiMode,
    elevation: 2,
    shadowColor: Colors.black38,
    backgroundColor: Colors.white,
    onSelected: (on) {
      _n.setMultiMode(on);
      setState(() => _picked = null);
    },
  );

  Widget _modeToggle(SearchState s) => SizedBox(
    width: double.infinity,
    child: SegmentedButton<bool>(
      segments: const [
        ButtonSegment(
          value: false,
          icon: Icon(Icons.place_outlined, size: 18),
          label: Text('한 곳 분석'),
        ),
        ButtonSegment(
          value: true,
          icon: Icon(Icons.compare_arrows_rounded, size: 18),
          label: Text('여러 곳 비교'),
        ),
      ],
      selected: {s.multiMode},
      showSelectedIcon: false,
      onSelectionChanged: (v) {
        _n.setMultiMode(v.first);
        setState(() => _picked = null);
      },
    ),
  );

  Widget _field(
    SearchState s, {
    required bool searching,
    bool floating = false,
  }) => TextField(
    controller: _text,
    focusNode: _focus,
    textInputAction: TextInputAction.search,
    style: Theme.of(context).textTheme.bodyLarge,
    decoration: InputDecoration(
      hintText: '주소 검색 (예: 세종대로 110)',
      fillColor: Colors.white,
      filled: !floating,
      border: floating ? InputBorder.none : null,
      enabledBorder: floating ? InputBorder.none : null,
      focusedBorder: floating ? InputBorder.none : null,
      prefixIcon: searching
          ? IconButton(
              tooltip: '검색 닫기',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () {
                _focus.unfocus();
                _n.clearSuggestions();
              },
            )
          : const Icon(Icons.search_rounded, color: AppTheme.ink3),
      suffixIcon: s.loadingSuggestions
          ? const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : (_text.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '지우기',
                    icon: const Icon(
                      Icons.cancel_rounded,
                      color: AppTheme.ink3,
                      size: 20,
                    ),
                    onPressed: () {
                      _text.clear();
                      _n.onQueryChanged('');
                      setState(() {});
                    },
                  )),
    ),
    onChanged: (v) {
      _n.onQueryChanged(v);
      setState(() {});
    },
    onSubmitted: (_) => _submitText(),
  );

  /// 검색 후보 · 이 주소 보기 · 최근 찾은 주소.
  Widget _panel(SearchState s) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.suggestError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Caption(s.suggestError!),
          ),
        if (s.suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final item in s.suggestions)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      item.hasBuildingNumber
                          ? Icons.place_rounded
                          : Icons.signpost_outlined,
                      size: 20,
                    ),
                    title: Text(item.address, style: t.bodyMedium),
                    subtitle: item.hasBuildingNumber
                        ? null
                        : const Text('건물번호까지 입력해 주세요'),
                    onTap: () => _pickSuggestion(item),
                  ),
              ],
            ),
          ),
        ],
        if (_text.text.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _submitText,
            child: Text(s.multiMode ? '이 주소 추가' : '이 주소 분석하기'),
          ),
        ],
        if (s.suggestions.isEmpty && s.recent.isNotEmpty) ...[
          SectionHeader(
            '최근 검색한 주소',
            trailing: TextButton(
              onPressed: _n.clearRecent,
              child: const Text('전체 삭제'),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < s.recent.length; i++) ...[
                  if (i > 0) const Divider(indent: 56),
                  ListTile(
                    leading: const Icon(Icons.history_rounded),
                    title: Text(
                      s.recent[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      _text.text = s.recent[i];
                      _open(AddressQuery(s.recent[i]));
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _showTray() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: _TrayPanel(inSheet: true),
      ),
    ),
  );

  /// [wide] 가 아니면 화면 전체 지도 — 위 검색 칸·업종 줄 아래로 버튼을 내리고, 아래는 안전 영역을 띄운다.
  Widget _map(
    BuildContext context, {
    required bool wide,
    bool searching = false,
  }) {
    final s = ref.watch(searchProvider);
    final multi = s.multiMode;
    final tray = ref.watch(compareTrayProvider);
    final pins = multi
        ? [
            for (var i = 0; i < tray.length; i++)
              if (tray[i].position != null)
                MapPin(tray[i].position!, '${i + 1}'),
          ]
        : const <MapPin>[];
    final circles = watchCircleSpecs();
    // 방금 고른 자리가 먼저, 없으면 비교 목록의 마지막 핀.
    final pinTarget = _picked ?? (pins.isEmpty ? null : pins.last.position);
    final pad = MediaQuery.paddingOf(context);
    // 좁은 화면: 상태 표시줄 + 검색 칸(8+48) + 업종 줄(48) 아래부터.
    final top = wide ? 10.0 : pad.top + 8 + 48 + 48 + 4;
    final bottom = wide ? 12.0 : pad.bottom + 16;
    return Stack(
      children: [
        Positioned.fill(
          child: PlaceMap(
            center: _center,
            recenter: _recenter,
            myLocation: _me,
            marker: _picked,
            pins: pins,
            circles: circles,
            onCircleTap: (id) => onLayerCircleTap(id, (c) {
              setState(() {
                _userMoved = true;
                _picked = c;
              });
              _open(CoordQuery(c), position: c);
            }),
            onViewport: onViewport,
            onTap: (p) => setState(() {
              _userMoved = true;
              _picked = p;
            }),
          ),
        ),
        if (!searching) ...[
          Positioned(
            top: top + 2,
            left: 10,
            right: 10,
            child: const LayerStatusBar(),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: bottom,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 내 위치·레이어: 지도 앱처럼 오른쪽 아래. 아래 안내·버튼과 같은 묶음이라 자리를 고르면 함께 올라간다.
                Align(
                  alignment: Alignment.centerRight,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      MapRoundButton(
                        icon: s.locating
                            ? Icons.hourglass_empty_rounded
                            : Icons.my_location_rounded,
                        tooltip: '내 위치',
                        onPressed: s.locating ? () {} : _locate,
                      ),
                      // 찍어 둔 핀으로 돌아가기. 여러 개면 가장 마지막에 찍은 핀.
                      if (pinTarget != null) ...[
                        const SizedBox(height: 8),
                        MapRoundButton(
                          icon: Icons.place_rounded,
                          tooltip: '핀으로 이동',
                          onPressed: () => setState(() {
                            _userMoved = true;
                            _center = pinTarget;
                            _recenter++;
                          }),
                        ),
                      ],
                      const SizedBox(height: 8),
                      const LayerButton(),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (multi && !wide) ...[
                  _TrayBar(onOpen: _showTray),
                  const SizedBox(height: 8),
                ],
                // 안내 알약 ↔ 분석 버튼이 바뀔 때 높이가 부드럽게 변해, 위의 버튼 묶음이 미끄러지듯 올라간다.
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.bottomCenter,
                  child: _picked == null
                      ? Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.ink.withValues(alpha: 0.82),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.touch_app_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  multi
                                      ? '지도를 눌러 비교할 자리를 추가하세요'
                                      : '지도를 눌러 자리를 선택하세요',
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () =>
                                _open(CoordQuery(_picked!), position: _picked),
                            icon: Icon(
                              multi
                                  ? Icons.playlist_add_rounded
                                  : Icons.place_rounded,
                            ),
                            label: Text(
                              multi
                                  ? '이 자리를 비교에 추가 (${tray.length + 1}번)'
                                  : '선택한 자리 분석하기',
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// 업종 고르기. 좁은 화면은 가로로 미는 한 줄, 넓은 화면은 여러 줄([wrap]).
class _BizPicker extends ConsumerWidget {
  const _BizPicker({
    required this.selected,
    required this.onSelected,
    this.wrap = false,
    this.lead,
  });

  /// 줄 맨 앞에 둘 알약(지도 위: 여러 곳 비교 토글).
  final Widget? lead;

  final String? selected;
  final void Function(String?) onSelected;
  final bool wrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final types = ref.watch(bizTypesProvider);
    return types.when(
      data: (list) {
        // 지도 위(한 줄)에서는 흰 바탕에 그림자를 줘 지도와 구분한다. 고른 업종을 다시 누르면 선택 해제.
        final chips = [
          ?lead,
          if (!wrap)
            // 알약이 무엇을 고르는지: 지도 위에서도 읽히게 어두운 바탕의 작은 이름표.
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.ink.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '내 업종',
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: Colors.white),
                ),
              ),
            ),
          if (wrap) ...[
            Center(
              child: Text(
                '내 업종',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: AppTheme.ink2),
              ),
            ),
            ChoiceChip(
              label: const Text('선택 안 함'),
              selected: selected == null,
              onSelected: (_) => onSelected(null),
            ),
          ],
          for (final b in list)
            ChoiceChip(
              label: Text(b.name),
              selected: selected == b.code,
              elevation: wrap ? null : 2,
              shadowColor: wrap ? null : Colors.black38,
              backgroundColor: wrap ? null : Colors.white,
              tooltip: wrap ? null : '내 업종으로 ${b.name}',
              onSelected: (on) => onSelected(on ? b.code : null),
            ),
        ];
        if (wrap) return Wrap(spacing: 6, runSpacing: 6, children: chips);
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          itemCount: chips.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) => chips[i],
        );
      },
      loading: () => const Center(child: LinearProgressIndicator()),
      error: (e, _) => Row(
        children: [
          const SizedBox(width: 16),
          const Expanded(child: Caption('업종 목록을 불러오지 못했어요.')),
          TextButton(
            onPressed: () => ref.invalidate(bizTypesProvider),
            child: const Text('다시 시도'),
          ),
        ],
      ),
    );
  }
}

/// 지도 위 한 줄: 담은 자리 수 + 바로 비교. 누르면 목록 창.
class _TrayBar extends ConsumerWidget {
  const _TrayBar({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tray = ref.watch(compareTrayProvider);
    final biz = ref.watch(searchProvider.select((s) => s.bizCode));
    final t = Theme.of(context).textTheme;
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Row(
            children: [
              const Icon(
                Icons.format_list_numbered_rounded,
                size: 20,
                color: AppTheme.seed,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '비교할 자리 (${tray.length}/${CompareTrayNotifier.max})',
                  style: t.titleSmall,
                ),
              ),
              if (tray.length >= 2)
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () => context.push(
                    multiLocation([
                      for (final t in tray)
                        (query: t.query, name: t.nameForLink),
                    ], biz: biz),
                  ),
                  child: const Text('비교하기'),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    '목록 ›',
                    style: t.labelLarge?.copyWith(color: AppTheme.ink2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 비교에 담은 자리 목록 + 즐겨찾기에서 추가 + 비교하기.
class _TrayPanel extends ConsumerWidget {
  const _TrayPanel({this.inSheet = false});

  /// 아래에서 올라온 창 안인가(비교하러 갈 때 창을 닫는다).
  final bool inSheet;

  Future<void> _fromFavorites(BuildContext context, WidgetRef ref) async {
    final favs = await ref.read(favoritesProvider.future);
    if (!context.mounted) return;
    if (favs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('즐겨찾기한 자리가 없어요. 자리 분석 화면의 별 버튼으로 추가할 수 있어요.'),
        ),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final tray = ref.watch(compareTrayProvider);
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('즐겨찾기에서 추가'),
              ),
              for (final f in favs)
                CheckboxListTile(
                  value: tray.any((t) => t.query.key == f.id),
                  title: Text(f.name),
                  subtitle: f.region == null ? null : Text(f.region!),
                  onChanged: (on) {
                    final n = ref.read(compareTrayProvider.notifier);
                    if (on == true) {
                      if (n.add(f.query, name: f.name, position: f.position) ==
                          TrayAdd.full) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              '최대 ${CompareTrayNotifier.max}곳까지 비교할 수 있어요',
                            ),
                          ),
                        );
                      }
                    } else {
                      n.remove(f.query);
                    }
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tray = ref.watch(compareTrayProvider);
    final biz = ref.watch(searchProvider.select((s) => s.bizCode));
    return SectionCard(
      title: '비교할 자리 (${tray.length}/${CompareTrayNotifier.max})',
      trailing: tray.isEmpty
          ? null
          : TextButton(
              onPressed: ref.read(compareTrayProvider.notifier).clear,
              child: const Text('전체 삭제'),
            ),
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tray.isEmpty) const Caption('주소를 검색하거나 지도를 눌러 추가하세요.'),
          for (var i = 0; i < tray.length; i++)
            Row(
              children: [
                PlaceNumber(i + 1, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tray[i].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: '삭제',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => ref
                      .read(compareTrayProvider.notifier)
                      .remove(tray[i].query),
                ),
              ],
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _fromFavorites(context, ref),
                icon: const Icon(Icons.star_outline_rounded, size: 18),
                label: const Text('즐겨찾기에서 추가'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: tray.length >= 2
                      ? () {
                          if (inSheet) Navigator.of(context).pop();
                          context.push(
                            multiLocation([
                              for (final t in tray)
                                (query: t.query, name: t.nameForLink),
                            ], biz: biz),
                          );
                        }
                      : null,
                  child: Text(
                    tray.length >= 2 ? '${tray.length}곳 비교하기' : '2곳 이상 추가하세요',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
