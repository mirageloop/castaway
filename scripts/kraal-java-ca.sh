#!/usr/bin/env bash
# Inside a kraal env, HTTPS goes through the env's own CA. Java doesn't read the
# system CA bundle, so Gradle can't download anything until it is told to trust it.
# Run once per env. It changes only ~/.gradle, never the project.
set -euo pipefail

ca=/run/kraal/ca.pem
store="$HOME/.gradle/kraal-truststore.p12"
props="$HOME/.gradle/gradle.properties"

[[ -r $ca ]] || { echo "No $ca: not a kraal env, nothing to do."; exit 0; }
mkdir -p "$HOME/.gradle"
rm -f "$store"
# "changeit" is Java's conventional trust store password; the store holds only public certificates.
keytool -importkeystore -noprompt -srckeystore "$JAVA_HOME/lib/security/cacerts" -srcstorepass changeit \
  -destkeystore "$store" -deststoretype PKCS12 -deststorepass changeit >/dev/null 2>&1
keytool -importcert -noprompt -alias kraal-env -file "$ca" -keystore "$store" -storepass changeit >/dev/null 2>&1

touch "$props"
sed -i '/^systemProp\.javax\.net\.ssl\.trustStore/d' "$props"
cat >> "$props" <<EOF
systemProp.javax.net.ssl.trustStore=$store
systemProp.javax.net.ssl.trustStorePassword=changeit
EOF
echo "Gradle now trusts this env's CA."
