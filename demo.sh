#!/usr/bin/env bash
# Live demo on Anvil: ./demo.sh <flaw> or ./demo.sh all
set -euo pipefail
export MSYS_NO_PATHCONV=1

RPC=${RPC:-http://127.0.0.1:8545}
# Anvil's public test accounts
ALICE=0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
HACKER=0x70997970C51812dc3A010C7d01b50e0d17dc79C8
SIGNER=0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC

title()   { printf '\n=== %s ===\n' "$1"; }
balance() { cast balance --ether "$1" --rpc-url $RPC | sed 's/\.0*$//'; }
read_()   { cast call "$@" --rpc-url $RPC | sed 's/ .*//'; }

# deploy <sender> <file:contract> [options]
deploy() {
  local from=$1 out; shift
  out=$(forge create --rpc-url $RPC --unlocked --from "$from" --broadcast "$@" 2>&1) || { echo "$out" >&2; exit 1; }
  sed -n 's/^Deployed to: //p' <<< "$out"
}

send() { local from=$1; shift; cast send --rpc-url $RPC --unlocked --from "$from" "$@" > /dev/null; }

# refused <expected reason> <sender> <transaction>
refused() {
  local reason=$1 out; shift
  if out=$(send "$@" 2>&1); then echo "UNEXPECTED: transaction accepted"; exit 1; fi
  grep -q "$reason" <<< "$out" || { echo "UNEXPECTED: $out"; exit 1; }
  echo "  REFUSED: $reason"
}

# show <label> <value> <expected>
show() {
  echo "  $1: $2"
  [ "$2" = "$3" ] || { echo "UNEXPECTED: should be $3"; exit 1; }
}

reentrancy() {
  local dir=contracts/reentrance vault attacker
  title "Reentrancy, BEFORE the fix"
  vault=$(deploy $ALICE $dir/CoffreVulnerable.sol:CoffreVulnerable)
  attacker=$(deploy $HACKER $dir/Attaquant.sol:Attaquant --constructor-args "$vault")
  send $ALICE "$vault" "deposit()" --value 10ether
  show "Vault (ETH)" "$(balance "$vault")" 10
  echo "  Hacker attacks with 1 ETH..."
  send $HACKER "$attacker" "attack()" --value 1ether --gas-limit 3000000
  show "Vault (ETH)" "$(balance "$vault")" 0
  show "Attacker contract (ETH)" "$(balance "$attacker")" 11

  title "Reentrancy, AFTER the fix"
  vault=$(deploy $ALICE $dir/CoffreCorrige.sol:CoffreCorrige)
  attacker=$(deploy $HACKER $dir/Attaquant.sol:Attaquant --constructor-args "$vault")
  send $ALICE "$vault" "deposit()" --value 10ether
  echo "  Hacker attacks with 1 ETH..."
  refused "echec du transfert" $HACKER "$attacker" "attack()" --value 1ether
  show "Vault (ETH)" "$(balance "$vault")" 10
}

access() {
  local dir=contracts/controle-acces config
  title "Access control, BEFORE the fix"
  config=$(deploy $ALICE $dir/ConfigVulnerable.sol:ConfigVulnerable)
  show "Price" "$(read_ "$config" "prix()(uint256)")" 100
  echo "  Hacker sets the price to 0 and becomes owner..."
  send $HACKER "$config" "setPrice(uint256)" 0
  send $HACKER "$config" "setOwner(address)" $HACKER
  show "Price" "$(read_ "$config" "prix()(uint256)")" 0
  show "Owner" "$(read_ "$config" "proprietaire()(address)")" $HACKER

  title "Access control, AFTER the fix"
  config=$(deploy $ALICE $dir/ConfigCorrigee.sol:ConfigCorrigee)
  echo "  Hacker sets the price to 0..."
  refused "AccessControlUnauthorizedAccount" $HACKER "$config" "setPrice(uint256)" 0
  show "Price" "$(read_ "$config" "prix()(uint256)")" 100
}

txorigin() {
  local dir=contracts/tx-origin wallet trap_
  trap_=$(deploy $HACKER $dir/Piege.sol:Piege)
  title "tx.origin, BEFORE the fix"
  wallet=$(deploy $ALICE $dir/PortefeuilleVulnerable.sol:PortefeuilleVulnerable --value 5ether)
  show "Alice's wallet (ETH)" "$(balance "$wallet")" 5
  echo "  Alice claims the fake gift..."
  send $ALICE "$trap_" "claimGift(address)" "$wallet"
  show "Alice's wallet (ETH)" "$(balance "$wallet")" 0

  title "tx.origin, AFTER the fix"
  wallet=$(deploy $ALICE $dir/PortefeuilleCorrige.sol:PortefeuilleCorrige --value 5ether)
  echo "  Alice claims the fake gift..."
  refused "pas le proprietaire" $ALICE "$trap_" "claimGift(address)" "$wallet"
  show "Alice's wallet (ETH)" "$(balance "$wallet")" 5
}

dos() {
  local dir=contracts/deni-de-service pool refuser
  refuser=$(deploy $HACKER $dir/Refuseur.sol:Refuseur)
  title "Denial of service, BEFORE the fix"
  pool=$(deploy $ALICE $dir/RemboursementVulnerable.sol:RemboursementVulnerable)
  send $ALICE "$pool" "participate()" --value 1ether
  send $HACKER "$refuser" "participateIn(address)" "$pool" --value 1ether
  echo "  Alice asks for the refunds..."
  refused "un participant refuse son remboursement" $ALICE "$pool" "refundAll()"
  show "Money stuck in the pool (ETH)" "$(balance "$pool")" 2

  title "Denial of service, AFTER the fix"
  pool=$(deploy $ALICE $dir/RemboursementCorrige.sol:RemboursementCorrige)
  send $ALICE "$pool" "participate()" --value 1ether
  send $HACKER "$refuser" "participateIn(address)" "$pool" --value 1ether
  echo "  Alice withdraws her own stake..."
  send $ALICE "$pool" "withdraw()"
  show "Left in the pool, the refuser's stake (ETH)" "$(balance "$pool")" 1
}

replay() {
  local dir=contracts/signature-replay vault sig amount=1000000000000000000 deadline data i
  title "Signature replay, BEFORE the fix"
  vault=$(deploy $ALICE $dir/SignedVaultVulnerable.sol:SignedVaultVulnerable --value 5ether --constructor-args $SIGNER)
  data=$(cast keccak "$(cast concat-hex $HACKER "$(cast to-uint256 $amount)")")
  sig=$(cast rpc eth_sign $SIGNER "$data" --rpc-url $RPC | tr -d '"')
  show "Vault (ETH)" "$(balance "$vault")" 5
  echo "  Hacker uses one 1 ETH voucher five times..."
  for i in 1 2 3 4 5; do send $HACKER "$vault" "claim(uint256,bytes)" $amount "$sig"; done
  show "Vault (ETH)" "$(balance "$vault")" 0

  title "Signature replay, AFTER the fix"
  vault=$(deploy $ALICE $dir/SignedVaultFixed.sol:SignedVaultFixed --value 5ether --constructor-args $SIGNER)
  deadline=$(($(cast block latest --field timestamp --rpc-url $RPC) + 3600))
  data='{"types":{"EIP712Domain":[{"name":"name","type":"string"},{"name":"version","type":"string"},{"name":"chainId","type":"uint256"},{"name":"verifyingContract","type":"address"}],"Claim":[{"name":"user","type":"address"},{"name":"amount","type":"uint256"},{"name":"nonce","type":"uint256"},{"name":"deadline","type":"uint256"}]},"primaryType":"Claim","domain":{"name":"SignedVault","version":"1","chainId":31337,"verifyingContract":"'$vault'"},"message":{"user":"'$HACKER'","amount":"'$amount'","nonce":"0","deadline":"'$deadline'"}}'
  sig=$(cast rpc eth_signTypedData_v4 $SIGNER "$data" --rpc-url $RPC | tr -d '"')
  echo "  First use of the voucher..."
  send $HACKER "$vault" "claim(uint256,uint256,bytes)" $amount "$deadline" "$sig"
  show "Vault (ETH)" "$(balance "$vault")" 4
  echo "  Second use of the same voucher..."
  refused "bad signature" $HACKER "$vault" "claim(uint256,uint256,bytes)" $amount "$deadline" "$sig"
  show "Vault (ETH)" "$(balance "$vault")" 4
}

frontrun() {
  local dir=contracts/front-running puzzle hash salt a h
  hash=$(cast keccak "ethereum")
  title "Front-running, BEFORE the fix"
  puzzle=$(deploy $ALICE $dir/PuzzleVulnerable.sol:PuzzleVulnerable --value 5ether --constructor-args "$hash")
  # Mining is paused so both transactions wait together, as on a real network.
  trap 'cast rpc evm_setAutomine true --rpc-url $RPC > /dev/null' EXIT
  cast rpc evm_setAutomine false --rpc-url $RPC > /dev/null
  echo "  Alice sends the answer first, with a 1 gwei tip..."
  a=$(pending $ALICE 1gwei "$puzzle")
  echo "  Hacker copies it, with a 5 gwei tip..."
  h=$(pending $HACKER 5gwei "$puzzle")
  cast rpc evm_mine --rpc-url $RPC > /dev/null
  cast rpc evm_setAutomine true --rpc-url $RPC > /dev/null
  trap - EXIT
  show "Hacker's position in the block" "$(receipt "$h" transactionIndex)" 0
  show "Hacker succeeded" "$(receipt "$h" status)" 1
  show "Alice succeeded" "$(receipt "$a" status)" 0

  title "Front-running, AFTER the fix"
  puzzle=$(deploy $ALICE $dir/PuzzleFixed.sol:PuzzleFixed --value 5ether --constructor-args "$hash")
  salt=$(cast keccak "alice secret")
  echo "  Alice commits a hash, the answer stays hidden..."
  send $ALICE "$puzzle" "commit(bytes32)" "$(cast keccak "$(cast abi-encode "f(address,string,bytes32)" $ALICE ethereum "$salt")")"
  echo "  Hacker copies Alice's reveal..."
  refused "no commitment" $HACKER "$puzzle" "reveal(string,bytes32)" ethereum "$salt"
  echo "  Alice reveals and wins..."
  send $ALICE "$puzzle" "reveal(string,bytes32)" ethereum "$salt"
  show "Prize left (ETH)" "$(balance "$puzzle")" 0
}

pending() {
  cast send --async --rpc-url $RPC --unlocked --from "$1" --priority-gas-price "$2" --gas-price 20gwei \
    --gas-limit 200000 "$3" "solve(string)" ethereum
}
receipt() { cast receipt "$1" "$2" --rpc-url $RPC | sed 's/ .*//; s/^true$/1/; s/^false$/0/'; }

ALL="reentrancy access txorigin dos replay frontrun"
case " $ALL all " in *" ${1:-none} "*) ;; *) echo "Usage: ./demo.sh [ $ALL all ]"; exit 1 ;; esac
[[ "$(cast client --rpc-url $RPC 2> /dev/null)" == anvil* ]] || { echo "Anvil is not running on $RPC. Start it with: anvil (if the port is taken, see README)"; exit 1; }
if [ "$1" = all ]; then for flaw in $ALL; do "$flaw"; done; else "$1"; fi
