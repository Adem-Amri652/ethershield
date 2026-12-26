# EtherShield : laboratoire de sécurité des smart contracts

Six failles classiques reproduites avec Foundry. Chacune a un contrat vulnérable, un contrat corrigé
et des tests qui montrent le problème **avant** correction et la protection **après**.

**Équipe :** Adem Amri, Jameleddine Amri

> Les contrats `*Vulnerable` sont volontairement dangereux : à utiliser uniquement en local, jamais sur un réseau public.

## Les failles

| Faille | Le problème | Le correctif | Test |
|--------|-------------|--------------|------|
| Réentrance | Les ETH partent avant la mise à zéro du solde : l'attaquant retire en boucle. | Solde à zéro d'abord + `nonReentrant` | `Reentrancy.t.sol` |
| Contrôle d'accès | N'importe qui change le prix et le propriétaire. | Rôles `AccessControl` | `AccessControl.t.sol` |
| `tx.origin` | Un contrat piège vide le portefeuille du propriétaire qui l'appelle. | Vérifier `msg.sender` | `TxOrigin.t.sol` |
| Déni de service | Un participant qui refuse l'ETH bloque tous les remboursements. | Chacun retire sa mise (*pull*) | `DenialOfService.t.sol` |
| Rejeu de signature | Une signature est encaissée plusieurs fois. | Nonce, expiration, EIP-712 | `SignatureReplay.t.sol` |
| Front-running | Un robot copie la réponse et passe en premier. | *Commit-reveal* | `FrontRunning.t.sol` |

## Lancer le projet

Sous Windows, utiliser **Git Bash** (installé avec Git) pour toutes les commandes.

```bash
curl -L https://foundry.paradigm.xyz | bash   # puis rouvrir le terminal
foundryup
git submodule update --init --recursive       # dans le dossier du projet
forge test
```

Résultat attendu : **24 tests passent** (dont le fuzzing et les invariants).

## Démonstration en direct sur Anvil

Terminal 1 : `anvil`

Si le port 8545 est déjà pris : `anvil --port 8546`, puis `RPC=http://127.0.0.1:8546 ./demo.sh all`.

Terminal 2 :

```bash
./demo.sh reentrancy    # ou : access, txorigin, dos, replay, frontrun
./demo.sh all           # les six failles
```

Chaque démo déploie le contrat vulnérable, lance l'attaque, puis refait la même chose sur le contrat corrigé.
Elle s'arrête avec `UNEXPECTED` si un résultat n'est pas celui attendu.

Pour seulement déployer tous les contrats (compte de test public d'Anvil) :

```bash
forge script script/Deploy.s.sol --rpc-url http://127.0.0.1:8545 --broadcast --unlocked --sender 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
```

## Analyse statique

```bash
pip install slither-analyzer
slither . --filter-paths "lib|test|script"
```

Résultat de référence : `rapport/slither-sortie.txt`.

## Contenu

- `contracts/` : un dossier par faille
- `test/` : les tests Forge et les invariants
- `script/` : le déploiement
- `demo.sh` : la démonstration en direct
- `RAPPORT_AUDIT.md` : le rapport d'audit
# ethershield
# ethershield
