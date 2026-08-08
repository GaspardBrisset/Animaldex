import 'package:flutter/material.dart';
import '../services/auth_service.dart';

/// Affiche une image réseau qui nécessite une authentification (nos propres
/// photos hébergées en base, servies via /api/captures/:id/photo).
/// Le token est ajouté en query param car Image.network ne gère pas bien
/// les headers personnalisés dans tous les contextes (ex: cache disque).
class AuthenticatedNetworkImage extends StatelessWidget {
  final String url;
  final BoxFit fit;

  const AuthenticatedNetworkImage({super.key, required this.url, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: AuthService().getToken(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(color: Colors.grey.shade900);
        }

        final authedUrl = '$url?token=${snapshot.data}';
        return Image.network(
          authedUrl,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.grey.shade900,
            child: const Icon(Icons.broken_image, color: Colors.white24),
          ),
        );
      },
    );
  }
}
