import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() {
  runApp(const MuhandisTjApp());
}

class MuhandisTjApp extends StatelessWidget {
  const MuhandisTjApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Muhandis TJ',
      theme: ThemeData.dark(useMaterial3: true),
      home: const WorkspacePage(),
    );
  }
}

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({super.key});

  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  static const double gridStep = 32.0; // 1 катак = 0.5 м
  static const double metersPerGrid = 0.5;
  static const double wallHeight = 3.0;
  static const double foundationDepth = 1.0;
  static const double foundationWidth = 0.4;

  final List<String> tabs = [
    'Замин',
    'Фундамент',
    'Ошёнаи 1',
    'Ошёнаи 2',
    '3D буриш',
    '3D пурра',
  ];

  int activeTab = 2;
  bool snapToGrid = true;
  bool closedLoop = false;

  final List<Offset> floor1 = [];
  final List<Offset> floor2 = [];

  double yaw = -0.65;
  double pitch = 0.58;
  double zoom3D = 26.0;

  List<Offset> get currentPlan => activeTab == 3 ? floor2 : floor1;
  bool get is3D => activeTab == 4 || activeTab == 5;

  double _segMeters(Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    return math.sqrt(dx * dx + dy * dy);
  }

  double _totalLength(List<Offset> pts) {
    if (pts.length < 2) return 0;
    double sum = 0;
    for (int i = 0; i < pts.length - 1; i++) {
      sum += _segMeters(pts[i], pts[i + 1]);
    }
    if (closedLoop && pts.length >= 3) {
      sum += _segMeters(pts.last, pts.first);
    }
    return sum;
  }

  Offset _screenToMeters(Offset p) {
    var mx = (p.dx / gridStep) * metersPerGrid;
    var my = (p.dy / gridStep) * metersPerGrid;
    if (snapToGrid) {
      mx = (mx / metersPerGrid).round() * metersPerGrid;
      my = (my / metersPerGrid).round() * metersPerGrid;
    }
    return Offset(mx, my);
  }

  void _copyFloor1To2() {
    setState(() {
      floor2
        ..clear()
        ..addAll(floor1);
      activeTab = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final f1Len = _totalLength(floor1);
    final f2Len = _totalLength(floor2);
    final concreteM3 = f1Len * foundationWidth * foundationDepth;
    final wallAreaM2 = (f1Len + f2Len) * wallHeight;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Muhandis TJ'),
        actions: [
          IconButton(
            tooltip: 'Часпиш ба шабака',
            onPressed: () => setState(() => snapToGrid = !snapToGrid),
            icon: Icon(
              Icons.grid_on,
              color: snapToGrid ? Colors.orangeAccent : Colors.white38,
            ),
          ),
          IconButton(
            tooltip: 'Пӯшидани контур',
            onPressed: () => setState(() => closedLoop = !closedLoop),
            icon: Icon(
              Icons.polyline,
              color: closedLoop ? Colors.lightGreenAccent : Colors.white38,
            ),
          ),
          IconButton(
            tooltip: 'Бозгашт',
            onPressed: currentPlan.isEmpty
                ? null
                : () => setState(() => currentPlan.removeLast()),
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Тоза кардан',
            onPressed: currentPlan.isEmpty
                ? null
                : () => setState(() => currentPlan.clear()),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                return ChoiceChip(
                  label: Text(tabs[index]),
                  selected: activeTab == index,
                  onSelected: (_) => setState(() => activeTab = index),
                );
              },
            ),
          ),
        ),
      ),
      body: GestureDetector(
        onTapDown: is3D
            ? null
            : (details) {
                setState(() {
                  currentPlan.add(_screenToMeters(details.localPosition));
                });
              },
        onPanUpdate: is3D
            ? (details) {
                setState(() {
                  yaw += details.delta.dx * 0.01;
                  pitch = (pitch + details.delta.dy * 0.008).clamp(0.18, 1.35);
                });
              }
            : null,
        child: Container(
          color: const Color(0xFF1A1E24),
          width: double.infinity,
          height: double.infinity,
          child: is3D
              ? CustomPaint(
                  painter: Building3DPainter(
                    floor1: floor1,
                    floor2: floor2,
                    closedLoop: closedLoop,
                    showRoof: activeTab == 5,
                    wallHeight: wallHeight,
                    foundationDepth: foundationDepth,
                    yaw: yaw,
                    pitch: pitch,
                    zoom: zoom3D,
                  ),
                )
              : CustomPaint(
                  painter: Plan2DPainter(
                    points: currentPlan,
                    underlay: activeTab == 3 ? floor1 : const [],
                    activeTab: activeTab,
                    closedLoop: closedLoop,
                    gridStep: gridStep,
                    metersPerGrid: metersPerGrid,
                  ),
                ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: const Color(0xFF12151A),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Девор: ${(f1Len + f2Len).toStringAsFixed(1)} м  •  '
                  'Бетон: ${concreteM3.toStringAsFixed(1)} м³  •  '
                  'Масоҳат: ${wallAreaM2.toStringAsFixed(0)} м²',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (activeTab == 3 && floor1.isNotEmpty)
                TextButton(
                  onPressed: _copyFloor1To2,
                  child: const Text('Аз ош. 1'),
                ),
              if (is3D) ...[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      setState(() => zoom3D = (zoom3D - 4).clamp(10, 60)),
                  icon: const Icon(Icons.zoom_out),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      setState(() => zoom3D = (zoom3D + 4).clamp(10, 60)),
                  icon: const Icon(Icons.zoom_in),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class Plan2DPainter extends CustomPainter {
  final List<Offset> points;
  final List<Offset> underlay;
  final int activeTab;
  final bool closedLoop;
  final double gridStep;
  final double metersPerGrid;

  Plan2DPainter({
    required this.points,
    required this.underlay,
    required this.activeTab,
    required this.closedLoop,
    required this.gridStep,
    required this.metersPerGrid,
  });

  Offset _toPx(Offset m) => Offset(
        (m.dx / metersPerGrid) * gridStep,
        (m.dy / metersPerGrid) * gridStep,
      );

  void _drawLabel(Canvas canvas, Offset pos, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          backgroundColor: const Color(0xCC1A1E24),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (underlay.length > 1) {
      final ghost = Paint()
        ..color = Colors.white24
        ..strokeWidth = 4;
      for (int i = 0; i < underlay.length - 1; i++) {
        canvas.drawLine(_toPx(underlay[i]), _toPx(underlay[i + 1]), ghost);
      }
    }

    final color = switch (activeTab) {
      0 => Colors.lightGreenAccent,
      1 => Colors.blueGrey.shade200,
      _ => Colors.orangeAccent,
    };
    final width = activeTab == 1 ? 12.0 : 7.0;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    final count = closedLoop && points.length >= 3
        ? points.length
        : (points.isEmpty ? 0 : points.length - 1);

    for (int i = 0; i < count; i++) {
      final a = points[i];
      final b = points[(i + 1) % points.length];
      final pa = _toPx(a);
      final pb = _toPx(b);
      canvas.drawLine(pa, pb, linePaint);

      final len = math.sqrt(math.pow(b.dx - a.dx, 2) + math.pow(b.dy - a.dy, 2));
      _drawLabel(canvas, (pa + pb) / 2, '${len.toStringAsFixed(1)} м', color);
    }

    final nodePaint = Paint()..color = Colors.white;
    for (final m in points) {
      canvas.drawCircle(_toPx(m), activeTab == 1 ? 7 : 5, nodePaint);
    }
  }

  @override
  bool shouldRepaint(covariant Plan2DPainter oldDelegate) => true;
}

class _Quad3D {
  final List<Offset> pts2d;
  final double depth;
  final Color color;
  _Quad3D(this.pts2d, this.depth, this.color);
}

class Building3DPainter extends CustomPainter {
  final List<Offset> floor1;
  final List<Offset> floor2;
  final bool closedLoop;
  final bool showRoof;
  final double wallHeight;
  final double foundationDepth;
  final double yaw;
  final double pitch;
  final double zoom;

  Building3DPainter({
    required this.floor1,
    required this.floor2,
    required this.closedLoop,
    required this.showRoof,
    required this.wallHeight,
    required this.foundationDepth,
    required this.yaw,
    required this.pitch,
    required this.zoom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...floor1, ...floor2];
    if (all.length < 2) {
      final tp = TextPainter(
        text: const TextSpan(
          text: 'Аввал дар «Ошёнаи 1» девор кашед,\nбаъд ин ҷо бо ангушт 3D-ро гардонед',
          style: TextStyle(color: Colors.white60, fontSize: 14),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width - 40);
      tp.paint(
        canvas,
        Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2),
      );
      return;
    }

    double cx = 0, cy = 0;
    for (final p in all) {
      cx += p.dx;
      cy += p.dy;
    }
    cx /= all.length;
    cy /= all.length;

    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    (Offset, double) project(double x, double y, double z) {
      final dx = x - cx;
      final dz = z - cy;
      final rx = dx * cosY - dz * sinY;
      final rz = dx * sinY + dz * cosY;
      final ry = y * cosP - rz * sinP;
      final depth = y * sinP + rz * cosP;
      return (
        Offset(size.width / 2 + rx * zoom, size.height * 0.62 - ry * zoom),
        depth,
      );
    }

    final quads = <_Quad3D>[];

    void addWalls(List<Offset> pts, double y0, double y1, Color base) {
      if (pts.length < 2) return;
      final count = closedLoop && pts.length >= 3 ? pts.length : pts.length - 1;
      for (int i = 0; i < count; i++) {
        final a = pts[i];
        final b = pts[(i + 1) % pts.length];
        final p1 = project(a.dx, y0, a.dy);
        final p2 = project(b.dx, y0, b.dy);
        final p3 = project(b.dx, y1, b.dy);
        final p4 = project(a.dx, y1, a.dy);
        final avgDepth = (p1.$2 + p2.$2 + p3.$2 + p4.$2) / 4;
        final shade = (i.isEven ? 1.0 : 0.86);
        final c = Color.fromARGB(
          235,
          (base.r * 255 * shade).round().clamp(0, 255),
          (base.g * 255 * shade).round().clamp(0, 255),
          (base.b * 255 * shade).round().clamp(0, 255),
        );
        quads.add(_Quad3D([p1.$1, p2.$1, p3.$1, p4.$1], avgDepth, c));
      }
    }

    addWalls(floor1, -foundationDepth, 0, const Color(0xFF78909C));
    addWalls(floor1, 0, wallHeight, const Color(0xFFE0B084));
    addWalls(floor2, wallHeight, wallHeight * 2, const Color(0xFFD7CCC8));

    if (showRoof && floor1.length >= 3) {
      final roofBase = floor2.length >= 3 ? floor2 : floor1;
      final roofY = floor2.length >= 3 ? wallHeight * 2 : wallHeight;
      final projected = roofBase.map((p) => project(p.dx, roofY, p.dy)).toList();
      final avgDepth =
          projected.fold<double>(0, (s, e) => s + e.$2) / projected.length;
      quads.add(
        _Quad3D(
          projected.map((e) => e.$1).toList(),
          avgDepth + 0.5,
          const Color(0xCC2196F3),
        ),
      );
    }

    quads.sort((a, b) => a.depth.compareTo(b.depth));

    final stroke = Paint()
      ..color = Colors.black45
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (final q in quads) {
      final path = Path()..addPolygon(q.pts2d, true);
      canvas.drawPath(path, Paint()..color = q.color);
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant Building3DPainter oldDelegate) => true;
}
