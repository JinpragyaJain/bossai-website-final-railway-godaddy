import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data.dart';
import '../theme.dart';
import 'common.dart';
import 'shell.dart';

/// Optional ArcGIS Location Platform key, read from the build environment so
/// no secret lives in the code:
///   flutter build web --dart-define=ESRI_API_KEY=your_key
/// Without it the map uses Esri's public World Imagery endpoint (no key).
const String esriApiKey = String.fromEnvironment('ESRI_API_KEY');

String get _imageryUrl => esriApiKey.isEmpty
    ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
    : 'https://ibasemaps-api.arcgis.com/arcgis/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}?token=$esriApiKey';

String get _labelsUrl => esriApiKey.isEmpty
    ? 'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}'
    : 'https://ibasemaps-api.arcgis.com/arcgis/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}?token=$esriApiKey';

const double _homeZoom = 17.0;

/// A live, pannable satellite map of the BossAi office, with a labelled pin,
/// zoom controls, a re-centre button and a link to Google Maps.
class SatelliteMap extends StatefulWidget {
  const SatelliteMap({super.key, this.height});
  final double? height;

  @override
  State<SatelliteMap> createState() => _SatelliteMapState();
}

class _SatelliteMapState extends State<SatelliteMap> {
  final MapController _map = MapController();
  bool _ready = false;
  static final LatLng _office = LatLng(officeLat, officeLng);

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _zoom(double by) {
    if (!_ready) return;
    final double z = (_map.camera.zoom + by).clamp(3.0, 19.0).toDouble();
    _map.move(_map.camera.center, z);
  }

  void _recentre() {
    if (!_ready) return;
    _map.move(_office, _homeZoom);
  }

  @override
  Widget build(BuildContext context) {
    final double h = widget.height ?? pick(context, 400.0, 320.0);
    return Semantics(
      label: 'Satellite map showing the BossAi office at $companyAddress',
      child: Container(
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: C.line),
          boxShadow: C.shadow(1.4),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: _office,
                    initialZoom: _homeZoom,
                    minZoom: 3,
                    maxZoom: 19,
                    backgroundColor: C.bg2,
                    // Scroll-wheel zoom stays off so the page still scrolls
                    // when the pointer passes over the map. Use the buttons,
                    // a pinch, or a double tap to zoom.
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.drag |
                          InteractiveFlag.flingAnimation |
                          InteractiveFlag.pinchMove |
                          InteractiveFlag.pinchZoom |
                          InteractiveFlag.doubleTapZoom,
                    ),
                    onMapReady: () => setState(() => _ready = true),
                  ),
                  children: <Widget>[
                    TileLayer(
                      urlTemplate: _imageryUrl,
                      userAgentPackageName: 'com.bossaitech.site',
                      maxNativeZoom: 19,
                    ),
                    TileLayer(
                      urlTemplate: _labelsUrl,
                      userAgentPackageName: 'com.bossaitech.site',
                      maxNativeZoom: 19,
                    ),
                    MarkerLayer(
                      markers: <Marker>[
                        Marker(
                          point: _office,
                          width: 240,
                          height: 112,
                          alignment: Alignment.topCenter,
                          child: const _Pin(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 14,
                right: 14,
                child: _Controls(
                  onIn: () => _zoom(1),
                  onOut: () => _zoom(-1),
                  onHome: _recentre,
                ),
              ),
              Positioned(
                left: 14,
                bottom: 14,
                right: 120,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: _MapButton(
                    icon: Icons.open_in_new_rounded,
                    label: 'Open in Google Maps',
                    onTap: () => openLink(context, mapsUrl),
                  ),
                ),
              ),
              Positioned(
                right: 10,
                bottom: 8,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    color: C.a(Colors.white, 0.8),
                    child: Text(
                      'Imagery: Esri, Maxar, Earthstar Geographics',
                      style: bodyStyle(10, color: C.ink, height: 1.2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The office pin: a label card above a glowing point.
class _Pin extends StatefulWidget {
  const _Pin();

  @override
  State<_Pin> createState() => _PinState();
}

class _PinState extends State<_Pin> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    syncMotion(context, _pulse);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.line),
            boxShadow: C.shadow(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('BossAi Tech', style: headStyle(13.5, weight: FontWeight.w800, height: 1.2)),
              const SizedBox(height: 2),
              Text("Kosmos by Chordia's, Jaipur", style: bodyStyle(11.5, color: C.muted, height: 1.2)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 44,
          height: 44,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (BuildContext context, Widget? child) {
              final double t = _pulse.value;
              return Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    width: 14 + 30 * t,
                    height: 14 + 30 * t,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: C.a(C.blue, 0.35 * (1.0 - t)),
                    ),
                  ),
                  child!,
                ],
              );
            },
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: C.blue,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: C.shadow(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.onIn, required this.onOut, required this.onHome});
  final VoidCallback onIn;
  final VoidCallback onOut;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: C.shadow(),
        border: Border.all(color: C.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _IconBtn(icon: Icons.add_rounded, tip: 'Zoom in', onTap: onIn),
          Container(width: 26, height: 1, color: C.line),
          _IconBtn(icon: Icons.remove_rounded, tip: 'Zoom out', onTap: onOut),
          Container(width: 26, height: 1, color: C.line),
          _IconBtn(icon: Icons.my_location_rounded, tip: 'Back to the office', onTap: onHome),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({required this.icon, required this.tip, required this.onTap});
  final IconData icon;
  final String tip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tip,
      child: Semantics(
        button: true,
        label: tip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 20, color: C.navy)),
          ),
        ),
      ),
    );
  }
}

class _MapButton extends StatefulWidget {
  const _MapButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_MapButton> createState() => _MapButtonState();
}

class _MapButtonState extends State<_MapButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: _hover ? C.bg3 : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _hover ? C.blue : C.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(widget.icon, size: 16, color: C.navy),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.label,
                    overflow: TextOverflow.ellipsis,
                    style: bodyStyle(13, weight: FontWeight.w600, color: C.navy, height: 1.2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
