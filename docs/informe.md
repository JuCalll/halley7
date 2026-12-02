# Informe del proyecto Halley-7

Paradigmas de Programación, Universidad Autónoma de Manizales, 2026-03. Profesor: John Harold Morales.
Equipo: Juan Camilo Orozco, Valentina Ortiz, Jessica Gil y Miguel López.

## 1. El caso y lo que el sistema concluye

En la noche del 14 de junio de 2041 la estación polar Halley-7 tuvo un corte de energía entre las
01:40 y las 02:15 (UTC). A las 03:00 el jefe de estación anotó en la bitácora que Irene Valcárcel no
aparecía. La evidencia son ocho archivos con formatos distintos (tarjetas, radio, energía, presencia,
temperatura, bitácora, personal y plano de la estación), con líneas duplicadas, corruptas,
nombres informales y relojes que no coinciden. Durante la investigación siguen llegando lecturas en vivo.

Con los archivos originales y las 27 lecturas del simulador, el sistema permite concluir:

- **La tarjeta LP-04 la usó Irene, no su titular.** Petrov la reportó perdida el 12/06 (R74). A las
  01:30 el sensor de GEN contaba 2 personas y la evidencia ubica allí con seguridad a Marta Ruiz e
  Irene. Ruiz salió a las 01:35:02 y todas las puertas de GEN tienen lector, así que a las 01:39:47,
  cuando LP-04 abrió P7 hacia ALM, solo Irene podía estar junto a la puerta (`quien_tarjeta`:
  *identificada*).
- **La puerta exterior P8 probablemente se abrió durante el corte.** La temperatura del almacén cayó
  8,9 °C entre 01:50 y 01:55 y otros 9,2 °C hasta las 02:00, sin registro de tarjeta en P8, que sin
  energía se abre con la palanca. Luka (Petrov, por alias) dice que oyó la puerta durante el corte
  (`exterior`: *abierta_probable*).
- **A las 02:20 los sensores cuentan 5 de 6 personas:** una no estaba en ningún módulo interior.
- **Irene pudo salir:** a las 01:45 el recorrido GEN → ALM → EXT era posible en 4 minutos; a las
  01:30 no, porque su tarjeta no abre P7 ni P8.

Lo que la evidencia **no** permite concluir: quién abrió P8 (cualquiera de los seis pudo estar en el
almacén durante el corte), si Irene salió al exterior (es posible, no seguro) ni dónde está a las 03:00.
El sistema responde `no_se_puede_saber` o `posible` en esos casos en lugar de adivinar.

## 2. Arquitectura

```
 datos/*.txt, *.csv, *.json          simulador (Java) ── POST /api/vivo ──┐
            │                                                           ▼
            └────────────── carga inicial ──────────────►  Servidor Java (C3, C5)  ◄── SQLite
                                                            │   │        ▲            (registro,
              JSON por stdin/stdout ┌───────────────────────┘   │        │             versiones,
                                    ▼                           ▼        │             consultas)
                        Integrador Haskell (C1)      Razonador Prolog (C2)
                        eventos, problemas, hechos   una pregunta por proceso
                                                                 │
                       Visor Elm (C4, C6) ◄──── HTTP /api/* ─────┘  http://localhost:8080
```

El servidor Java es el único proceso permanente. Guarda cada línea recibida en SQLite, ejecuta el
integrador como proceso hijo para cada versión de la evidencia, ejecuta el razonador como proceso hijo
para cada pregunta y sirve el visor. Todo se levanta con un comando: `.\iniciar.ps1` (Windows) o
`./iniciar.sh` (Linux, macOS, Git Bash).

