import 'package:flutter/material.dart';
import '../models/home.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/page_transitions.dart';
import '../widgets/authenticated_network_image.dart';
import 'animal_detail_screen.dart';

const List<String> _months = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

/// Historique : toutes tes captures, de la plus récente à la plus ancienne, groupées par mois.
class HistoryScreen extends StatefulWidget {
  final VoidCallback? onGoCapture;
  const HistoryScreen({super.key, this.onGoCapture});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<HistoryEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().fetchCaptureHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameBackground(
        child: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  ),
                  Text('Historique', style: gameHeading(size: 28)),
                ],
              ),
              Expanded(
                child: FutureBuilder<List<HistoryEntry>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)),
                      );
                    }
                    final entries = snapshot.data!;
                    if (entries.isEmpty) return _buildEmpty();
                    return _buildList(entries);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.history_rounded, size: 52, color: kAccent),
            const SizedBox(height: 12),
            Text('Ton histoire commence ici', style: gameHeading(size: 18)),
            const SizedBox(height: 6),
            const Text(
              'Chaque animal que tu captures apparaîtra ici, du plus récent au plus ancien.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
            if (widget.onGoCapture != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  widget.onGoCapture!();
                },
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text('Prendre ma première photo'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<HistoryEntry> entries) {
    final children = <Widget>[];
    String? currentMonth;

    for (final e in entries) {
      final month = '${_months[e.capturedAt.month - 1]} ${e.capturedAt.year}';
      if (month != currentMonth) {
        currentMonth = month;
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(6, 16, 0, 8),
          child: Text(month, style: gameHeading(size: 14, color: Colors.white54)),
        ));
      }
      children.add(_HistoryTile(entry: e));
    }

    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: children);
  }
}

class _HistoryTile extends StatelessWidget {
  final HistoryEntry entry;
  const _HistoryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final animal = entry.animal;
    final color = categoryColor(animal.category);
    final d = entry.capturedAt;
    final date = '${d.day} ${_months[d.month - 1]}';

    return GestureDetector(
      onTap: () => Navigator.push(context, fadeScaleRoute(AnimalDetailScreen(animal: animal))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kSurfaceBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
              ),
              child: ClipOval(
                child: animal.userPhotoUrl != null
                    ? AuthenticatedNetworkImage(url: animal.userPhotoUrl!)
                    : (animal.photoUrl != null
                        ? Image.network(animal.photoUrl!, fit: BoxFit.cover)
                        : Icon(categoryIcon(animal.category), color: color)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(animal.name, style: gameHeading(size: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(animal.scientificName,
                      style: const TextStyle(color: Colors.white38, fontSize: 11, fontStyle: FontStyle.italic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Text(date, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
