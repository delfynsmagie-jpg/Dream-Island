#!/bin/bash
# Installe (ou met à jour) le serveur sur Cloudflare, attend qu'il réponde, puis l'essaie avec de vraies connexions.
# GitHub le lance (.github/workflows/serveur.yml) avec la clé rangée dans les secrets du dépôt : CLE. Elle ne s'affiche jamais.
set -uo pipefail
cd "$(dirname "$0")"
API=${CLOUDFLARE_API_BASE_URL:-https://api.cloudflare.com/client/v4}
NOM=island-crossing-ville

# la clé seule, même si un espace ou toute la ligne d'exemple de Cloudflare a été copié avec elle
CLOUDFLARE_API_TOKEN=$(printf '%s' "${CLE:-}" | grep -oE '[A-Za-z0-9_-]{40,}' | head -1)
if [ -z "${CLE:-}" ]; then echo "Pas encore de clé : rien à installer."; exit 0; fi
if [ -z "$CLOUDFLARE_API_TOKEN" ]; then echo "ECHEC : le secret CLOUDFLARE ne contient pas une clé de Cloudflare."; exit 1; fi
[ -z "${GITHUB_ACTIONS:-}" ] || echo "::add-mask::$CLOUDFLARE_API_TOKEN"
unset CLE
GOOGLE_CLE=${GOOGLE:-}; unset GOOGLE
export CLOUDFLARE_API_TOKEN

demander() { curl -sS --max-time 40 --retry 3 -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" -H "Content-Type: application/json" "$@"; }
raisons() { jq -r '[.errors[]? | "\(.code) \(.message)"] | join(" ; ")' 2>/dev/null; }

# le compte : la clé n'en voit qu'un
COMPTES=$(demander "$API/accounts?per_page=50")
COMBIEN=$(jq -r '.result | length' <<< "$COMPTES" 2>/dev/null || echo 0)
if [ "$COMBIEN" != 1 ]; then
  echo "ECHEC : la clé voit $COMBIEN compte(s) Cloudflare au lieu d'un. $(raisons <<< "$COMPTES")"
  exit 1
fi
CLOUDFLARE_ACCOUNT_ID=$(jq -r '.result[0].id' <<< "$COMPTES")
[ -z "${GITHUB_ACTIONS:-}" ] || echo "::add-mask::$CLOUDFLARE_ACCOUNT_ID"
export CLOUDFLARE_ACCOUNT_ID

# l'adresse en .workers.dev du compte ; un compte tout neuf n'en a pas encore
SOUS=$(demander "$API/accounts/$CLOUDFLARE_ACCOUNT_ID/workers/subdomain" | jq -r '.result.subdomain // empty')
if [ -z "$SOUS" ]; then
  SOUS=belle-etoile-$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')
  FAIT=$(demander -X PUT "$API/accounts/$CLOUDFLARE_ACCOUNT_ID/workers/subdomain" --data "{\"subdomain\":\"$SOUS\"}")
  if [ "$(jq -r '.success' <<< "$FAIT")" != true ]; then echo "ECHEC : pas d'adresse en workers.dev. $(raisons <<< "$FAIT")"; exit 1; fi
  echo "Adresse du compte créée : $SOUS.workers.dev"
fi

WRANGLER_SEND_METRICS=false WRANGLER_HIDE_BANNER=true npx --no-install wrangler deploy || { echo "ECHEC : Cloudflare a refusé le serveur."; exit 1; }

# la caisse de la Galerie : elle n'ouvre qu'avec la clé du compte de service de Google
if [ -n "$GOOGLE_CLE" ]; then
  if ! jq -e '.client_email and .private_key' <<< "$GOOGLE_CLE" > /dev/null 2>&1; then echo "ECHEC : le secret GOOGLE_PLAY_COMPTE n'est pas le fichier JSON d'un compte de service de Google."; exit 1; fi
  printf '%s' "$GOOGLE_CLE" | WRANGLER_SEND_METRICS=false WRANGLER_HIDE_BANNER=true npx --no-install wrangler secret put GOOGLE_COMPTE > /dev/null || { echo "ECHEC : la clé de Google n'a pas pu être rangée chez Cloudflare."; exit 1; }
  echo "La clé de Google est rangée chez Cloudflare."
fi
unset GOOGLE_CLE

HOTE=$NOM.$SOUS.workers.dev
echo "ADRESSE https://$HOTE"
[ -z "${SANS_ESSAI:-}" ] || exit 0
# la première fois, l'adresse met parfois quelques minutes à s'ouvrir
for essai in $(seq 1 60); do
  if curl -fsS --max-time 15 "https://$HOTE/" 2>/dev/null | grep -q '"ouvert":true'; then echo "Le serveur répond (essai $essai)."; break; fi
  [ "$essai" = 60 ] && { echo "ECHEC : le serveur ne répond pas après dix minutes."; exit 1; }
  sleep 10
done
node essai/essai.mjs "wss://$HOTE" || { sleep 20; node essai/essai.mjs "wss://$HOTE"; } || exit 1

# la caisse : dit si elle est ouverte, et montre sa clé publique. Elle n'a rien de secret : le jeu s'en sert pour reconnaître un vrai reçu
ETAT=$(curl -fsS --max-time 20 --retry 3 "https://$HOTE/galerie") || { echo "ECHEC : la caisse de la Galerie ne répond pas."; exit 1; }
[ "$(jq -r '.cle | startswith("-----BEGIN PUBLIC KEY-----")' <<< "$ETAT")" = true ] || { echo "ECHEC : la caisse n'a pas donné sa clé."; exit 1; }
[ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 -X POST -d '{}' "https://$HOTE/galerie/valider")" = 400 ] || { echo "ECHEC : la caisse accepte n'importe quoi."; exit 1; }
# le classement mondial : il répond, et il refuse ce qui n'est pas du jeu
curl -fsS --max-time 20 --retry 3 "https://$HOTE/classement?sorte=essai" | jq -e '.tete | type == "array"' > /dev/null || { echo "ECHEC : le classement ne répond pas."; exit 1; }
[ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 -X POST -d '{}' "https://$HOTE/classement")" = 400 ] || { echo "ECHEC : le classement accepte n'importe quoi."; exit 1; }
echo "CAISSE ouverte=$(jq -r .ouverte <<< "$ETAT")"
echo "CLE_PUBLIQUE $(jq -r .cle <<< "$ETAT" | base64 -w0)"