| Componente | Lenguaje | Capacidad | Por qué ese paradigma |
| --- | --- | --- | --- |
| Integrador | Haskell | C1 | Integrar es una función pura de registros y correcciones a eventos: misma entrada, misma salida. Eso hace posible reconstruir cualquier respuesta pasada, y los tipos impiden mezclar horas exactas con aproximadas |
| Razonador | Prolog | C2 | Las preguntas son búsquedas con restricciones (¿qué rutas y qué personas son compatibles con la evidencia?). La unificación y el retroceso las expresan directamente, y cada respuesta cita los hechos que la sostienen |
| Servidor | Java | C3, C5 | Concurrencia con estado compartido (hilos, `ConcurrentHashMap`, `CompletableFuture`), JDBC y transacciones para la custodia |
| Visor | Elm | C4, C6 | Model-Update-View: el estado de cada investigador vive en su navegador y `update` es una función pura; sin excepciones en tiempo de ejecución |
| Base de datos | SQLite | Persistencia | Un archivo sin servidor que viaja con el proyecto, con disparadores y claves foráneas |

## 3. Las seis capacidades

### C1 Integrar la evidencia

**Qué pide:** unificar las ocho fuentes en una línea de tiempo sin perder ni ocultar nada.
**Cómo:** `haskell/Fuentes.hs` lee cada fuente con su formato (ISO, segundos desde 1970, `01.30`,
`[01:47]`, «01:50 aprox.») y la convierte a un `Evento` con su hora en UTC y su precisión en segundos
(0 exacta, 60 por minuto, 600 aproximada). `Identidad.hs` resuelve nombres por apellido sin tildes y
una tabla de alias (jefe, doc, doctora, Luka). `Declaraciones.hs` extrae de la radio y la bitácora
7 deducciones con reglas de vocabulario (hora hablada, el pronombre «la», la tarjeta perdida).
`Integracion.hs` ordena la línea de tiempo, detecta duplicados, contradicciones y alias, y aplica las
correcciones creando eventos nuevos, sin tocar el registro original. `Salida.hs` produce el JSON del
servidor y los hechos de Prolog. Solo `Main.hs` tiene efectos.
**Resultado:** 77 registros iniciales → 56 eventos, 12 problemas y 7 deducciones.
**Prueba:** `runghc Pruebas.hs` da 8 de 8 (hora ISO, hora corrupta, duplicado, corrupto, `LAB_B`,
tarjeta perdida, alias y corrección de reloj).

### C2 Responder a los investigadores

**Qué pide:** responder quién estuvo dónde, con la evidencia que lo sostiene, sin confundir «no» con
«no se sabe».
**Cómo:** `prolog/razonador.pl` modela cuándo se puede cruzar cada puerta con `abierta/9` (sin lector,
palanca de P8, corte de energía, tarjeta ajena o propia), busca rutas con una lista de módulos visitados
y un reloj que consume 2 minutos por pasillo (`camino/7`, `segundos_por_pasillo(120)`), y acota los candidatos con el cierre por
sensor: si un módulo ya tiene a todas las personas que cuenta su sensor, nadie más estaba allí. Responde
cinco preguntas: `donde`, `quien_en`, `quien_tarjeta`, `recorrido` y `exterior`. «No» sale solo de
evidencia que lo excluye; si falta evidencia, `no_se_puede_saber`. Cada pregunta corre en un proceso
nuevo con los hechos de su versión y un límite de 4 s (`call_with_time_limit`).
**Prueba:** `swipl -g run_tests -t halt pruebas.pl` da 9 de 9; `bash pruebas/prolog.sh` ejecuta las
cinco preguntas sobre `hechos_ejemplo.pl`.

### C3 Recibir la estación en vivo

**Qué pide:** aceptar lecturas mientras se investiga, sin perderlas ni duplicarlas.
**Cómo:** el simulador (`java/src/halley/simulador`) envía `datos/simulacion.txt` a `POST /api/vivo`
con `{emisor, seq}` y reintenta con espera exponencial hasta recibir 200. El servidor guarda la lectura
con `UNIQUE (emisor, seq)`: repetirla devuelve el mismo registro. El `Publicador` publica una versión
nueva cada segundo si llegó evidencia.
**Prueba:** con el servidor detenido 10 s a mitad del escenario, el simulador reintentó 5 veces y
llegaron 27 de 27 lecturas, sin repetidas (104 registros en total).

### C4 Atender a varios investigadores

