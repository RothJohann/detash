import 'package:appgen_graph_runtime/appgen_graph_runtime.dart';
import 'package:flutter/material.dart';

import '../config/genapp_branding.dart';
import '../models/affiliation_product.dart';
import '../services/affiliation_service.dart';
import '../services/local_graph_repository.dart';
import '../services/produits_parcours.dart';
import '../widgets/affiliation_widgets.dart';

class WorkflowScreen extends StatefulWidget {
  const WorkflowScreen({
    super.key,
    required this.backendUrl,
  });

  final String backendUrl;

  @override
  State<WorkflowScreen> createState() => _WorkflowScreenState();
}

class _WorkflowScreenState extends State<WorkflowScreen> {
  final LocalGraphRepository _repository = const LocalGraphRepository();
  late final AffiliationService _affiliation =
      AffiliationService(backendUrl: widget.backendUrl);

  /// Produits rattachés aux besoins des étapes (S137, D-064) : montrés à
  /// l'étape (« Produits recommandés ») et récapitulés en fin de parcours (« Le matériel de ce parcours »).
  ProduitsDuParcours _produits =
      ProduitsDuParcours(const <AffiliationProduct>[]);

  Map<String, dynamic>? _graph;
  GraphRuntimePayload? _payload;
  String? _error;
  bool _loading = true;

  /// Exécution locale du parcours (S136): la GENAPP publiée déroule son
  /// graphe sans backend joignable (D-033 topologie a).
  static const GraphRuntime _runtime = LocalGraphRuntime();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    if (_produits.estVide) {
      try {
        _produits = ProduitsDuParcours(await _affiliation.loadProducts());
      } catch (_) {
        // Sans catalogue lisible, le parcours se déroule sans produits.
      }
    }

