import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/affiliation_product.dart';
import '../services/affiliation_service.dart';

/// Ouvre la fiche du produit chez le marchand, tag d'affiliation compris, et
/// enregistre le clic (best-effort). Partagé par l'onglet Produits (S114) et
/// les produits conseillés en fin de parcours (S137).
Future<void> ouvrirProduit(
  BuildContext context,
  AffiliationService service,
  AffiliationProduct product,
) async {
  unawaited(service.recordClick(product.id));
  final uri = Uri.tryParse(service.affiliateUrl(product.productUrl));
  if (uri == null) {
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched) {
    messenger?.showSnackBar(
      const SnackBar(content: Text('Impossible d’ouvrir le lien produit.')),
    );
  }
}

/// Carte d'un produit : vignette, titre, description et bouton d'achat.
class AffiliationProductCard extends StatelessWidget {
  const AffiliationProductCard({
    super.key,
    required this.product,
    required this.onOpen,
  });

  final AffiliationProduct product;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image du produit (SIG-20261123091144) : chargée en ligne,
                // rien n'est affiché hors connexion.
                if (product.imageUrl.isNotEmpty) ...[
                  _ProductImage(url: product.imageUrl),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (product.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(product.description),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.shopping_cart_outlined),
                label: const Text('Acheter'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Libellé du lien vers la fiche produit, selon le réseau d'affiliation.
String libelleVoirProduit() => AffiliationService.network == 'amazon'
    ? 'Voir sur Amazon'
    : 'Voir le produit';

/// Bloc de produits rattachés au parcours (S137) : « Produits recommandés » sur une
/// étape, « Le matériel de ce parcours » en fin de parcours. Lignes compactes, pour
/// ne pas noyer les consignes ; mention d'affiliation en dessous.
class ProduitsDuParcoursBloc extends StatelessWidget {
  const ProduitsDuParcoursBloc({
    super.key,
    required this.titre,
    required this.produits,
    required this.onOpen,
    this.note,
  });

  final String titre;
  final List<AffiliationProduct> produits;

  /// Phrase sous la liste (fin de parcours : renvoi à l'onglet Produits).
  final String? note;
  final ValueChanged<AffiliationProduct> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1),
        const SizedBox(height: 12),
        Text(titre, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        for (final produit in produits)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                if (produit.imageUrl.isNotEmpty) ...[
                  _ProductImage(url: produit.imageUrl, size: 48),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    produit.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => onOpen(produit),
                  child: Text(libelleVoirProduit()),
                ),
              ],
            ),
          ),
        if (note != null && note!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(note!, style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 4),
        AffiliationDisclosure(text: AffiliationService.disclosure, radius: 8),
      ],
    );
  }
}

/// Vignette carrée du produit ; en cas d'échec (hors ligne, lien mort), la
/// vignette disparaît au lieu d'afficher une erreur.
class _ProductImage extends StatefulWidget {
  const _ProductImage({required this.url, this.size = 80});

  final String url;
  final double size;

  @override
  State<_ProductImage> createState() => _ProductImageState();
}

class _ProductImageState extends State<_ProductImage> {
  bool _echec = false;

  @override
  Widget build(BuildContext context) {
    if (_echec) {
      return const SizedBox.shrink();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        widget.url,
        key: const ValueKey('produit-image'),
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_echec) {
              setState(() => _echec = true);
            }
          });
          return SizedBox(width: widget.size, height: widget.size);
        },
      ),
    );
  }
}

/// Mention de divulgation d'affiliation (obligatoire là où figurent les liens).
/// Ne rend rien si le texte est vide.
class AffiliationDisclosure extends StatelessWidget {
  const AffiliationDisclosure({super.key, required this.text, this.radius = 0});

  final String text;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(radius),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline,
              size: 18, color: scheme.onSecondaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