**Qué pide:** que varios investigadores pregunten a la vez y reciban alertas cuando la evidencia nueva
cambia lo que preguntaron.
**Cómo:** cada investigador abre el visor Elm con su nombre. `ServicioConsultas` comparte un
`CompletableFuture` por pregunta en un `ConcurrentHashMap`: dos preguntas iguales a la vez ejecutan
Prolog una sola vez. El visor consulta `/api/estado` cada 2 s y, si cambió la versión, pide
`/api/novedades`; la función pura `afecta` (`elm/src/Alertas.elm`) decide en el navegador de cada
investigador si la novedad toca alguna de sus preguntas seguidas, así la alerta le llega solo a quien
preguntó.
**Prueba:** `pruebas/robustez.sh` lanza dos consultas iguales al mismo tiempo y obtiene la misma
respuesta; en la demostración, Ana sigue a Irene y Beto a Okafor, y la lectura de IV-07 alerta solo a Ana.

### C5 Custodiar la evidencia

**Qué pide:** que la evidencia no se pueda alterar sin que se note y que toda respuesta pasada se pueda
reconstruir.
**Cómo:** `AlmacenSqlite` guarda cada registro y cada corrección con el hash SHA-256 del anterior. Los
disparadores rechazan `UPDATE` y `DELETE` en `registro`, `correccion`, `version`, `consulta` y
`respuesta`. Cada consulta guarda la versión, el modo y el hash de los hechos que usó;
`/api/consultas/{id}/reconstruccion` vuelve a integrar esa versión y a preguntar.
**Prueba:** `/api/custodia` responde `valida: true` con 104 registros; `java/pruebas/alterar.jsh` borra
un disparador, cambia un registro y la verificación lo señala; la reconstrucción de la consulta 1 da
`hechos_identicos: true` y `respuesta_identica: true`.

### C6 Informe del caso

**Qué pide:** un informe del caso que se pueda entregar.
**Cómo:** `elm/src/Informe.elm` arma con funciones puras, desde `/api/informe`, la línea de tiempo, los
problemas, las preguntas con su evidencia y las correcciones. El botón *Imprimir* llama a
`window.print()` por un puerto y el CSS `@media print` oculta los controles, así el navegador lo guarda
en PDF.
**Prueba:** *Generar informe* muestra las cuatro secciones; *Imprimir* produce el PDF sin botones.

## 4. Problemas de las fuentes

| Registro | Fuente | Tipo | Motivo | ¿Se usa? |
| --- | --- | --- | --- | --- |
| R22 | tarjetas | duplicado | Duplicado exacto de R21 (IV-07 en P4 a las 01:20:33) | No |
| R24 | tarjetas | corrupto | 4 campos de 6; hora `2041-06-14T0#:4?:1?` y tarjeta `AK-0?` ilegibles | No |
| R25 | tarjetas | contradicción | LP-04 se reportó perdida (R74) y se usó a las 01:39:47: no se atribuye a su titular | Sí |
| R32 | radio | alias | «doctora» → Valcárcel (la bitácora dice «la doctora Valcárcel») | Sí |
| R33 | radio | alias | «Doc» → Vidal (abreviatura de doctor; Vidal es el médico) | Sí |
| R35 | radio | contradicción | La radio anuncia el corte a las 01:47 y el medidor lo registró a las 01:40 | Sí |
| R37 | radio | alias | «jefe» → Okafor (cargo: jefe de estación) | Sí |
| R37 | radio | contradicción | La radio anuncia el regreso de la energía a las 02:23 y el medidor a las 02:15 | Sí |
| R39 | radio | alias | «Luka» → Petrov (diminutivo de Lucas; no figura en personal.csv) | Sí |
| R45 | presencia | formato | Módulo `LAB_B` normalizado a `LAB-B` | Sí |
| R75 | bitácora | alias | «doctora» → Valcárcel | Sí |
| R76 | bitácora | alias | «el doc» → Vidal | Sí |

