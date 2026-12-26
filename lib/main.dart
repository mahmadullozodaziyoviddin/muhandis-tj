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

class _WallSeg {
  final Offset a;
  final Offset b;
  final double y0;
  final double y1;
  final Color color;
  final bool hasWindows;
  final bool hasDoor;

  const _WallSeg(
    this.a,
    this.b,
    this.y0,
    this.y1,
    this.color, {
    this.hasWindows = false,
    this.hasDoor = false,
  });
}

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({super.key});

  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  static const double gridStep = 26.0;
  static const double metersPerGrid = 1.0;
  static const double wallHeight = 3.1;
  static const double foundationDepth = 1.1;
  static const double foundationWidth = 0.4;

  final List<String> tabs = [
    'Замин',
    'Фундамент',
    'Ошёнаи 1',
    'Ошёнаи 2',
    '3D буриш',
    '3D пурра',
  ];

  int activeTab = 5;
  bool snapToGrid = true;
  bool closedLoop = true;

  final List<Offset> sitePoly = [];
  final List<Offset> wing1 = [];
  final List<Offset> floor1 = [];
  final List<Offset> floor2 = [];

  double yaw = -0.62;
  double pitch = 0.46;
  double zoom3D = 13.5;

  @override
  void initState() {
    super.initState();
    _loadSampleRevitProject();
  }

  void _loadSampleRevitProject() {
    sitePoly
      ..clear()
      ..addAll(const [
        Offset(0, 0),
        Offset(34, 0),
        Offset(28, 16),
        Offset(0, 17),
      ]);

    wing1
      ..clear()
      ..addAll(const [
        Offset(2, 2),
        Offset(11, 2),
        Offset(11, 8.5),
        Offset(2, 8.5),
      ]);

    floor1
      ..clear()
      ..addAll(const [
        Offset(12, 2),
        Offset(26, 2),
        Offset(26, 11.5),
        Offset(12, 11.5),
      ]);

    floor2
      ..clear()
      ..addAll(const [
        Offset(12, 2),
        Offset(26, 2),
        Offset(26, 11.5),
        Offset(12, 11.5),
      ]);
  }

  List<Offset> get currentPlan {
    if (activeTab == 0) return sitePoly;
    if (activeTab == 3) return floor2;
    return floor1;
  }

  bool get is3D => activeTab == 1 || activeTab == 4 || activeTab == 5;

  double _segMeters(Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    return math.sqrt(dx * dx + dy * dy);
  }

  double _polyLength(List<Offset> pts) {
    if (pts.length < 2) return 0;
    double sum = 0;
    final count = closedLoop && pts.length >= 3 ? pts.length : pts.length - 1;
    for (int i = 0; i < count; i++) {
      sum += _segMeters(pts[i], pts[(i + 1) % pts.length]);
    }
    return sum;
  }

  Offset _screenToMeters(Offset p) {
    var mx = (p.dx / gridStep) * metersPerGrid;
    var my = (p.dy / gridStep) * metersPerGrid;
    if (snapToGrid) {
      mx = mx.roundToDouble();
      my = my.roundToDouble();
    }
    return Offset(mx, my);
  }

  @override
  Widget build(BuildContext context) {
    final totalWallLen =
        _polyLength(wing1) + _polyLength(floor1) + _polyLength(floor2);
    final concreteM3 = (_polyLength(wing1) + _polyLength(floor1)) *
        foundationWidth *
        foundationDepth;
    final wallAreaM2 = totalWallLen * wallHeight;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Muhandis TJ'),
        actions: [
          IconButton(
            tooltip: 'Барқароркунии намуна',
            onPressed: () => setState(_loadSampleRevitProject),
            icon: const Icon(Icons.home_work_outlined),
          ),
          IconButton(
            tooltip: 'Часпиш ба шабака',
            onPressed: () => setState(() => snapToGrid = !snapToGrid),
            icon: Icon(
              Icons.grid_on,
              color: snapToGrid ? Colors.orangeAccent : Colors.white38,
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
                  yaw += details.delta.dx * 0.009;
                  pitch = (pitch + details.delta.dy * 0.007).clamp(0.16, 1.28);
                });
              }
            : null,
        child: Container(
          color: const Color(0xFFB7BDC4),
          width: double.infinity,
          height: double.infinity,
          child: is3D
              ? CustomPaint(
                  painter: RevitStyle3DPainter(
                    sitePoly: sitePoly,
                    wing1: wing1,
                    floor1: floor1,
                    floor2: floor2,
                    closedLoop: closedLoop,
                    mode: activeTab,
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
                    underlay: activeTab == 3 ? floor1 : sitePoly,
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
          color: const Color(0xFF15191F),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Девор: ${totalWallLen.toStringAsFixed(1)} м  •  '
                  'Бетон: ${concreteM3.toStringAsFixed(1)} м³  •  '
                  'Масоҳат: ${wallAreaM2.toStringAsFixed(0)} м²',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (is3D) ...[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      setState(() => zoom3D = (zoom3D - 2.5).clamp(6, 36)),
                  icon: const Icon(Icons.zoom_out),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      setState(() => zoom3D = (zoom3D + 2.5).clamp(6, 36)),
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
        24 + (m.dx / metersPerGrid) * gridStep,
        24 + (m.dy / metersPerGrid) * gridStep,
      );

  void _drawLabel(Canvas canvas, Offset pos, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          backgroundColor: const Color(0xDD1A1E24),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFF1A1E24));

    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (underlay.length > 2) {
      final ghost = Paint()
        ..color = Colors.white24
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      final path = Path()..addPolygon(underlay.map(_toPx).toList(), true);
      canvas.drawPath(path, ghost);
    }

    final color = activeTab == 0 ? Colors.lightGreenAccent : Colors.orangeAccent;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 6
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
      final len =
          math.sqrt(math.pow(b.dx - a.dx, 2) + math.pow(b.dy - a.dy, 2));
      _drawLabel(canvas, (pa + pb) / 2, '${len.toStringAsFixed(1)} м', color);
    }

    for (final m in points) {
      canvas.drawCircle(_toPx(m), 5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant Plan2DPainter oldDelegate) => true;
}

class _Poly3D {
  final List<Offset> pts;
  final double depth;
  final int layerOrder;
  final Color fill;
  final Color stroke;
  final double strokeWidth;

  _Poly3D(
    this.pts,
    this.depth,
    this.layerOrder,
    this.fill, {
    this.stroke = const Color(0x8822262C),
    this.strokeWidth = 1.0,
  });
}

class RevitStyle3DPainter extends CustomPainter {
  final List<Offset> sitePoly;
  final List<Offset> wing1;
  final List<Offset> floor1;
  final List<Offset> floor2;
  final bool closedLoop;
  final int mode;
  final double wallHeight;
  final double foundationDepth;
  final double yaw;
  final double pitch;
  final double zoom;

  RevitStyle3DPainter({
    required this.sitePoly,
    required this.wing1,
    required this.floor1,
    required this.floor2,
    required this.closedLoop,
    required this.mode,
    required this.wallHeight,
    required this.foundationDepth,
    required this.yaw,
    required this.pitch,
    required this.zoom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ref = sitePoly.isNotEmpty ? sitePoly : floor1;
    if (ref.length < 2) return;

    double cx = 0, cy = 0;
    for (final p in ref) {
      cx += p.dx;
      cy += p.dy;
    }
    cx /= ref.length;
    cy /= ref.length;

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
        Offset(size.width / 2 + rx * zoom, size.height * 0.56 - ry * zoom),
        depth,
      );
    }

    final polys = <_Poly3D>[];

    Color shadeColor(Color base, double f) => Color.fromARGB(
          255,
          (base.r * 255 * f).round().clamp(0, 255),
          (base.g * 255 * f).round().clamp(0, 255),
          (base.b * 255 * f).round().clamp(0, 255),
        );

    void addQuad3D(
      double x1,
      double y1,
      double z1,
      double x2,
      double y2,
      double z2,
      double x3,
      double y3,
      double z3,
      double x4,
      double y4,
      double z4,
      int layer,
      Color fill, {
      Color stroke = const Color(0x8822262C),
      double strokeWidth = 1.0,
    }) {
      final p1 = project(x1, y1, z1);
      final p2 = project(x2, y2, z2);
      final p3 = project(x3, y3, z3);
      final p4 = project(x4, y4, z4);
      final d = (p1.$2 + p2.$2 + p3.$2 + p4.$2) / 4;
      polys.add(
        _Poly3D(
          [p1.$1, p2.$1, p3.$1, p4.$1],
          d,
          layer,
          fill,
          stroke: stroke,
          strokeWidth: strokeWidth,
        ),
      );
    }

    if (sitePoly.length >= 3) {
      final sp = sitePoly.map((p) => project(p.dx, 0, p.dy)).toList();
      final sd = sp.fold<double>(0, (s, e) => s + e.$2) / sp.length;
      polys.add(
        _Poly3D(
          sp.map((e) => e.$1).toList(),
          sd,
          0,
          mode == 1 ? const Color(0xFF6B6552) : const Color(0xFF7D7B6F),
          stroke: const Color(0xFF45433B),
          strokeWidth: 1.5,
        ),
      );
    }

    void addWall(_WallSeg w, int layer) {
      final len = math.sqrt(
        math.pow(w.b.dx - w.a.dx, 2) + math.pow(w.b.dy - w.a.dy, 2),
      );
      final steps = (len / 3.2).ceil().clamp(1, 8);
      final nx = (w.b.dy - w.a.dy) / (len == 0 ? 1 : len);
      final nz = -(w.b.dx - w.a.dx) / (len == 0 ? 1 : len);
      final shade = 0.88 + 0.12 * (nx * cosY + nz * sinY).clamp(-1.0, 1.0);
      final wallCol = shadeColor(w.color, shade);

      for (int s = 0; s < steps; s++) {
        final t0 = s / steps;
        final t1 = (s + 1) / steps;
        final ax = w.a.dx + (w.b.dx - w.a.dx) * t0;
        final az = w.a.dy + (w.b.dy - w.a.dy) * t0;
        final bx = w.a.dx + (w.b.dx - w.a.dx) * t1;
        final bz = w.a.dy + (w.b.dy - w.a.dy) * t1;
        addQuad3D(
            ax, w.y0, az, bx, w.y0, bz, bx, w.y1, bz, ax, w.y1, az, layer, wallCol);

        if (w.hasWindows && len > 4.0 && s % 2 == 0) {
          final wt0 = t0 + (t1 - t0) * 0.2;
          final wt1 = t0 + (t1 - t0) * 0.8;
          final wx0 = w.a.dx + (w.b.dx - w.a.dx) * wt0 + nx * 0.04;
          final wz0 = w.a.dy + (w.b.dy - w.a.dy) * wt0 + nz * 0.04;
          final wx1 = w.a.dx + (w.b.dx - w.a.dx) * wt1 + nx * 0.04;
          final wz1 = w.a.dy + (w.b.dy - w.a.dy) * wt1 + nz * 0.04;
          final wy0 = w.y0 + (w.y1 - w.y0) * 0.28;
          final wy1 = w.y0 + (w.y1 - w.y0) * 0.82;
          addQuad3D(
            wx0,
            wy0,
            wz0,
            wx1,
            wy0,
            wz1,
            wx1,
            wy1,
            wz1,
            wx0,
            wy1,
            wz0,
            layer,
            const Color(0xFF2B3A46),
            stroke: const Color(0xFF3E2C22),
            strokeWidth: 2.0,
          );
        }

        if (w.hasDoor && s == steps ~/ 2) {
          final dt0 = t0 + (t1 - t0) * 0.25;
          final dt1 = t0 + (t1 - t0) * 0.75;
          final dx0 = w.a.dx + (w.b.dx - w.a.dx) * dt0 + nx * 0.05;
          final dz0 = w.a.dy + (w.b.dy - w.a.dy) * dt0 + nz * 0.05;
          final dx1 = w.a.dx + (w.b.dx - w.a.dx) * dt1 + nx * 0.05;
          final dz1 = w.a.dy + (w.b.dy - w.a.dy) * dt1 + nz * 0.05;
          addQuad3D(
            dx0,
            w.y0,
            dz0,
            dx1,
            w.y0,
            dz1,
            dx1,
            w.y0 + 2.2,
            dz1,
            dx0,
            w.y0 + 2.2,
            dz0,
            layer,
            const Color(0xFF24211E),
            stroke: const Color(0xFF5D4037),
            strokeWidth: 2.0,
          );
        }
      }
    }

    void addPolyWalls(
      List<Offset> pts,
      double y0,
      double y1,
      int layer,
      Color col, {
      bool windows = false,
      bool doorOnBottom = false,
    }) {
      if (pts.length < 2) return;
      final count = closedLoop && pts.length >= 3 ? pts.length : pts.length - 1;
      for (int i = 0; i < count; i++) {
        addWall(
          _WallSeg(
            pts[i],
            pts[(i + 1) % pts.length],
            y0,
            y1,
            col,
            hasWindows: windows,
            hasDoor: doorOnBottom && i == 2,
          ),
          layer,
        );
      }
    }

    if (mode == 1) {
      addPolyWalls(wing1, 0, 0.55, 1, const Color(0xFF8C9499));
      addPolyWalls(floor1, 0, 0.55, 1, const Color(0xFF8C9499));
      for (final p in [...wing1, ...floor1]) {
        addQuad3D(
          p.dx - 0.22,
          0,
          p.dy - 0.22,
          p.dx + 0.22,
          0,
          p.dy - 0.22,
          p.dx + 0.22,
          1.35,
          p.dy - 0.22,
          p.dx - 0.22,
          1.35,
          p.dy - 0.22,
          2,
          const Color(0xFF60676D),
        );
      }
    } else {
      if (mode == 5) {
        addPolyWalls(sitePoly, 0, 1.5, 1, const Color(0xFFD9D6CA));
      }

      addPolyWalls(wing1, -0.6, 0.35, 1, const Color(0xFF7B8288));
      addPolyWalls(floor1, -0.6, 0.35, 1, const Color(0xFF7B8288));

      addPolyWalls(
        wing1,
        0.35,
        0.35 + wallHeight,
        2,
        const Color(0xFFEAE7DF),
        windows: true,
        doorOnBottom: true,
      );
      addPolyWalls(
        floor1,
        0.35,
        0.35 + wallHeight,
        2,
        const Color(0xFFEAE7DF),
        windows: true,
        doorOnBottom: true,
      );

      if (floor1.length >= 4) {
        final midTop = Offset((floor1[0].dx + floor1[1].dx) / 2, floor1[0].dy);
        final midBot = Offset((floor1[3].dx + floor1[2].dx) / 2, floor1[3].dy);
        addWall(
          _WallSeg(
              midTop, midBot, 0.35, 0.35 + wallHeight, const Color(0xFFD5D0C6)),
          2,
        );
      }

      for (int st = 0; st < 4; st++) {
        final sy = 0.08 * (st + 1);
        final sz = 11.5 + (4 - st) * 0.42;
        addQuad3D(
          16.5,
          0,
          sz,
          20.5,
          0,
          sz,
          20.5,
          sy,
          sz,
          16.5,
          sy,
          sz,
          2,
          const Color(0xFF8C8E90),
        );
      }

      addPolyWalls(
        floor2,
        0.35 + wallHeight,
        0.35 + wallHeight * 2,
        3,
        const Color(0xFFF0EDE6),
        windows: true,
      );
      if (floor2.length >= 4) {
        final midTop = Offset((floor2[0].dx + floor2[1].dx) / 2, floor2[0].dy);
        final midBot = Offset((floor2[3].dx + floor2[2].dx) / 2, floor2[3].dy);
        addWall(
          _WallSeg(
            midTop,
            midBot,
            0.35 + wallHeight,
            0.35 + wallHeight * 2,
            const Color(0xFFD5D0C6),
          ),
          3,
        );
      }

      if (mode == 5) {
        void addGableRoof(List<Offset> pts, double baseY, double ridgeH) {
          if (pts.length < 4) return;
          final a = pts[0];
          final b = pts[1];
          final c = pts[2];
          final d = pts[3];
          final rL = Offset((a.dx + d.dx) / 2, (a.dy + d.dy) / 2);
          final rR = Offset((b.dx + c.dx) / 2, (b.dy + c.dy) / 2);
          const roofDark = Color(0xFF133A5E);
          const roofLight = Color(0xFF1B4F7A);
          addQuad3D(
            a.dx,
            baseY,
            a.dy,
            b.dx,
            baseY,
            b.dy,
            rR.dx,
            baseY + ridgeH,
            rR.dy,
            rL.dx,
            baseY + ridgeH,
            rL.dy,
            4,
            roofDark,
          );
          addQuad3D(
            d.dx,
            baseY,
            d.dy,
            c.dx,
            baseY,
            c.dy,
            rR.dx,
            baseY + ridgeH,
            rR.dy,
            rL.dx,
            baseY + ridgeH,
            rL.dy,
            4,
            roofLight,
          );
        }

        addGableRoof(wing1, 0.35 + wallHeight, 1.35);
        addGableRoof(floor2, 0.35 + wallHeight * 2, 1.75);
      }
    }

    polys.sort((a, b) {
      final cmpLayer = a.layerOrder.compareTo(b.layerOrder);
      if (cmpLayer != 0) return cmpLayer;
      return a.depth.compareTo(b.depth);
    });

    for (final q in polys) {
      final path = Path()..addPolygon(q.pts, true);
      canvas.drawPath(path, Paint()..color = q.fill);
      canvas.drawPath(
        path,
        Paint()
          ..color = q.stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = q.strokeWidth,
      );
    }
  }

  @override
  bool shouldRepaint(covariant RevitStyle3DPainter oldDelegate) => true;
}
