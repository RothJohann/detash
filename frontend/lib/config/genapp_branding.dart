class GenappBranding {
  static const String slug = "detash";
  static const String title = "Detash";
  static const String workflowTabLabel = "Détacher";

  /// Phrase de description saisie au début des Spécificités (`q_app_description`),
  /// injectée à la génération (audit S175, n° 1).
  static const String description = "Detash guide pas à pas pour enlever une tache sur un vêtement sans l'abîmer, entièrement hors ligne.";

  /// Logo du projet (`logos/logo.png`), copié ici à la génération s'il existe.
  static const String logoAsset = 'assets/branding/logo.png';

  /// Le logo affiche-t-il déjà le nom de l'app (réponse à `q_logo_nom`) ? Vrai
  /// seulement si un logo existe et que le startuper l'a dit : l'Accueil ne
  /// répète alors pas le nom en titre (audit S175, n° 14). Par défaut, le nom
  /// s'affiche sous le logo, car beaucoup de logos ne sont qu'une icône.
  static const bool logoAvecNom = true;

  /// Description à montrer, vide tant que la génération ne l'a pas remplie.
  static String get descriptionAffichee {
    final texte = description.trim();
    return texte.startsWith('__') ? '' : texte;
  }

  static String get workflowDisplayLabel {
    final label = workflowTabLabel.trim();
    if (label.isEmpty || label.startsWith('__')) {
      return 'Workflow';
    }
    return label;
  }

  static String get launchWorkflowLabel {
    final label = workflowDisplayLabel;
    if (label.isEmpty) {
      return 'Lancer le workflow';
    }
    if (label.toLowerCase() == 'workflow') {
      return 'Lancer le workflow';
    }
    return 'Lancer $label';
  }
}
