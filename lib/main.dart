import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

void main() {
  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: ShaderDemo()),
  );
}

class ShaderDemo extends StatefulWidget {
  const ShaderDemo({super.key});

  @override
  State<ShaderDemo> createState() => _ShaderDemoState();
}

class _ShaderDemoState extends State<ShaderDemo>
    with SingleTickerProviderStateMixin {
  ui.FragmentShader? shader;
  ui.Image? image;

  late final Ticker ticker;

  double currentTime = 0.0;
  double rippleStartTime = 0.0;

  Offset touch = Offset.zero;

  @override
  void initState() {
    super.initState();

    loadShader();

    ticker = createTicker((elapsed) {
      currentTime = elapsed.inMilliseconds / 1000.0;

      setState(() {});
    });

    ticker.start();
  }

  Future<void> loadShader() async {
    /// LOAD SHADER
    final program = await ui.FragmentProgram.fromAsset('shaders/ripple.frag');

    shader = program.fragmentShader();

    /// LOAD NETWORK IMAGE
    final provider = const NetworkImage('https://picsum.photos/900/1600');

    final stream = provider.resolve(const ImageConfiguration());

    final completer = Completer<ui.Image>();

    late final ImageStreamListener listener;

    listener = ImageStreamListener((info, _) {
      completer.complete(info.image);
      stream.removeListener(listener);
    });

    stream.addListener(listener);

    image = await completer.future;

    setState(() {});
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (shader == null || image == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: GestureDetector(
        onTapDown: (details) {
          touch = details.localPosition;
          rippleStartTime = currentTime;
        },
        onPanUpdate: (details) {
          touch = details.localPosition;
          rippleStartTime = currentTime;
        },
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CustomPaint(
              size: Size(
                MediaQuery.sizeOf(context).width * 0.9,
                MediaQuery.sizeOf(context).height * 0.85,
              ),
              painter: RipplePainter(
                shader: shader!,
                image: image!,
                currentTime: currentTime,
                rippleStartTime: rippleStartTime,
                touch: touch,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RipplePainter extends CustomPainter {
  final ui.FragmentShader shader;

  final ui.Image image;

  final double currentTime;

  final double rippleStartTime;

  final Offset touch;

  RipplePainter({
    required this.shader,
    required this.image,
    required this.currentTime,
    required this.rippleStartTime,
    required this.touch,
  });

  @override
  void paint(Canvas canvas, Size size) {
    /// LOCAL RIPPLE TIME
    final rippleTime = currentTime - rippleStartTime;

    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, touch.dx)
      ..setFloat(3, touch.dy)
      ..setFloat(4, rippleTime)
      /// PASS IMAGE TO SHADER
      ..setImageSampler(0, image);

    final paint = Paint()..shader = shader;

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant RipplePainter oldDelegate) {
    return true;
  }
}
