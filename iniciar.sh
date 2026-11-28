#!/usr/bin/env bash
# Levanta Halley-7 completo: ./iniciar.sh [lecturas_por_segundo]
set -euo pipefail
cd "$(dirname "$0")"
VELOCIDAD="${1:-1}"
SEP=":"
case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) SEP=";" ;; esac
CP="trabajo/build-java${SEP}java/lib/*"
mkdir -p bin trabajo logs

echo "1/4 Compilando el integrador (Haskell)"
(cd haskell && ghc -O -outputdir ../trabajo/build-haskell -o ../bin/integrador Main.hs) > logs/haskell.log 2>&1 \
  || { echo "Fallo Haskell: revise logs/haskell.log"; exit 1; }

echo "2/4 Compilando el visor (Elm)"
(cd elm && elm make src/Main.elm --optimize --output=../web/elm.js) > logs/elm.log 2>&1 \
  || { echo "Fallo Elm: revise logs/elm.log"; exit 1; }

echo "3/4 Compilando el servidor y el simulador (Java)"
javac -encoding UTF-8 -cp "java/lib/*" -d trabajo/build-java $(find java/src -name '*.java') > logs/java.log 2>&1 \
  || { echo "Fallo Java: revise logs/java.log"; exit 1; }

echo "4/4 Levantando el servidor y el simulador"
java -cp "$CP" halley.Servidor --raiz . > logs/servidor.log 2>&1 &
SERVIDOR=$!
trap 'kill $SERVIDOR ${SIMULADOR:-} 2>/dev/null' EXIT
until curl -s http://localhost:8080/api/estado > /dev/null; do sleep 1; done
java -cp "$CP" halley.simulador.Simulador --velocidad "$VELOCIDAD" > logs/simulador.log 2>&1 &
SIMULADOR=$!
echo "Halley-7 listo en http://localhost:8080  (Ctrl+C para detener)"
wait $SERVIDOR
