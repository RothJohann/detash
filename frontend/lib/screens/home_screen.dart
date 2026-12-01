import 'package:flutter/material.dart';

import '../config/genapp_branding.dart';

/// Accueil de la GENAPP (audit S175, n° 1, 2026-11-29) : logo, nom, phrase de
/// description et bouton « Commencer », tirés des données de génération.
/// L'ancien Accueil montrait le texte technique du modèle (« Socle invariant V0 »).
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenWorkflow,
  });

  final VoidCallback onOpenWorkflow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = GenappBranding.descriptionAffichee;
    final titre = Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Text(
        GenappBranding.title,
        key: const Key('accueil-titre'),
        textAlign: TextAlign.center,
        style: theme.textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Le nom n'apparaît qu'une fois (audit S175, n° 14) : en titre sous
              // le logo, sauf si le logo le porte déjà (donnée de génération).
              Image.asset(
                GenappBranding.logoAsset,
                key: const Key('accueil-logo'),
                width: 200,
                height: 160,
                fit: BoxFit.contain,
                // Pas de logo : un motif sobre, et le nom en titre de toute façon.
                errorBuilder: (context, error, stackTrace) => Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Container(
                        width: 120,
                        height: 120,
                        color: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.auto_awesome,
                          size: 56,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    if (GenappBranding.logoAvecNom) titre,
                  ],
                ),
              ),
              if (!GenappBranding.logoAvecNom) titre,
              if (description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: onOpenWorkflow,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(220, 52),
                  textStyle: theme.textTheme.titleMedium,
                ),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Commencer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
