# EtherShield : rapport d'audit

**Équipe :** Adem Amri, Jameleddine Amri  **Enseignant :** Mohamed Amine Ben Rhouma  **Date :** 26/12/2026  **Module :** Blockchain SSIR

## 1. Périmètre et méthode

- 6 failles, chacune avec un contrat vulnérable et un contrat corrigé, testées uniquement sur des **réseaux locaux**
  (EVM de Forge, Anvil) avec des comptes et des fonds fictifs.
- Outils : Foundry 1.11.0 (Forge, Anvil), Solidity 0.8.24, OpenZeppelin 5.6.1, Slither 0.11.6.
- Tests : attaque *avant correction*, attaque bloquée *après correction*, non-régression, **fuzzing** et **invariants**
  (le coffre et la cagnotte détiennent toujours exactement la somme due aux utilisateurs). **24 tests passent.**
- Contre-vérification : en retirant volontairement la protection de F1, F2, F3, F5 ou F6, au moins un test échoue
  (pour F1, il faut retirer les deux protections). Pour F4, l'invariant échoue si la mise n'est plus remise à zéro.

## 2. Synthèse

Sévérité = impact × probabilité (séance 9).

| Réf. | Faille | Contrat vulnérable | Impact | Probabilité | Sévérité |
|------|--------|--------------------|--------|-------------|----------|
| F1 | Réentrance (SWC-107) | `CoffreVulnerable` | Élevé : fonds volés | Élevée | **Critique** |
| F2 | Contrôle d'accès manquant | `ConfigVulnerable` | Élevé : contrôle perdu | Élevée | **Critique** |
| F3 | Authentification par `tx.origin` (SWC-115) | `PortefeuilleVulnerable` | Élevé : fonds volés | Moyenne : la victime doit être piégée | **Élevée** |
| F4 | Déni de service (SWC-113) | `RemboursementVulnerable` | Moyen : fonds bloqués, non volés | Élevée | **Élevée** |
| F5 | Rejeu de signature (SWC-121) | `SignedVaultVulnerable` | Élevé : fonds volés | Élevée | **Critique** |
| F6 | Front-running (SWC-114) | `PuzzleVulnerable` | Moyen : seule la récompense est perdue | Moyenne : il faut surveiller le mempool | **Moyenne** |

## 3. Constats

Chaque faille a aussi une démonstration en direct sur Anvil : `./demo.sh <faille>`.

### F1. Réentrance, `withdraw()`

- **Cause.** Les ETH sont envoyés **avant** la mise à zéro du solde ; `receive()` peut rappeler `withdraw()`.
- **Impact.** La victime dépose 10 ETH, l'attaquant 1 : il repart avec **11 ETH**.
- **Preuve.** `test/Reentrancy.t.sol`.
- **Correctif.** Checks-Effects-Interactions et `nonReentrant` (`ReentrancyGuard`).
- **Validation.** L'attaque est annulée, le coffre garde ses 10 ETH ; le retrait normal fonctionne.
- **Limite.** Le verrou ne protège que ce contrat, pas d'autres contrats qui liraient son solde pendant l'appel.

### F2. Contrôle d'accès manquant, `setPrice()` et `setOwner()`

- **Cause.** Aucune vérification de l'appelant.
- **Impact.** Un inconnu met le prix à 0 et devient propriétaire.
- **Preuve.** `test/AccessControl.t.sol`.
- **Correctif.** Rôles `AccessControl` : seul `PRICE_MANAGER_ROLE` modifie le prix. `setOwner()` est supprimée ; seul
  `DEFAULT_ADMIN_ROLE` attribue les rôles.
- **Validation.** Un inconnu ne peut ni changer le prix ni s'attribuer un rôle (`AccessControlUnauthorizedAccount`) ; un gestionnaire autorisé peut modifier le prix.
- **Limite.** Le compte administrateur reste un point de confiance unique (un multisig serait préférable).

### F3. `tx.origin`, `transferFunds()`

- **Cause.** La fonction vérifie qui a **signé** la transaction (`tx.origin`) et non qui l'appelle.
- **Impact.** Si le propriétaire appelle `Piege.claimGift()`, ses **5 ETH** partent chez le pirate.
- **Preuve.** `test/TxOrigin.t.sol`.
- **Correctif.** Vérifier `msg.sender`.
- **Validation.** Le piège est refusé ; le propriétaire peut toujours envoyer des fonds.
- **Limite.** Ne protège pas contre le vol de la clé du propriétaire.

