import 'package:my_wellness/common/res/l10n.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/geography/data/datasources/geography_remote_datasource.dart';
import 'package:my_wellness/features/geography/domain/entities/constituency.dart';
import 'package:my_wellness/features/geography/domain/entities/county.dart';
import 'package:my_wellness/features/geography/domain/entities/sub_county.dart';
import 'package:my_wellness/features/geography/domain/entities/ward.dart';

typedef HydrateCallback =
    void Function(
      County? county,
      SubCounty? subCounty,
      Constituency? constituency,
      Ward? ward,
    );

class ProfileLocationFields extends StatefulWidget {
  const ProfileLocationFields({
    super.key,
    required this.profile,
    required this.county,
    required this.subCounty,
    required this.constituency,
    required this.ward,
    required this.onHydrate,
    required this.onCountyChanged,
    required this.onSubCountyChanged,
    required this.onConstituencyChanged,
    required this.onWardChanged,
    required this.enabled,
  });

  final HealthProfile profile;
  final County? county;
  final SubCounty? subCounty;
  final Constituency? constituency;
  final Ward? ward;
  final HydrateCallback onHydrate;
  final ValueChanged<County?> onCountyChanged;
  final ValueChanged<SubCounty?> onSubCountyChanged;
  final ValueChanged<Constituency?> onConstituencyChanged;
  final ValueChanged<Ward?> onWardChanged;
  final bool enabled;

  @override
  State<ProfileLocationFields> createState() => _ProfileLocationFieldsState();
}

class _ProfileLocationFieldsState extends State<ProfileLocationFields> {
  final _remote = getIt<GeographyRemoteDataSource>();
  List<County>? _counties;
  final _subCounties = <int, Future<List<SubCounty>>>{};
  final _constituencies = <int, Future<List<Constituency>>>{};
  final _wards = <int, Future<List<Ward>>>{};
  bool _failed = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final counties = await _remote.getCounties();
      final profile = widget.profile;
      final county = counties.firstWhereOrNull(
        (item) => item.name.toLowerCase() == profile.county?.toLowerCase(),
      );
      if (!mounted) return;
      SubCounty? subCounty;
      Constituency? constituency;
      Ward? ward;
      if (county != null) {
        await Future.wait([
          _subCounties
              .putIfAbsent(
                county.id,
                () => _remote.getSubCounties(countyId: county.id),
              )
              .then((items) {
                subCounty = items.firstWhereOrNull(
                  (item) => item.id == profile.subCounty,
                );
              }),
          _constituencies
              .putIfAbsent(
                county.id,
                () => _remote.getConstituencies(countyId: county.id),
              )
              .then((items) async {
                constituency = items.firstWhereOrNull(
                  (item) => item.id == profile.constituency,
                );
                final id = constituency?.id;
                if (id == null || profile.ward == null || !mounted) return;
                final wards = await _wards.putIfAbsent(
                  id,
                  () => _remote.getWards(constituencyId: id),
                );
                ward = wards.firstWhereOrNull(
                  (item) => item.id == profile.ward,
                );
              }),
        ]);
      }
      if (!mounted) return;
      widget.onHydrate(county, subCounty, constituency, ward);
      setState(() {
        _counties = counties;
        _loading = false;
      });
    } on Exception {
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LinearProgressIndicator();
    if (_failed) {
      return TextButton(
        onPressed: () {
          setState(() {
            _failed = false;
            _loading = true;
            _subCounties.clear();
            _constituencies.clear();
            _wards.clear();
          });
          _load();
        },
        child: Text(AppLocalizations.t(context, 'profileLocation.loadError')),
      );
    }
    final county = widget.county?.id;
    final constituency = widget.constituency?.id;
    return Column(
      children: [
        _picker<County>(
          AppLocalizations.t(context, 'profileLocation.county'),
          AppLocalizations.t(context, 'profileLocation.chooseCounty'),
          _counties ?? const <County>[],
          widget.county,
          (item) => item.name,
          widget.onCountyChanged,
        ),
        _dependent(
          label: AppLocalizations.t(context, 'profileLocation.subCounty'),
          parent: county,
          parentHint: AppLocalizations.t(
            context,
            'profileLocation.chooseCountyFirst',
          ),
          items: _subCounties,
          load: (id) => _remote.getSubCounties(countyId: id),
          selected: widget.subCounty,
          name: (item) => item.name,
          onChanged: widget.onSubCountyChanged,
        ),
        _dependent(
          label: AppLocalizations.t(context, 'profileLocation.constituency'),
          parent: county,
          parentHint: AppLocalizations.t(
            context,
            'profileLocation.chooseCountyFirst',
          ),
          items: _constituencies,
          load: (id) => _remote.getConstituencies(countyId: id),
          selected: widget.constituency,
          name: (item) => item.name,
          onChanged: widget.onConstituencyChanged,
        ),
        _dependent(
          label: AppLocalizations.t(context, 'profileLocation.ward'),
          parent: constituency,
          parentHint: AppLocalizations.t(
            context,
            'profileLocation.chooseConstituencyFirst',
          ),
          items: _wards,
          load: (id) => _remote.getWards(constituencyId: id),
          selected: widget.ward,
          name: (item) => item.name,
          onChanged: widget.onWardChanged,
        ),
      ],
    );
  }

  Widget _dependent<T>({
    required String label,
    required int? parent,
    required String parentHint,
    required Map<int, Future<List<T>>> items,
    required Future<List<T>> Function(int) load,
    required T? selected,
    required String Function(T) name,
    required ValueChanged<T?> onChanged,
  }) {
    if (parent == null) {
      return _picker<T>(label, parentHint, const [], null, name, onChanged);
    }
    return FutureBuilder<List<T>>(
      key: ValueKey((label, parent)),
      future: items.putIfAbsent(parent, () => load(parent)),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(() => items.remove(parent)),
            child: Text(
              AppLocalizations.t(context, 'profileLocation.loadAreaError', {
                'area': label.toLowerCase(),
              }),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _picker<T>(
              label,
              AppLocalizations.t(context, 'profileLocation.chooseArea', {
                'area': label.toLowerCase(),
              }),
              snapshot.data ?? [],
              selected,
              name,
              onChanged,
            ),
            if (selected != null)
              TextButton(
                onPressed: widget.enabled ? () => onChanged(null) : null,
                child: Text(
                  AppLocalizations.t(context, 'profileLocation.clearArea', {
                    'area': label.toLowerCase(),
                  }),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _picker<T>(
    String label,
    String hint,
    List<T> items,
    T? selected,
    String Function(T) name,
    ValueChanged<T?> onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: DropdownMenu<T>(
      key: ValueKey((label, selected)),
      label: Text(label),
      hintText: hint,
      menuHeight: 320,
      expandedInsets: EdgeInsets.zero,
      enableFilter: true,
      requestFocusOnTap: true,
      enabled: widget.enabled && items.isNotEmpty,
      initialSelection: selected,
      dropdownMenuEntries: [
        for (final item in items)
          DropdownMenuEntry(value: item, label: name(item)),
      ],
      onSelected: onChanged,
    ),
  );
}
