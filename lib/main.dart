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
  final List<String> tabs = [
    'Замин',
    'Фундамент',
    'Ошёнаи 1',
    'Ошёнаи 2',
    '3D буриш',
    '3D пурра',
  ];
  int activeTab = 2;
  final List<Offset> points = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Muhandis TJ'),
        actions: [
          IconButton(
            onPressed: points.isEmpty ? null : () => setState(points.removeLast),
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            onPressed: points.isEmpty ? null : () => setState(points.clear),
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
        onTapDown: (details) {
          setState(() => points.add(details.localPosition));
        },
        child: Container(
          color: const Color(0xFF1E2228),
          width: double.infinity,
          height: double.infinity,
          child: CustomPaint(
            painter: PlanPainter(points: points),
          ),
        ),
      ),
    );
  }
}

class PlanPainter extends CustomPainter {
  final List<Offset> points;
  PlanPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1;
    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final wallPaint = Paint()
      ..color = Colors.orangeAccent
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], wallPaint);
    }

    final nodePaint = Paint()..color = Colors.white;
    for (final p in points) {
      canvas.drawCircle(p, 5, nodePaint);
    }
  }

  @override
  bool shouldRepaint(covariant PlanPainter oldDelegate) => true;
}