**Corrección de reloj.** Las dos contradicciones de la radio (7 y 8 minutos) apuntan a que la consola
de radio adelanta unos 7 minutos. Una corrección `desfase_reloj` de −420 s sobre la radio crea eventos
nuevos con la hora corregida; en modo *corregida* desaparecen las dos contradicciones (12 → 10
problemas) y el modo *original* sigue disponible sin cambios. Por ejemplo, para Petrov a las 01:55
el modo original admite los ocho módulos y el corregido solo COM, GEN y RAD.

## 5. Robustez

`bash pruebas/robustez.sh` con el sistema levantado:

| Prueba | Resultado |
| --- | --- |
| Dos consultas iguales al mismo tiempo | `OK: misma respuesta` |
| Corrección de reloj (−420 s en la radio) | La respuesta original no cambia; la corregida sí |
| Custodia | `valida: true`, 104 registros, ningún registro ni corrección alterados |
| Reconstrucción de la consulta 1 | `hechos_identicos: true`, `respuesta_identica: true` |

Pruebas de caída:

| Caída | Qué se hizo | Qué pasó |
| --- | --- | --- |
| Servidor | Se detuvo el proceso Java a los 5 s del simulador y se relanzó a los 10 s | El simulador reintentó 5 veces; llegaron 27 de 27 lecturas, ninguna repetida |
| Integrador (Haskell) | Se renombró `bin/integrador` y se enviaron 3 lecturas | Se guardaron (107 registros), la versión se quedó en 104 y `/api/estado` marcó el integrador como caído; al restaurarlo la versión alcanzó los 107 registros |
| Razonador (Prolog) | Se renombró `prolog/razonador.pl` y se preguntó por LP-04 | La consulta quedó guardada con `sin_respuesta` y el servidor siguió atendiendo; al restaurarlo la misma pregunta respondió *identificada: Irene Valcárcel* |
| Base de datos alterada | `alterar.jsh` borra un disparador y cambia un registro | La verificación de la cadena señala el registro alterado |

## 6. Decisiones de diseño

El detalle está en `docs/bitacora.md` (22 entradas). Las más importantes:

| Decisión | Alternativa descartada | Por qué |
| --- | --- | --- |
| Contratos escritos antes del código, con hechos de ejemplo | Que cada uno defina sus formatos al integrar | Los cuatro trabajaron en paralelo desde el primer día |
| Cada línea se conserva y el problema queda con su motivo | Limpiar los archivos a mano o descartar en silencio | La evidencia original nunca se pierde y cada descarte se puede auditar |
| La tarjeta no es la identidad; apellido y tabla de alias | Usar la tarjeta como identidad | Con la tarjeta, el uso de LP-04 se le atribuiría a Petrov |
| Tres valores: `no` solo con evidencia que excluye | Negación por falla («no estuvo» si no se encuentra) | Confundiría «no estuvo» con «no se sabe» |
| Cierre por sensor de presencia | Usar solo las tarjetas | LP-04 pasa de 4 candidatos a 1 |
| SQLite con disparadores y cadena SHA-256 | PostgreSQL o archivos JSON | Un archivo portable que rechaza cambios y delata alteraciones |
| Versiones inmutables cada segundo; cada consulta guarda la suya | Recalcular en cada pregunta o bloquear | Las preguntas no esperan a la evidencia nueva y toda respuesta se reconstruye |
| `afecta` en el navegador de cada investigador | Que el servidor avise a todos | La alerta llega solo a quien preguntó |

## 7. Trabajo en equipo

Usamos Git Flow con `main` (entregas), `develop` (integración, rama protegida con una aprobación),
ramas `feature/*` por tema y una rama `release/1.0.0` para la entrega. Los commits siguen Conventional
Commits en español y las ramas no se borran después de fusionar.