### F4. Déni de service, `refundAll()`

- **Cause.** Remboursement en boucle avec `require(ok)` : un seul destinataire qui refuse l'ETH (`Refuseur`) bloque tout.
- **Impact.** Les **3 ETH** du test restent bloqués. Une liste trop longue peut aussi dépasser la limite de gaz.
- **Preuve.** `test/DenialOfService.t.sol`.
- **Correctif.** Paiement *pull* : chacun retire sa mise avec `withdraw()`.
- **Validation.** Les participants honnêtes sont remboursés ; seul le refuseur reste bloqué.
- **Limite.** Chacun doit envoyer et payer sa propre transaction de retrait.

### F5. Rejeu de signature, `claim()`

- **Cause.** La signature ne contient ni nonce, ni expiration, ni identifiant du contrat.
- **Impact.** Un bon de 1 ETH est encaissé **cinq fois** et vide le coffre de 5 ETH.
- **Preuve.** `test/SignatureReplay.t.sol`.
- **Correctif.** Nonce, date d'expiration et séparation de domaine **EIP-712**.
- **Validation.** Le rejeu, la signature expirée, l'autre contrat et le montant modifié sont refusés.
- **Limite.** La sécurité dépend de la clé du signataire, et un bon émis ne peut pas être révoqué avant son expiration.

### F6. Front-running, `solve()`

- **Cause.** La réponse est visible dans la transaction en attente : un robot la copie et passe en premier.
- **Impact.** Le robot prend la récompense de **5 ETH** à la place du joueur.
- **Preuve.** `test/FrontRunning.t.sol` (ordre simulé) et `./demo.sh frontrun` : envoyée après celle d'Alice mais avec un
  pourboire plus élevé, la transaction du robot est placée en premier dans le bloc.
- **Correctif.** Engagement puis révélation (*commit-reveal*) : l'engagement inclut l'adresse, la révélation attend un bloc.
- **Validation.** Le robot ne peut pas copier la révélation ; le joueur reçoit la récompense.
- **Limite.** Si la révélation est retardée d'au moins un bloc, un robot qui l'a vue peut s'engager puis révéler avant.

## 4. Analyse statique (Slither)

`slither . --filter-paths "lib|test|script"` : **36 résultats**, voir `rapport/slither-sortie.txt`.

| Détecteur | Où | Classement |
|-----------|----|-----------|
| `reentrancy-eth` | `CoffreVulnerable.withdraw` | **Vrai positif** (F1), absent après correction |
| `tx-origin` | `PortefeuilleVulnerable.transferFunds` | **Vrai positif** (F3), absent après correction |
| `calls-loop` | `RemboursementVulnerable.refundAll` | **Vrai positif** (indice de F4) |
| `arbitrary-send-eth` | `transferFunds`, `claim`, `solve` vulnérables | Signal utile, sans identifier la cause |
| `reentrancy-eth` | `RemboursementVulnerable.refundAll` | **Faux positif** : `mises[p]` est mis à 0 avant l'appel |
| `timestamp` | `SignedVaultFixed.claim` | Accepté : une expiration n'exige pas une précision à la seconde |
| Autres (`missing-zero-check`, `low-level-calls`, etc.) | divers | Mineur ou informatif |

**Faux négatifs :** Slither n'identifie **ni** le contrôle d'accès manquant (F2), **ni** le rejeu de signature (F5),
**ni** le front-running (F6). La revue manuelle et les tests restent nécessaires.

## 5. Limites générales

- Contrats de laboratoire simplifiés ; un réseau public (vrai mempool, frais variables) n'est pas reproduit.
- F1 utilise `= 0` après l'appel : avec `-=`, la vérification d'underflow de Solidity 0.8 masquerait la faille.
- Des tests réussis ne prouvent pas l'absence d'autres failles.

## 6. Conclusion

Six failles ont été reproduites, corrigées et validées par des tests Forge, avec des mécanismes reconnus :
Checks-Effects-Interactions, rôles, `msg.sender`, paiement *pull*, EIP-712 avec nonce, et *commit-reveal*.
