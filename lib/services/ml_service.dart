import 'dart:io';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

/// On-device machine learning with Google ML Kit Image Labeling.
/// The model runs fully on the phone (no network, no upload of the photo).
class MlService {
  // Only keep labels the model is at least 60% sure about.
  final ImageLabeler _labeler =
      ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.6));

  /// Returns label names sorted by confidence, e.g. ["Tomato", "Vegetable"].
  Future<List<String>> labelImage(File file) async {
    final labels = await _labeler.processImage(InputImage.fromFile(file));
    labels.sort((a, b) => b.confidence.compareTo(a.confidence));
    return labels.map((l) => l.label).toList();
  }

  void dispose() => _labeler.close();
}
