#!/usr/bin/env bash
# ZEB Player - ONE-TIME release keystore maker. Run it on YOUR phone/PC, never in CI.
#   bash tool/make_keystore.sh
# Needs Java's `keytool` (Termux: pkg install openjdk-17).
#
# It creates zeb-release.jks + zeb-secrets.txt (random passwords). Nothing is sent anywhere:
# you copy the 4 values into GitHub > Settings > Secrets and variables > Actions.
#
# WARNING: if your repo ALREADY has the secret ZEB_KEYSTORE_BASE64 (or KEYSTORE_BASE64) and an app
# signed with it is installed anywhere, do NOT make a new key: phones refuse to update an app that
# is signed with a different key.
set -euo pipefail

JKS="${1:-zeb-release.jks}"
OUT="zeb-secrets.txt"
ALIAS="zeb"

command -v keytool >/dev/null 2>&1 || { echo "keytool not found. Termux: pkg install openjdk-17"; exit 1; }
for f in "$JKS" "$OUT"; do
  [ -e "$f" ] && { echo "$f already exists - refusing to overwrite. Move or delete it first."; exit 1; }
done

# 24 random letters/digits (no symbols, so nothing breaks in shells or GitHub secrets)
# (pipefail is switched off inside the subshell: `head` closing the pipe early is normal here)
PASS="$( set +o pipefail; LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 24 )"
[ "${#PASS}" -eq 24 ] || { echo "could not make a random password"; exit 1; }

keytool -genkeypair -noprompt \
  -keystore "$JKS" -storetype PKCS12 \
  -alias "$ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass "$PASS" -keypass "$PASS" \
  -dname "CN=ZEB Player, OU=ZEB, O=ZEB, L=Unknown, ST=Unknown, C=PK"

B64="$(base64 < "$JKS" | tr -d '\n')"

umask 077
{
  echo "ZEB_KEYSTORE_BASE64=$B64"
  echo "ZEB_KEYSTORE_PASSWORD=$PASS"
  echo "ZEB_KEY_ALIAS=$ALIAS"
  echo "ZEB_KEY_PASSWORD=$PASS"
} > "$OUT"
chmod 600 "$JKS" "$OUT" 2>/dev/null || true

keytool -list -keystore "$JKS" -storepass "$PASS" | sed -n '1,6p'
echo
echo "DONE. Files: $JKS (the key) and $OUT (the 4 secret values)."
echo "1) GitHub repo > Settings > Secrets and variables > Actions > New repository secret"
echo "   Add the 4 names from $OUT exactly, each with its value."
echo "2) BACK UP $JKS and $OUT somewhere safe (not in the repo). Lose them = you can never update the app."
echo "3) Never commit these files (.gitignore already blocks *.jks)."