| PR | Rama | Autor | Contenido |
| --- | --- | --- | --- |
| #1 | `feature/repo-y-contratos` | Juan | Datos, contratos, hechos de ejemplo |
| #2 | `feature/haskell-lectura` | Juan | Lectura de las ocho fuentes |
| #3 | `feature/prolog-movimiento` | Valentina | Razonador, parte 1 |
| #4 | `feature/java-custodia` | Jessica | Almacén SQLite y custodia |
| #5 | `feature/simulador` | Miguel | Simulador con reintentos |
| #6 | `feature/arreglos-fase-1` | Juan | Correcciones de la revisión de la fase 1 |
| #7 | `feature/haskell-integracion` | Juan | Integrador completo |
| #8 | `feature/elm-base` | Miguel | Base del visor y `afecta` |
| #9 | `feature/prolog-preguntas` | Valentina | Preguntas del razonador |
| #10 | `feature/java-servidor` | Jessica | Procesos hijos, versiones, consultas y API |
| #11 | `feature/elm-visor` | Miguel | Visor e informe |
| #12 | `feature/pruebas-robustez` | Valentina | Pruebas del razonador |
| #13 a #16 | `feature/robustez-sistema`, `feature/bitacora-jessica`, `feature/arranque`, `feature/informe` | Juan | Cierre: robustez del sistema, bitácora, arranque e informe |
| #17 | `release/1.0.0` | Juan | Versión 1.0.0 en `main` |

Tres situaciones quedaron registradas tal como ocurrieron. La versión del razonador del PR #9 no pasaba
las pruebas; Miguel la restableció a la versión probada e incluyó las pruebas `plunit` dentro de su PR
#11. El PR #12 reemplazó la prueba de robustez del sistema por una de solo Prolog; en el cierre se
conservó como `pruebas/prolog.sh` y se restauró la del sistema completo. Las decisiones de Jessica de
los PR #4 y #10 se registraron en la bitácora el 28/11, con la fecha real y la referencia al PR de
origen.

*Figura 2. Grafo de ramas en GitHub después del release (GitHub → Insights → Network): cada `feature/*` sale de `develop` y vuelve por un PR; `release/1.0.0` llega a `main` y `main` vuelve a `develop`.*

## 8. Uso de inteligencia artificial

Usamos Claude (Anthropic) como asistente durante todo el proyecto. Con él se preparó la guía de
trabajo del equipo: el reparto por capacidades, el calendario, los contratos entre componentes y el
código de referencia de cada PR, probado antes de entregarlo. También lo usamos para revisar el
repositorio después de cada fase y encontrar errores.

Lo que hizo el equipo con ese material: cada integrante creó sus archivos, ejecutó las pruebas de cada
PR en su computador antes de hacer commit, revisó y aprobó los PR de sus compañeros y corrigió lo que
falló en su entorno. Ejemplos de lo que encontramos y cambiamos: el razonador del PR #9 no pasaba las
pruebas y se reemplazó; `alterar.jsh` dejaba abierto `jshell` y se corrigió en el PR #6; en Windows,
`swipl` no estaba en el PATH y Prolog fallaba al escribir en UTF-8 (Miguel agregó el `catch` en
`principal`); el separador del classpath de Java en Git Bash era `;` y no `:`.

Cada integrante explica con sus palabras el código que presenta en la sustentación:

- **Juan:** integrador en Haskell (C1), arranque y cierre del repositorio.
- **Valentina:** razonador en Prolog (C2) y sus pruebas.
- **Jessica:** servidor y custodia en Java (C3, C5).
- **Miguel:** simulador, visor en Elm e informe del caso (C4, C6).

## 9. Limitaciones

- El tiempo por pasillo es fijo (2 minutos); no se modelan distancias reales entre módulos.
- Las reglas de vocabulario de la radio y la bitácora cubren las frases de este caso, no lenguaje libre
  en general; un mensaje con otra redacción no produce deducciones.
- Los alias «Luka» y «doc» se resuelven con un supuesto declarado (diminutivo, abreviatura) y quedan
  como problema de tipo alias; si el supuesto es falso, las respuestas que dependen de ellos cambian.
- El visor se entera de la evidencia nueva consultando cada 2 s, no por notificación del servidor.
- Las versiones se publican cada segundo: una pregunta hecha en ese segundo usa la versión anterior.
- El informe en PDF depende de la impresión del navegador.
