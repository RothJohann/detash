import 'package:flutter_test/flutter_test.dart';

import 'package:genapp_template_frontend/models/affiliation_product.dart';
import 'package:genapp_template_frontend/services/produits_parcours.dart';

/// S137 (D-064) : produits rattachés aux besoins des étapes du parcours.
void main() {
  AffiliationProduct produit(String id) => AffiliationProduct(
        id: id,
        title: id,
        productUrl: 'https://www.amazon.fr/dp/$id',
      );

  final produits = ProduitsDuParcours([
    produit('terre'),
    produit('vaisselle'),
    produit('fiel'),
  ]);

  final graph = <String, dynamic>{
    'nodes': [
      {'id': 'q_tache', 'type': 'question'},
      {
        'id': 'p_gras',
        'type': 'action',
        'besoins': [
          {
            'id': 'poudre',
            'libelle': 'Poudre absorbante',
            'produits': ['terre', 'inconnu'],
          },
          {
            'id': 'degraissant',
            'libelle': 'Liquide vaisselle',
            'produits': ['vaisselle', 'terre'],
          },
        ],
      },
      {'id': 'm1_gras', 'type': 'action'},
    ],
  };

  test("une étape montre ses produits dans l'ordre, sans doublon ni inconnu",
      () {
    final etape = (graph['nodes'] as List)[1] as Map<String, dynamic>;
    expect(
      produits.pourEtape(etape).map((p) => p.id),
      ['terre', 'vaisselle'],
    );
    expect(produits.pourEtape({'id': 'm1_gras'}), isEmpty);
    expect(produits.pourEtape(null), isEmpty);
  });

  test('la fin récapitule les étapes traversées puis la fin', () {
    final fin = <String, dynamic>{
      'id': 'fin_gras',
      'type': 'end',
      'besoins': [
        {
          'id': 'savon',
          'libelle': 'Savon au fiel',
          'produits': ['fiel', 'terre'],
        },
      ],
    };
    expect(
      produits
          .recapitulatif(graph, ['q_tache', 'p_gras', 'm1_gras'], fin)
          .map((p) => p.id),
      ['terre', 'vaisselle', 'fiel'],
    );
    // Étape non traversée : ses produits ne remontent pas.
    expect(
      produits.recapitulatif(graph, ['q_tache'], fin).map((p) => p.id),
      ['fiel', 'terre'],
    );
  });
}
