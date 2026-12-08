import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/meal.dart';
import '../providers/meals_provider.dart';
import '../services/meal_api_service.dart';
import '../services/ml_service.dart';
import '../widgets/meal_card.dart';
import '../widgets/state_views.dart';

/// INNOVATIVE FEATURE + ON-DEVICE AI:
/// 1) Take a photo of an ingredient.
/// 2) Google ML Kit labels it on the device (works offline, photo never leaves the phone).
/// 3) Tap a label -> the live API returns recipes that use that ingredient.
///    The base model often returns general labels (e.g. "Fruit"), so the user
///    can also type the ingredient name.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _ml = MlService();
  final _picker = ImagePicker();
  final _manualCtrl = TextEditingController();

  File? _photo;
  List<String> _labels = [];
  bool _scanning = false;

  String? _selected;
  List<Meal> _results = [];
  bool _loadingRecipes = false;
  ApiException? _error;

  @override
  void dispose() {
    _manualCtrl.dispose();
    _ml.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pick(ImageSource source) async {
    XFile? x;
    try {
      x = await _picker.pickImage(source: source, maxWidth: 1024);
    } catch (_) {
      _snack('Could not open the camera/gallery. Check the app permissions.');
      return;
    }
    if (x == null) return;

    setState(() {
      _photo = File(x!.path);
      _scanning = true;
      _labels = [];
      _results = [];
      _selected = null;
      _error = null;
    });
    try {
      final labels = await _ml.labelImage(_photo!);
      if (mounted) setState(() => _labels = labels);
    } catch (_) {
      _snack('Could not analyse the image.');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _findRecipes(String label) async {
    setState(() {
      _selected = label;
      _results = [];
      _loadingRecipes = true;
      _error = null;
    });
    try {
      final meals = await context.read<MealsProvider>().byIngredient(label);
      if (mounted) setState(() => _results = meals);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loadingRecipes = false);
    }
  }

  /// Manual search: "Chicken Breast" -> "chicken_breast" (the API expects
  /// underscores for multi-word ingredients). Remove the replaceAll if your
  /// API does not need it.
  void _submitManual() {
    final name = _manualCtrl.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_');
    if (name.isEmpty) return;
    FocusScope.of(context).unfocus();
    _findRecipes(name);
  }

  @override
  Widget build(BuildContext context) {
    // Hide the photo while the keyboard is open so the screen does not overflow.
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan an ingredient')),
      body: Column(children: [
        if (_photo != null && !keyboardOpen)
          SizedBox(
            height: 180,
            width: double.infinity,
            child: Image.file(_photo!, fit: BoxFit.cover),
          ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _pick(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo),
                label: const Text('Gallery'),
              ),
            ),
          ]),
        ),
        if (_scanning) const LinearProgressIndicator(),
        if (_labels.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(spacing: 8, children: [
              for (final l in _labels)
                ActionChip(
                  label: Text(l),
                  backgroundColor: _selected == l
                      ? Theme.of(context).colorScheme.primaryContainer
                      : null,
                  onPressed: () => _findRecipes(l),
                ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: TextField(
            controller: _manualCtrl,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Or type the ingredient (e.g. banana)',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward),
                tooltip: 'Search',
                onPressed: _submitManual,
              ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onSubmitted: (_) => _submitManual(),
          ),
        ),
        Expanded(
          child: _photo == null && _selected == null
              ? const EmptyView(
                  icon: Icons.document_scanner,
                  message: 'Take a photo of an ingredient\nto find recipes that use it.',
                )
              : _loadingRecipes
                  ? const LoadingView()
                  : _error != null
                      ? ErrorView(error: _error, onRetry: () => _findRecipes(_selected!))
                      : (_selected != null && _results.isEmpty)
                          ? const EmptyView(
                              icon: Icons.search_off,
                              message: 'No recipes found.\nTry another chip or type the name.',
                            )
                          : MealGrid(meals: _results),
        ),
      ]),
    );
  }
}