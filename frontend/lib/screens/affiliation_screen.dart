import 'package:flutter/material.dart';

import '../models/affiliation_product.dart';
import '../services/affiliation_service.dart';
import '../widgets/affiliation_widgets.dart';

/// Écran du module d'affiliation (S114): liste de produits + achat via lien
/// affilié (tag ajouté automatiquement).
class AffiliationScreen extends StatefulWidget {
  const AffiliationScreen({super.key, required this.backendUrl});

  final String backendUrl;

  @override
  State<AffiliationScreen> createState() => _AffiliationScreenState();
}

class _AffiliationScreenState extends State<AffiliationScreen> {
  late final AffiliationService _service =
      AffiliationService(backendUrl: widget.backendUrl);
  late final Future<List<AffiliationProduct>> _future = _service.loadProducts();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AffiliationProduct>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final products = snapshot.data ?? const <AffiliationProduct>[];
        final Widget content = products.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Aucun produit. Éditer assets/affiliation/products.json.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: products.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final product = products[index];
                  return AffiliationProductCard(
                    product: product,
                    onOpen: () => ouvrirProduit(context, _service, product),
                  );
                },
              );
        return Column(
          children: [
            AffiliationDisclosure(text: AffiliationService.disclosure),
            Expanded(child: content),
          ],
        );
      },
    );
  }
}
