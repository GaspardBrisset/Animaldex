import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/animal.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/page_transitions.dart';
import 'human_easter_egg_screen.dart';
import 'capture_reveal_screen.dart';

enum _CameraFlowState { idle, capturing, identifying, confirming, notFound, permissionDenied }

class CameraScreen extends StatefulWidget {
  final String countryCode;

  const CameraScreen({super.key, required this.countryCode});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ApiService _apiService = ApiService();

  CameraController? _controller;
  Future<void>? _initializeControllerFuture;

  _CameraFlowState _state = _CameraFlowState.idle;
  Uint8List? _lastPhoto;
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
      // Octets en mémoire (pas de chemin de fichier) : fonctionne aussi sur le web.
      final photo = await xFile.readAsBytes();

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

    // Le serveur enregistre la capture et renvoie la fiche complète de l'animal
    // (rangé "hors catalogue" s'il n'est pas dans le catalogue du pays).
    final ({Animal animal, CaptureReward reward}) result;
    try {
      result = await _apiService.capture(
        animalId: suggestion.taxonId,
        country: widget.countryCode,
        photo: _lastPhoto,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
      _resetToIdle();
      return;
    }

    if (!mounted) return;

    await Navigator.push(
      context,
      fadeScaleRoute(
        CaptureRevealScreen(
          photo: _lastPhoto!,
          animal: result.animal,
          reward: result.reward,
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
    final idle = _state == _CameraFlowState.idle;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: idle ? _buildCameraPreview() : GameBackground(child: SafeArea(child: _buildStateBody())),
          ),
          // Titre par-dessus la caméra
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text('Capturer', style: gameHeading(size: 30)),
            ),
          ),
          if (_showFlash)
            Positioned.fill(child: Container(color: Colors.white).animate().fadeOut(duration: 150.ms)),
        ],
      ),
    );
  }

  Widget _buildStateBody() {
    return switch (_state) {
      _CameraFlowState.idle => _buildCameraPreview(),
      _CameraFlowState.capturing => const _CenteredLoader(label: 'Prise de la photo...'),
      _CameraFlowState.identifying => const _CenteredLoader(label: 'Analyse en cours...'),
      _CameraFlowState.confirming => _buildConfirmation(),
      _CameraFlowState.notFound => _buildNotFound(),
      _CameraFlowState.permissionDenied => _buildPermissionDenied(),
    };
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
            const _ViewfinderFrame(),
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
                      border: Border.all(color: kAccent, width: 5),
                      boxShadow: [BoxShadow(color: kAccent.withValues(alpha: 0.5), blurRadius: 16)],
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
              child: Image.memory(_lastPhoto!, height: 260, fit: BoxFit.cover),
            ).animate().fadeIn(duration: 350.ms).scale(begin: const Offset(0.92, 0.92)),
          const SizedBox(height: 24),
          Text(
            'On dirait un(e) ${suggestion.name} !',
            style: gameHeading(size: 24),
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
                  backgroundColor: kSurface,
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: kSurfaceBorder),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _confirmSuggestion,
                icon: const Icon(Icons.check),
                label: const Text('Oui, c\'est ça'),
                style: gamePrimaryButtonStyle(vertical: 14),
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
            const Icon(Icons.help_outline_rounded, size: 64, color: kAccent),
            const SizedBox(height: 16),
            const Text(
              'On n\'a pas réussi à identifier cet animal.',
              style: TextStyle(color: Colors.white70, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _resetToIdle,
              style: gamePrimaryButtonStyle(vertical: 14),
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
            const Icon(Icons.no_photography_rounded, size: 64, color: kAccent),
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
              style: gamePrimaryButtonStyle(vertical: 14),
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
          const Icon(Icons.pets, color: kAccent, size: 40)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(
                duration: 600.ms,
                begin: const Offset(0.85, 0.85),
                end: const Offset(1.15, 1.15),
              ),
          const SizedBox(height: 16),
          const CircularProgressIndicator(color: kAccent),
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

/// Cadre de visée : quatre coins lumineux par-dessus l'aperçu de la caméra.
class _ViewfinderFrame extends StatelessWidget {
  const _ViewfinderFrame();

  @override
  Widget build(BuildContext context) {
    Widget corner({required bool top, required bool left}) {
      final side = BorderSide(color: kAccent.withValues(alpha: 0.9), width: 4);
      return Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          border: Border(
            top: top ? side : BorderSide.none,
            bottom: top ? BorderSide.none : side,
            left: left ? side : BorderSide.none,
            right: left ? BorderSide.none : side,
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(top && left ? 12 : 0),
            topRight: Radius.circular(top && !left ? 12 : 0),
            bottomLeft: Radius.circular(!top && left ? 12 : 0),
            bottomRight: Radius.circular(!top && !left ? 12 : 0),
          ),
        ),
      );
    }

    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(36, 90, 36, 140),
        child: Stack(
          children: [
            Align(alignment: Alignment.topLeft, child: corner(top: true, left: true)),
            Align(alignment: Alignment.topRight, child: corner(top: true, left: false)),
            Align(alignment: Alignment.bottomLeft, child: corner(top: false, left: true)),
            Align(alignment: Alignment.bottomRight, child: corner(top: false, left: false)),
          ],
        ),
      ),
    );
  }
}
