import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../settings/app_localizations.dart';

class SelectedAddress {
  const SelectedAddress({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String address;
  final double latitude;
  final double longitude;
}

class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({super.key, this.initialAddress});

  final SelectedAddress? initialAddress;

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  static const _tilePackageName = 'com.example.tp3_frontend';

  final _mapController = MapController();
  final _searchController = TextEditingController();
  final _client = http.Client();
  SelectedAddress? _selectedAddress;
  DateTime? _lastGeocodingRequest;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedAddress = widget.initialAddress;
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    _client.close();
    super.dispose();
  }

  Future<void> _waitForGeocodingSlot() async {
    final lastRequest = _lastGeocodingRequest;
    if (lastRequest != null) {
      final elapsed = DateTime.now().difference(lastRequest);
      if (elapsed < const Duration(seconds: 1)) {
        await Future<void>.delayed(const Duration(seconds: 1) - elapsed);
      }
    }
    _lastGeocodingRequest = DateTime.now();
  }

  Future<SelectedAddress?> _search(String query) async {
    await _waitForGeocodingSlot();
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'jsonv2',
      'limit': '1',
    });
    final response = await _client.get(
      uri,
      headers: {
        if (!kIsWeb) 'User-Agent': 'DAAMPharmacyApp/1.0',
        'Accept-Language': 'en,fr',
      },
    );
    if (response.statusCode != 200) {
      throw const FormatException('Address search failed.');
    }
    final results = jsonDecode(response.body);
    if (results is! List || results.isEmpty || results.first is! Map) {
      return null;
    }
    return _parseAddress(results.first as Map);
  }

  Future<SelectedAddress?> _reverseGeocode(LatLng point) async {
    await _waitForGeocodingSlot();
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': point.latitude.toString(),
      'lon': point.longitude.toString(),
      'format': 'jsonv2',
    });
    final response = await _client.get(
      uri,
      headers: {
        if (!kIsWeb) 'User-Agent': 'DAAMPharmacyApp/1.0',
        'Accept-Language': 'en,fr',
      },
    );
    if (response.statusCode != 200) {
      throw const FormatException('Address lookup failed.');
    }
    final result = jsonDecode(response.body);
    if (result is! Map) return null;
    return _parseAddress(result, fallbackPoint: point);
  }

  SelectedAddress? _parseAddress(
    Map<dynamic, dynamic> result, {
    LatLng? fallbackPoint,
  }) {
    final latitude = double.tryParse('${result['lat']}');
    final longitude = double.tryParse('${result['lon']}');
    final address = result['display_name'];
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        address is! String) {
      if (fallbackPoint == null) return null;
      return SelectedAddress(
        address: _coordinateLabel(fallbackPoint),
        latitude: fallbackPoint.latitude,
        longitude: fallbackPoint.longitude,
      );
    }
    return SelectedAddress(
      address: address,
      latitude: latitude,
      longitude: longitude,
    );
  }

  String _coordinateLabel(LatLng point) {
    return '${point.latitude.toStringAsFixed(5)}, '
        '${point.longitude.toStringAsFixed(5)}';
  }

  Future<void> _searchAddress() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      final address = await _search(query);
      if (!mounted) return;
      if (address == null) {
        _showMessage(AppLocalizations.of(context).text('locationNotFound'));
        return;
      }
      setState(() => _selectedAddress = address);
      _mapController.move(LatLng(address.latitude, address.longitude), 15);
    } catch (_) {
      if (mounted) {
        _showMessage(AppLocalizations.of(context).text('locationSearchError'));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectPoint(LatLng point) async {
    if (_isLoading) return;
    final fallback = SelectedAddress(
      address: _coordinateLabel(point),
      latitude: point.latitude,
      longitude: point.longitude,
    );
    setState(() {
      _selectedAddress = fallback;
      _isLoading = true;
    });
    try {
      final address = await _reverseGeocode(point);
      if (mounted && address != null) {
        setState(() => _selectedAddress = address);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(AppLocalizations.of(context).text('locationSearchError'));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final initialAddress = widget.initialAddress;
    final center = initialAddress == null
        ? const LatLng(0, 0)
        : LatLng(initialAddress.latitude, initialAddress.longitude);

    return Scaffold(
      appBar: AppBar(title: Text(strings.text('selectAddressOnMap'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('mapAddressSearchField'),
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _searchAddress(),
                    decoration: InputDecoration(
                      labelText: strings.text('searchAddress'),
                      hintText: strings.text('searchAddressHint'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const Key('searchMapAddressButton'),
                  tooltip: strings.text('searchAddress'),
                  onPressed: _isLoading ? null : _searchAddress,
                  icon: _isLoading
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(strings.text('mapTapHint')),
          ),
          Expanded(
            child: FlutterMap(
              key: const Key('addressMap'),
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: initialAddress == null ? 2 : 15,
                onTap: (_, point) => _selectPoint(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: _tilePackageName,
                ),
                if (_selectedAddress case final selected?)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(selected.latitude, selected.longitude),
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 44,
                        ),
                      ),
                    ],
                  ),
                ExpandableAttributionLayer(
                  expandedBuilder: (_) =>
                      const Text('© OpenStreetMap contributors'),
                ),
              ],
            ),
          ),
          if (_selectedAddress case final selected?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                selected.address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('useSelectedLocationButton'),
                onPressed: _isLoading || _selectedAddress == null
                    ? null
                    : () => Navigator.pop(context, _selectedAddress),
                child: Text(strings.text('useSelectedLocation')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
