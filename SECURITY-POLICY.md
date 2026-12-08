# Politique de Sécurité CI/CD — NexaNotes

Cette politique définit les règles de sécurité appliquées automatiquement par le pipeline CI/CD sur toutes les pull requests et sur la branche `main`.

## 1. Critères de blocage (Quality Gates)

Toute pull request vers `main` est **bloquée** (`exit-code: 1`) si l'un des contrôles suivants échoue :

| Contrôle | Outil | Périmètre | Seuil de blocage |
|---|---|---|---|
| Tests unitaires | Pytest | Code applicatif (`tests/`) | Tout test en échec |
| SAST | Semgrep | `p/python` + `rules/` | Gravité `ERROR` |
| Détection de secrets | Gitleaks | Historique Git complet (`fetch-depth: 0`) | Tout secret détecté non ignoré |
| SCA (Dépendances) | Trivy (`fs`) | Dépendances Python (`requirements*.txt`) | `CRITICAL`, `HIGH` avec correctif disponible (`ignore-unfixed: true`) |
| Scan d'image Docker | Trivy (`image`) | Image construite (`vuln,misconfig,secret`) | `CRITICAL`, `HIGH` avec correctif disponible (`ignore-unfixed: true`) |
| Scan IaC | Checkov | `infra/` (Terraform) & `k8s/` (Kubernetes) | Tout contrôle en échec non justifié |

## 2. Délais de correction (SLA) par gravité

| Gravité | Délai maximal de correction | Action en CI |
|---|---|---|
| **CRITICAL** | 24 heures (immédiat avant fusion) | Bloquant |
| **HIGH** | 7 jours (immédiat avant fusion sur PR) | Bloquant |
| **MEDIUM** | 30 jours | Non bloquant (suivi en backlog) |
| **LOW / INFO** | 90 jours / meilleur effort | Non bloquant |

## 3. Format et validation des exceptions

Une exception ne peut être accordée que lorsqu'aucun correctif compatible n'est disponible immédiatement ou qu'un contrôle ne s'applique pas au contexte.

### Règles obligatoires pour toute exception :
- **Trivy (`.trivyignore`)** : doit obligatoirement inclure l'identifiant CVE, la justification technique, le responsable nommé, le numéro de ticket et une date d'expiration (`exp:YYYY-MM-DD`, max 30 jours pour `HIGH`, 7 jours pour `CRITICAL`).
- **Gitleaks (`.gitleaksignore`)** : uniquement après révocation effective du secret chez le fournisseur, avec commentaire précisant la date de révocation et l'empreinte exacte.
- **Checkov (`.checkov.yaml`)** : un contrôle par ligne dans `skip-check`, commenté avec la justification métier/technique et un numéro de ticket.
- **Validation** : toute modification de `.trivyignore`, `.gitleaksignore`, `.checkov.yaml` ou `SECURITY-POLICY.md` requiert une revue par un membre de l'équipe sécurité via Pull Request.

## 4. Pratiques strictement interdites

- Commit de secrets, clés API, tokens ou mots de passe en clair dans le code ou la configuration.
- Exécution de conteneurs en tant qu'utilisateur `root` ou en mode `privileged: true`.
- Utilisation de tags flottants (`:latest`) en production ou d'actions GitHub tierces non épinglées par SHA complet.
- Fusion directe sur `main` ou contournement des status checks obligatoires (`force push` interdit).
