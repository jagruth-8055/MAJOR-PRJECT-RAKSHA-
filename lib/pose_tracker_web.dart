import 'dart:js_interop';

@JS('window._setTargetPose')
external void _setTargetPose(JSString? pose);

@JS('window._getLastDetectedPose')
external JSString? _getLastDetectedPose();

@JS('window._clearLastDetectedPose')
external void _clearLastDetectedPose();

@JS('window._getLivenessFeedback')
external JSString? _getLivenessFeedback();

@JS('window._getFaceSignature')
external JSString? _getFaceSignature();

@JS('window.open')
external void _windowOpen(JSString url, JSString target);

class WebPoseTracker {
  static void setTarget(String? pose) {
    try {
      if (pose == null) {
        _setTargetPose(null);
      } else {
        _setTargetPose(pose.toJS);
      }
    } catch (_) {}
  }

  static void stop() {
    try {
      _setTargetPose(null);
    } catch (_) {}
  }

  static String? checkDetected() {
    try {
      final res = _getLastDetectedPose();
      if (res != null) {
        final dartStr = res.toDart;
        _clearLastDetectedPose();
        return dartStr;
      }
    } catch (_) {}
    return null;
  }

  static String? getFeedback() {
    try {
      final res = _getLivenessFeedback();
      if (res != null) {
        return res.toDart;
      }
    } catch (_) {}
    return null;
  }

  static String? getFaceSignature() {
    try {
      return _getFaceSignature()?.toDart;
    } catch (_) {
      return null;
    }
  }

  static void openUrl(String url) {
    try {
      _windowOpen(url.toJS, '_blank'.toJS);
    } catch (_) {}
  }
}
