import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/socket_bloc.dart';
import '../services/user_socket_service.dart';

// A small animated dot that reflects WebSocket ping/pong health:
//
//   pingSent      → yellow, starts fading out  (waiting for pong)
//   pongReceived  → green,  pulses bright then fades
//   disconnected  → red,    slow dim pulse
//
// Usage: drop it anywhere in the widget tree that has SocketBloc above it.
//   WsStatusDot()            // 10 × 10 dot
//   WsStatusDot(size: 8)

class WsStatusDot extends StatefulWidget {
  final double size;
  const WsStatusDot({super.key, this.size = 10});

  @override
  State<WsStatusDot> createState() => _WsStatusDotState();
}

class _WsStatusDotState extends State<WsStatusDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;

  StreamSubscription<WsPingPongEvent>? _sub;
  _DotPhase _phase = _DotPhase.idle;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _opacity = Tween<double>(begin: 0.25, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );

    _ctrl.addStatusListener((status) {
      if (!mounted) return;
      if (status == AnimationStatus.completed) {
        if (_phase == _DotPhase.disconnected) {
          _ctrl.reverse();
        } else {
          // pingSent / pongReceived — fade out once after the flash.
          _ctrl.animateTo(0.25,
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOut);
        }
      } else if (status == AnimationStatus.dismissed &&
          _phase == _DotPhase.disconnected) {
        _ctrl.forward();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _attach());
  }

  void _attach() {
    if (!mounted) return;
    final service = context.read<SocketBloc>().service;
    if (service == null) return;
    _sub = service.onPingPong.listen(_onEvent);
  }

  void _onEvent(WsPingPongEvent event) {
    if (!mounted) return;
    setState(() {
      switch (event) {
        case WsPingPongEvent.pingSent:
          _phase = _DotPhase.pingSent;
        case WsPingPongEvent.pongReceived:
          _phase = _DotPhase.pongReceived;
        case WsPingPongEvent.disconnected:
          _phase = _DotPhase.disconnected;
      }
    });
    _ctrl.forward(from: 0.0);
  }

  Color get _color => switch (_phase) {
        _DotPhase.idle => Colors.grey,
        _DotPhase.pingSent => const Color(0xFFFFC107), // amber
        _DotPhase.pongReceived => const Color(0xFF4CAF50), // green
        _DotPhase.disconnected => const Color(0xFFF44336), // red
      };

  @override
  void dispose() {
    _sub?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (_, __) => Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _color.withOpacity(_opacity.value),
          boxShadow: _phase != _DotPhase.idle
              ? [
                  BoxShadow(
                    color: _color.withOpacity(_opacity.value * 0.6),
                    blurRadius: widget.size,
                    spreadRadius: widget.size * 0.3,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}

enum _DotPhase { idle, pingSent, pongReceived, disconnected }
