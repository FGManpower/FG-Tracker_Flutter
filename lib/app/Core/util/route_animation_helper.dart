import 'dart:async';

import 'package:flutter/material.dart';

/// Runs [action] only after the enclosing route's entrance animation settles,
/// preventing heavy initialization work from competing with page transitions.
///
/// Returns a cancellation callback that detaches listeners and timers if the
/// caller is disposed before the transition finishes.
VoidCallback runAfterRouteTransition(
  BuildContext context,
  VoidCallback action, {
  Duration fallbackDelay = const Duration(milliseconds: 360),
}) {
  bool executed = false;
  bool cancelled = false;
  Timer? fallbackTimer;
  Animation<double>? listenedAnimation;
  void Function(AnimationStatus)? statusListener;

  void trigger() {
    if (executed || cancelled) return;
    executed = true;
    fallbackTimer?.cancel();
    fallbackTimer = null;
    if (listenedAnimation != null && statusListener != null) {
      listenedAnimation!.removeStatusListener(statusListener!);
      statusListener = null;
      listenedAnimation = null;
    }
    action();
  }

  void attachOrRun() {
    if (executed || cancelled || !context.mounted) return;
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    final Animation<double>? routeAnimation = route?.animation;

    if (route == null || routeAnimation == null) {
      trigger();
      return;
    }

    // During frame-0 offstage Hero measurement, Flutter temporarily swaps
    // route.animation to kAlwaysCompleteAnimation. Wait until offstage clears
    // so we observe the real entrance animation.
    if (route.offstage) {
      WidgetsBinding.instance.addPostFrameCallback((_) => attachOrRun());
      return;
    }

    if (routeAnimation.isCompleted) {
      trigger();
      return;
    }

    listenedAnimation = routeAnimation;
    statusListener = (AnimationStatus status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        WidgetsBinding.instance.addPostFrameCallback((_) => trigger());
      }
    };
    routeAnimation.addStatusListener(statusListener!);
    fallbackTimer = Timer(fallbackDelay, trigger);
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => attachOrRun());

  return () {
    cancelled = true;
    fallbackTimer?.cancel();
    fallbackTimer = null;
    if (listenedAnimation != null && statusListener != null) {
      listenedAnimation!.removeStatusListener(statusListener!);
      statusListener = null;
      listenedAnimation = null;
    }
  };
}