    try {
      final graph = await _repository.loadDefaultGraph();
      await _runtime.validateGraph(graph);
      final payload = await _runtime.start(graph);
      if (!mounted) {
        return;
      }
      setState(() {
        _graph = graph;
        _payload = payload;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _answer(dynamic value) async {
    final graph = _graph;
    final payload = _payload;
    if (graph == null || payload == null) {
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final updated =
          await _runtime.answer(graph, payload.state.toJson(), value);
      if (!mounted) {
        return;
      }
      setState(() {
        _payload = updated;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  /// Moteur local du parcours, pour le retour et l'avancement.
  GraphEngine? get _engine {
    final graph = _graph;
    if (graph == null) {
      return null;
    }
    try {
      return GraphEngine(graph);
    } catch (_) {
      return null;
    }
  }

  bool get _peutRevenir {
    final payload = _payload;
    final engine = _engine;
    if (payload == null || engine == null) {
      return false;
    }
    return engine.canGoBack(GraphState.fromJson(payload.state.toJson()));
  }

  /// Retour à l'étape montrée précédente : les aiguillages et étapes masquées
  /// de l'historique sont sautés (SIG-20261129123655 : « Retour étape » restait
  /// sur place après un aiguillage).
  Future<void> _goBackOneStep() async {
    final payload = _payload;
    final graph = _graph;
    final engine = _engine;
    if (payload == null || graph == null || engine == null) {
      return;
    }
    final etat = GraphState.fromJson(payload.state.toJson());
    final retour = engine.back(etat);
    if (retour.currentNodeId == etat.currentNodeId) {
      return;
    }
    final state = retour.toJson();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updated = await _runtime.start(graph, state: state);
      if (!mounted) {
        return;
      }
      setState(() {
        _payload = updated;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  String _nodeLabelById(String nodeId) {
    final graph = _graph;
    final nodes = graph?['nodes'];
    if (nodes is! List) {
      return nodeId;
    }
    for (final rawNode in nodes) {
      if (rawNode is! Map) {
        continue;
      }
      final node = Map<String, dynamic>.from(rawNode);
      if ((node['id'] ?? '').toString() != nodeId) {
        continue;
      }
      final title = (node['title'] ?? '').toString().trim();
      if (title.isNotEmpty) {
        return title;
      }
      final prompt = (node['prompt'] ?? '').toString().trim();
      if (prompt.isNotEmpty) {
        return prompt;
      }
      final summary = (node['summary'] ?? '').toString().trim();
      if (summary.isNotEmpty) {
        return summary;
      }
      return nodeId;
    }
    return nodeId;
  }

  /// « Produits recommandés » sous les consignes d'une étape dont les besoins ont des
  /// produits rattachés. Rien sinon : pas de bloc vide.
  List<Widget> _produitsDeLEtape(
    BuildContext context,
    Map<String, dynamic> node,
    Map<String, dynamic> answers,
  ) {
    // « Produits recommandés » plutôt que « Où les trouver » (SIG-20261129172947).
    return _bloc(context, 'Produits recommandés', _produits.pourEtape(node));
  }

  /// « Le matériel de ce parcours » en fin de parcours : produits des étapes
  /// traversées et de la fin, sans doublon. Titre neutre (2026-11-26) : il vaut
  /// pour un achat unique comme pour un consommable.
  List<Widget> _produitsDeLaFin(
    BuildContext context,
    Map<String, dynamic> node,
    Map<String, dynamic> answers,
  ) {
    final historique = _payload?.state.history ?? const <String>[];
    return _bloc(
      context,
      'Le matériel de ce parcours',
      _produits.recapitulatif(_graph, historique, node),
      // Tutoiement, comme le reste de la GENAPP (audit S175, n° 11).
      note: "Retrouve ces produits à tout moment dans l'onglet Produits.",
    );
  }

  List<Widget> _bloc(
    BuildContext context,
    String titre,
    List<AffiliationProduct> produits, {
    String? note,
  }) {
    if (produits.isEmpty) {
      return const <Widget>[];
    }
    return <Widget>[
      ProduitsDuParcoursBloc(
        titre: titre,
        produits: produits,
        note: note,
        onOpen: (produit) => ouvrirProduit(context, _affiliation, produit),
      ),
    ];
  }

  /// Étapes montrées / (montrées + restantes au plus court) : l'ancien calcul
  /// divisait par tous les nœuds du graphe (11 % après dix étapes, audit S175).
  double _computeProgress() {
    final payload = _payload;
    final engine = _engine;
    if (payload == null || engine == null) {
      return 0;
    }
    if (payload.isFinished) {
      return 1;
    }
    return engine.avancement(GraphState.fromJson(payload.state.toJson()));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _payload == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Erreur runtime: $_error'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _start,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    final payload = _payload;
    if (payload == null) {
      return const Center(child: Text('Aucun payload runtime.'));
    }

    final peutRevenir = _peutRevenir;
    // Le bouton retour du téléphone remonte aussi d'une étape dans le parcours.
    return PopScope(
      canPop: !peutRevenir,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && peutRevenir && !_loading) {
          _goBackOneStep();
        }
      },
      child: _vue(payload, peutRevenir),
    );
  }

  Widget _vue(GraphRuntimePayload payload, bool peutRevenir) {
    return GraphWorkflowView(
      payload: payload,
      // Présentation pour l'utilisateur final (audit S175) : ni en-tête, ni fil
      // d'étapes, ni type d'étape ; « Étape précédente » en haut.
      presentation: GraphWorkflowPresentation.genapp,
      canGoBack: peutRevenir,
      // Textes vus par l'utilisateur final de la GENAPP (SIG-20261125150120) : plus de
      // vocabulaire d'atelier (« workflow », « socle invariant »).
      graphTitle: GenappBranding.workflowDisplayLabel,
      graphDescription: '',
      projectId: 'GENAPP',
      backendUrl: widget.backendUrl,
      progress: _computeProgress(),
      loading: _loading,
      debugMode: false,
      workflowLabel: GenappBranding.title,
      restartLabel: 'Recommencer depuis le début',
      endLabel: 'Résultat',
      showCollectedAnswers: false,
      actionContentBuilder: _produitsDeLEtape,
      endContentBuilder: _produitsDeLaFin,
      labelById: _nodeLabelById,
      onAnswer: _answer,
      onBack: _goBackOneStep,
      onRestart: _start,
    );
  }
}
