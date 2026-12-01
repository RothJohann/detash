import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../config/genapp_branding.dart';
import '../config/runtime_config.dart';
import '../services/affiliation_service.dart';
import '../services/store_capture_service.dart';
import 'admin_screen.dart';
import 'affiliation_screen.dart';
import 'home_screen.dart';
import 'signalements_screen.dart';
import 'workflow_screen.dart';

class AppShellScreen extends StatefulWidget {
  const AppShellScreen({super.key, this.storeCaptureService});

  /// Injectable pour les tests ; par défaut, l'APPGEN de l'Admin.
  final StoreCaptureService? storeCaptureService;

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  String _onglet = 'accueil';
  bool _showSignalements = false;
  String _backendUrl = RuntimeConfig.defaultBackendUrl;
  String _appgenBackendUrl = RuntimeConfig.defaultAppgenBackendUrl;

  // Captures pour le Store (S106, UI-20261128-194) : la vue devient celle de
  // l'app publiée, et un panneau hors du cadre capturé envoie l'écran à APPGEN.
  final GlobalKey _cadreCapture = GlobalKey();
  bool _modeCapture = false;
  bool _envoiEnCours = false;
  int _capturesEnvoyees = 0;
  int? _capturesDuProjet;
  String? _erreurCapture;

  StoreCaptureService get _captureService =>
      widget.storeCaptureService ??
      StoreCaptureService(appgenBackendUrl: _appgenBackendUrl);

