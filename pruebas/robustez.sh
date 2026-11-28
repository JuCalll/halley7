#!/usr/bin/env bash
# Pruebas de robustez contra el sistema levantado (Git Bash en Windows): bash pruebas/robustez.sh
URL="${URL:-http://localhost:8080}"
pedir() { curl -s -X POST "$URL/api/consultas" -H "Content-Type: application/json" -d "$1"; }
campo() { sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p"; }

echo "== 1. Dos consultas iguales al mismo tiempo =="
P='{"investigador":"A","tipo":"quien_tarjeta","parametros":{"tarjeta":"LP-04","hora":"01:39:47"}}'
pedir "$P" > /tmp/halley_a.json & pedir "${P/\"A\"/\"B\"}" > /tmp/halley_b.json & wait
A=$(sed 's/.*"respuesta"://' /tmp/halley_a.json); B=$(sed 's/.*"respuesta"://' /tmp/halley_b.json)
[ "$A" = "$B" ] && echo "OK: misma respuesta" || echo "FALLA: respuestas distintas"

echo "== 2. Correccion de reloj: la original no cambia =="
curl -s -X POST "$URL/api/correcciones" -H "Content-Type: application/json" \
  -d '{"agencia":"Prueba","tipo":"desfase_reloj","fuente":"radio","segundos":-420,"motivo":"consola adelantada 7 minutos"}'; echo
sleep 3
for modo in original corregida; do
  echo -n "$modo: "
  pedir '{"investigador":"A","tipo":"donde","modo":"'$modo'","parametros":{"persona":"petrov","hora":"01:55"}}' | campo resumen
  echo
done

echo "== 3. Custodia =="
curl -s "$URL/api/custodia"; echo

echo "== 4. Reconstruccion de la primera consulta =="
curl -s "$URL/api/consultas/1/reconstruccion" | grep -o '"[a-z_]*identic[a-z]*":[a-z]*'
