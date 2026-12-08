import 'dart:convert';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

/// Picks an image and converts it to a small Base64 string so it can be stored
/// directly inside a Firestore document (we do not use Firebase Storage because
/// it requires the paid Blaze plan). The image is shrunk and compressed first so
/// it stays far below Firestore's 1 MB document limit.
class ImageService {
  final ImagePicker _picker = ImagePicker();

  Future<String?> pickAsBase64({ImageSource source = ImageSource.gallery, double maxWidth = 720}) async {
    final x = await _picker.pickImage(source: source, maxWidth: maxWidth, imageQuality: 45);
    if (x == null) return null;
    final bytes = await x.readAsBytes();
    return base64Encode(bytes);
  }

  static Uint8List decode(String data) => base64Decode(data);
}