  Future<void> _capturer() async {
    final boundary = _cadreCapture.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || _envoiEnCours) {
      return;
    }
    setState(() {
      _envoiEnCours = true;
      _erreurCapture = null;
    });
    try {
      final ratio = MediaQuery.devicePixelRatioOf(context);
      final marges = MediaQuery.viewPaddingOf(context);
      final fond = Theme.of(context).scaffoldBackgroundColor.toARGB32();
      final image = await boundary.toImage(pixelRatio: ratio);
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final largeur = image.width;
      final hauteur = image.height;
      image.dispose();
      if (rgba == null) {
        throw StateError('capture vide');
      }
      final png = normaliserCapture(
        rgba.buffer.asUint8List(),
        largeur,
        hauteur,
        fondArgb: fond,
        rognerHaut: (marges.top * ratio).round(),
        rognerBas: (marges.bottom * ratio).round(),
      );
      final total =
          await _captureService.envoyer(png, genappSlug: GenappBranding.slug);
      if (!mounted) {
        return;
      }
      setState(() {
        _capturesEnvoyees += 1;
        _capturesDuProjet = total;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _erreurCapture = 'Envoi impossible : $error');
      }
    } finally {
      if (mounted) {
        setState(() => _envoiEnCours = false);
      }
    }
  }

  void _basculerModeCapture(bool actif) {
    setState(() {
      _modeCapture = actif;
      _showSignalements = false;
      _erreurCapture = null;
      if (actif) {
        _capturesEnvoyees = 0;
        _capturesDuProjet = null;
        if (_onglet == 'admin') {
          _onglet = 'accueil';
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final workflowTabLabel = GenappBranding.workflowDisplayLabel;
    // Build épuré (S026, D-038): retire le dogfooding (Admin, OTA, signalement).
    // Le mode capture montre la même vue que l'app publiée.
    final epuree = RuntimeConfig.epuree;
    final vuePubliee = epuree || _modeCapture;
    final onglets = <String>[
      'accueil',
      'parcours',
      if (!vuePubliee) 'admin',
      if (AffiliationService.isEnabled) 'produits',
    ];
    final onglet = onglets.contains(_onglet) ? _onglet : 'accueil';
    final Widget page = switch (onglet) {
      'parcours' => WorkflowScreen(backendUrl: _backendUrl),
      'admin' => AdminScreen(
          initialBackendUrl: _backendUrl,
          initialAppgenBackendUrl: _appgenBackendUrl,
          onSaveBackendUrl: (value) {
            if (value.isEmpty) {
              return;
            }
            setState(() {
              _showSignalements = false;
              _backendUrl = value;
            });
          },
          onSaveAppgenBackendUrl: (value) {
            if (value.isEmpty) {
              return;
            }
            setState(() {
              _showSignalements = false;
              _appgenBackendUrl = value;
            });
          },
        ),
      'produits' => AffiliationScreen(backendUrl: _backendUrl),
      _ =>
        HomeScreen(onOpenWorkflow: () => setState(() => _onglet = 'parcours')),
    };
    final body = (_showSignalements && !vuePubliee)
        ? SignalementsScreen(
            appgenBackendUrl: _appgenBackendUrl,
            genappBackendUrl: _backendUrl,
            onOpenAdmin: () => setState(() {
              _showSignalements = false;
              _onglet = 'admin';
            }),
          )
        : page;

    final scaffold = Scaffold(
      appBar: AppBar(
        // Sur l'Accueil, le logo porte déjà le nom : pas de titre en double
        // (audit S175, n° 14).
        title: Text(
          onglet == 'accueil' && !_showSignalements ? '' : GenappBranding.title,
        ),
        actions: [
          if (!vuePubliee)
            IconButton(
              onPressed: () => _basculerModeCapture(true),
              icon: const Icon(Icons.photo_camera_outlined),
              tooltip: 'Captures pour le Store',
            ),
          if (!vuePubliee)
            IconButton(
              onPressed: () => setState(() {
                _showSignalements = !_showSignalements;
              }),
              icon: Icon(
                _showSignalements ? Icons.close : Icons.bug_report_outlined,
              ),
              tooltip: _showSignalements ? 'Fermer Signalements' : 'Signaler',
            ),
        ],
      ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: onglets.indexOf(onglet),
        onDestinationSelected: (index) => setState(() {
          _showSignalements = false;
          _onglet = onglets[index];
        }),
        destinations: [
          for (final id in onglets)
            switch (id) {
              'parcours' => NavigationDestination(
                  icon: const Icon(Icons.alt_route_outlined),
                  selectedIcon: const Icon(Icons.alt_route),
                  label: workflowTabLabel,
                ),
              'admin' => const NavigationDestination(
                  icon: Icon(Icons.admin_panel_settings_outlined),
                  selectedIcon: Icon(Icons.admin_panel_settings),
                  label: 'Admin',
                ),
              'produits' => const NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront),
                  label: 'Produits',
                ),
              _ => const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Accueil',
                ),
            },
        ],
      ),
    );

    if (epuree) {
      return scaffold;
    }
    return Stack(
      children: [
        RepaintBoundary(key: _cadreCapture, child: scaffold),
        if (_modeCapture)
          Positioned(
            right: 12,
            bottom: 96,
            child: SafeArea(child: _panneauCapture(context)),
          ),
      ],
    );
  }

  /// Hors du cadre capturé : il n'apparaît jamais sur les captures.
  Widget _panneauCapture(BuildContext context) {
    final theme = Theme.of(context);
    final compte = _capturesEnvoyees == 0
        ? 'Aucune capture envoyée'
        : '$_capturesEnvoyees envoyée${_capturesEnvoyees > 1 ? 's' : ''}'
            '${_capturesDuProjet != null ? ' ($_capturesDuProjet au total)' : ''}';
    return Material(
      key: const Key('panneau-capture'),
      elevation: 6,
      borderRadius: BorderRadius.circular(16),
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: _envoiEnCours ? null : _capturer,
                icon: _envoiEnCours
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo_camera),
                label: const Text('Capturer'),
              ),
              const SizedBox(height: 6),
              Text(compte, style: theme.textTheme.bodySmall),
              if (_erreurCapture != null)
                Text(
                  _erreurCapture!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.error),
                ),
              TextButton(
                onPressed: () => _basculerModeCapture(false),
                child: const Text('Terminer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
