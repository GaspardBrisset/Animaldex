import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/animal.dart';
import '../services/api_service.dart';
import '../utils/page_transitions.dart';
import 'animal_detail_screen.dart';
import 'human_easter_egg_screen.dart';
import 'capture_reveal_screen.dart';

enum _CameraFlowState { idle, capturing, identifying, confirming, notFound, permissionDenied }

class CameraScreen extends StatefulWidget {
  final List<Animal> animals;
  final String countryCode;

  const CameraScreen({super.key, required this.animals, required this.countryCode});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ApiService _apiService = ApiService();

  CameraController? _controller;
  Future<void>? _initializeControllerFuture;

  _CameraFlowState _state = _CameraFlowState.idle;
  File? _lastPhoto;
  List<IdentificationSuggestion> _suggestions = [];
  int _suggestionIndex = 0;
  bool _showFlash = false;

  @override
  void initState() {
    super.initState();
    _setupCamera();
  }

  Future<void> _setupCamera() async {
    final status = await Permission.camera.request();

    if (!status.isGranted) {
      setState(() => _state = _CameraFlowState.permissionDenied);
      return;
    }

    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    _controller = CameraController(cameras.first, ResolutionPreset.medium);
    _initializeControllerFuture = _controller!.initialize();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePhotoAndIdentify() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    setState(() {
      _state = _CameraFlowState.capturing;
      _showFlash = true;
    });

    // Flash blanc bref façon "obturateur"
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _showFlash = false);
    });

    try {
      final xFile = await _controller!.takePicture();
      final photo = File(xFile.path);

      setState(() {
        _lastPhoto = photo;
        _state = _CameraFlowState.identifying;
      });

      final suggestions = await _apiService.identifyAnimal(photo);

      if (suggestions.isEmpty) {
        setState(() => _state = _CameraFlowState.notFound);
        return;
      }

      // Easter egg : si l'IA pense reconnaître un humain, on ne suit pas
      // le flux normal de capture.
      final isHuman = suggestions.first.scientificName.toLowerCase().contains('homo sapiens');
      if (isHuman) {
        if (!mounted) return;
        await Navigator.push(
          context,
          fadeScaleRoute(
            HumanEasterEggScreen(
              photo: photo,
              onClose: () => Navigator.pop(context),
            ),
          ),
        );
        _resetToIdle();
        return;
      }

      setState(() {
        _suggestions = suggestions;
        _suggestionIndex = 0;
        _state = _CameraFlowState.confirming;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
      setState(() => _state = _CameraFlowState.idle);
    }
  }

  void _rejectSuggestion() {
    if (_suggestionIndex + 1 < _suggestions.length) {
      setState(() => _suggestionIndex++);
    } else {
      setState(() => _state = _CameraFlowState.notFound);
    }
  }

  Future<void> _confirmSuggestion() async {
    final suggestion = _suggestions[_suggestionIndex];

    // On cherche l'animal complet (photo officielle, habitat, description...)
    // dans la liste déjà chargée, en le faisant correspondre par id iNaturalist.
    final matched = widget.animals.firstWhere(
      (a) => a.id == suggestion.taxonId,
      orElse: () => Animal(
        id: suggestion.taxonId,
        name: suggestion.name,
        scientificName: suggestion.scientificName,
        category: 'mammal',
        habitat: 'Inconnu',
        country: widget.countryCode,
        observationsCount: 0,
      ),
    );

    try {
      await _apiService.capture(
        animalId: matched.id,
        country: widget.countryCode,
        photo: _lastPhoto,
      );
    } catch (e) {
      // On continue quand même vers la fiche même si la sauvegarde échoue,
      // pour ne pas bloquer l'utilisateur ; à améliorer avec une vraie gestion d'erreur.
    }

    if (!mounted) return;

    await Navigator.push(
      context,
      fadeScaleRoute(
        CaptureRevealScreen(
          photo: _lastPhoto!,
          animal: matched,
        ),
      ),
    );

    _resetToIdle();
  }

  void _resetToIdle() {
    setState(() {
      _state = _CameraFlowState.idle;
      _lastPhoto = null;
      _suggestions = [];
      _suggestionIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Capturer un animal'),
        backgroundColor: const Color(0xFF1E1E1E),
      ),
      body: Stack(
        children: [
          switch (_state) {
            _CameraFlowState.idle => _buildCameraPreview(),
            _CameraFlowState.capturing => const _CenteredLoader(label: 'Prise de la photo...'),
            _CameraFlowState.identifying => const _CenteredLoader(label: 'Analyse en cours...'),
            _CameraFlowState.confirming => _buildConfirmation(),
            _CameraFlowState.notFound => _buildNotFound(),
            _CameraFlowState.permissionDenied => _buildPermissionDenied(),
          },
          if (_showFlash)
            Container(color: Colors.white).animate().fadeOut(duration: 150.ms),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (_controller == null || _initializeControllerFuture == null) {
      return const Center(
        child: Text('Caméra indisponible', style: TextStyle(color: Colors.white54)),
      );
    }

    return FutureBuilder<void>(
      future: _initializeControllerFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(_controller!),
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _takePhotoAndIdentify,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.green, width: 4),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildConfirmation() {
    final suggestion = _suggestions[_suggestionIndex];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_lastPhoto != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(_lastPhoto!, height: 260, fit: BoxFit.cover),
            ).animate().fadeIn(duration: 350.ms).scale(begin: const Offset(0.92, 0.92)),
          const SizedBox(height: 24),
          Text(
            'On dirait un(e) ${suggestion.name} !',
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ).animate(delay: 150.ms).fadeIn(duration: 350.ms).slideY(begin: 0.2, end: 0),
          const SizedBox(height: 4),
          Text(
            suggestion.scientificName,
            style: const TextStyle(color: Colors.white54, fontStyle: FontStyle.italic),
          ).animate(delay: 250.ms).fadeIn(duration: 350.ms),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _rejectSuggestion,
                icon: const Icon(Icons.close),
                label: const Text('Non'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey.shade800,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _confirmSuggestion,
                icon: const Icon(Icons.check),
                label: const Text('Oui, c\'est ça'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
              ),
            ],
          ).animate(delay: 350.ms).fadeIn(duration: 350.ms),
        ],
      ),
    );
  }

  Widget _buildNotFound() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.help_outline, size: 64, color: Colors.white38),
            const SizedBox(height: 16),
            const Text(
              'On n\'a pas réussi à identifier cet animal.',
              style: TextStyle(color: Colors.white70, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _resetToIdle,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionDenied() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.no_photography, size: 64, color: Colors.white38),
            const SizedBox(height: 16),
            const Text(
              'L\'accès à la caméra est nécessaire pour capturer des animaux.',
              style: TextStyle(color: Colors.white70, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                final status = await Permission.camera.status;
                if (status.isPermanentlyDenied) {
                  openAppSettings();
                } else {
                  await _setupCamera();
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Autoriser la caméra'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenteredLoader extends StatelessWidget {
  final String label;
  const _CenteredLoader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.pets, color: Colors.green, size: 40)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(
                duration: 600.ms,
                begin: const Offset(0.85, 0.85),
                end: const Offset(1.15, 1.15),
              ),
          const SizedBox(height: 16),
          const CircularProgressIndicator(color: Colors.green),
          const SizedBox(height: 16),
          Text(label, style: const TextStyle(color: Colors.white70))
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fadeIn(duration: 800.ms)
              .then()
              .fadeOut(duration: 800.ms),
        ],
      ),
    );
  }
}
