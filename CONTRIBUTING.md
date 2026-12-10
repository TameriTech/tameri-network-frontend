# Contribution et passation

## Du ticket à la revue

1. Ouvrir ou reprendre une issue GitHub. Indiquer le contexte, le résultat attendu, les critères d’acceptation et les dépendances. Pour un bug, joindre les étapes de reproduction, le résultat attendu et le résultat observé.
2. Partir de la branche cible convenue dans l’issue. Nommer la branche selon le changement, par exemple `feat/inscription`, `fix/connexion` ou `docs/recette-android`.
3. Ouvrir une PR ciblée et la relier à l’issue. Pour une évolution qui touche les deux dépôts, relier les deux PR et préciser leur ordre d’intégration et les révisions compatibles.
4. Exécuter les vérifications pertinentes, joindre les résultats et décrire les écarts. Faire relire la PR et contrôler les checks GitHub avant intégration.
5. Mettre à jour l’issue avec le résultat de la recette. Fermer l’issue lorsque ses critères d’acceptation sont vérifiés.

## Reprendre un travail en cours

Retrouver l’issue, la PR et la dernière révision essayée. Vérifier la branche de base et les dépendances avant de poursuivre. Consigner dans l’issue ce bloc de passation lorsque le travail change de main ou s’interrompt.

- **État et objectif** — résultat atteint, résultat restant et critères d’acceptation.
- **Références** — branches, SHA des deux dépôts si concernés, PR et checks GitHub.
- **Validation** — environnement, commandes exécutées, résultats et contrôles à rejouer.
- **Suite** — prochain geste concret, blocage éventuel, responsable et décision attendue.

## Définition de terminé

- Critères d’acceptation vérifiés et résultats traçables dans la PR ou l’issue.
- Tests adaptés au changement et checks GitHub examinés.
- Documentation, exemples et instructions de recette synchronisés avec le changement.
- Pour une livraison, version, artefact, environnements concernés et procédure de retour arrière consignés au même endroit.

## Références et accès

Les README et guides versionnés décrivent les procédures réutilisables. Les issues portent les décisions, l’avancement et les preuves de recette. Reporter dans GitHub les consignes techniques reçues ailleurs dès qu’elles deviennent nécessaires à la reprise.

Le backend est un dépôt privé. Demander à un administrateur de l’organisation l’accès via son compte GitHub. Utiliser des comptes et données de test. Garder les secrets, fichiers `.env`, clés de signature et données personnelles hors des commits, issues, PR et journaux partagés.
