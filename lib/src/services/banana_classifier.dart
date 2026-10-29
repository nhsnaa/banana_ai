// Conditional export: native platforms use TensorFlow Lite; web uses its
// preview-only classifier implementation.
export 'banana_classifier_web.dart'
    if (dart.library.io) 'banana_classifier_tflite.dart';
