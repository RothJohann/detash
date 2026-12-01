import '../models/affiliation_product.dart';

/// Produits rattachés aux besoins des étapes du parcours (S137, D-064).
///
/// Le parcours déclare sur ses étapes `action` et `end` des besoins :
/// `besoins: [{id, libelle, produits: [id de produit]}]`. Les produits viennent de
/// `assets/affiliation/products.json`, avec leur identifiant du cockpit.
class ProduitsDuParcours {
  ProduitsDuParcours(List<AffiliationProduct> produits)
      : _parId = {
          for (final p in produits)
            if (p.id.isNotEmpty) p.id: p,
        };

  final Map<String, AffiliationProduct> _parId;

  bool get estVide => _parId.isEmpty;

  /// Produits rattachés aux besoins de cette étape, dans l'ordre, sans doublon.
  List<AffiliationProduct> pourEtape(Map<String, dynamic>? node) {
    final resultat = <AffiliationProduct>[];
    final besoins = node?['besoins'];
    if (besoins is! List) {
      return resultat;
    }
    for (final besoin in besoins) {
      final ids = besoin is Map ? besoin['produits'] : null;
      if (ids is! List) {
        continue;
      }
      for (final id in ids) {
        final produit = _parId[id.toString()];
        if (produit != null && !resultat.contains(produit)) {
          resultat.add(produit);
        }
      }
    }
    return resultat;
  }

  /// Récapitulatif de fin : produits des étapes traversées puis de la fin.
  List<AffiliationProduct> recapitulatif(
    Map<String, dynamic>? graph,
    List<String> historique,
    Map<String, dynamic> fin,
  ) {
    final noeuds = <String, Map<String, dynamic>>{};
    final bruts = graph?['nodes'];
    if (bruts is List) {
      for (final brut in bruts) {
        if (brut is Map) {
          noeuds[(brut['id'] ?? '').toString()] =
              Map<String, dynamic>.from(brut);
        }
      }
    }
    final resultat = <AffiliationProduct>[];
    for (final node in [...historique.map((id) => noeuds[id]), fin]) {
      for (final produit in pourEtape(node)) {
        if (!resultat.contains(produit)) {
          resultat.add(produit);
        }
      }
    }
    return resultat;
  }
}
