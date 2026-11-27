// Native platforms use TensorFlow Lite; web reports classification as
// unavailable instead of returning a fabricated prediction.
export 'banana_classifier_web.dart'
    if (dart.library.io) 'banana_classifier_tflite.dart';
