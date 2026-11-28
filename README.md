# Halley-7: sistema forense

Proyecto final de Paradigmas de Programación (UAM, 2026-03). Integra la evidencia de la estación
Halley-7, responde preguntas con la evidencia que las sostiene, recibe lecturas en vivo, atiende a
varios investigadores a la vez y custodia la evidencia sin permitir que se altere.

**Equipo:** Juan, Valentina, Jessica y Miguel.

## Arquitectura

| Componente | Lenguaje | Capacidad | Carpeta |
| --- | --- | --- | --- |
| Integrador | Haskell | C1 Integrar la evidencia | `haskell/` |
| Razonador | Prolog | C2 Responder a los investigadores | `prolog/` |
| Servidor | Java | C3 Recibir la estación en vivo, C5 Custodiar la evidencia | `java/` |
| Visor | Elm | C4 Atender a varios investigadores, C6 Informe del caso | `elm/` |
| Base de datos | SQLite | Evidencia, versiones, consultas y respuestas | `trabajo/halley.db` |

El servidor Java guarda cada línea recibida en SQLite (encadenada con SHA-256), le pide al
integrador Haskell la línea de tiempo y los hechos de cada versión de la evidencia, ejecuta el
razonador Prolog para cada pregunta y sirve el visor Elm en `http://localhost:8080`.

## Requisitos

| Herramienta | Versión probada | Comprobar con |
| --- | --- | --- |
| GHC | 9.4 o superior | `ghc --version` |
| SWI-Prolog | 9.x, con `swipl` en el PATH | `swipl --version` |
| Java (JDK) | 21 | `javac -version` |
| Elm | 0.19.1 | `elm --version` |

Las bibliotecas de Java ya están en `java/lib/`: `sqlite-jdbc`, `gson` y `slf4j-api`.

## Cómo levantar todo con un solo comando

Windows (PowerShell):

```powershell
.\iniciar.ps1 -Velocidad 1
```

Linux, macOS o Git Bash:

```bash
./iniciar.sh 1
```

El script compila los cuatro componentes, levanta el servidor, carga los ocho archivos de
`datos/` la primera vez y arranca el simulador, que envía `datos/simulacion.txt` a la velocidad
indicada (lecturas por segundo). Abra `http://localhost:8080`, escriba su nombre y use las pestañas.

Para empezar desde cero, borre la carpeta `trabajo/`.

## Preguntas que responde

| Pregunta | Ejemplo |
| --- | --- |
| ¿Dónde pudo estar una persona a una hora? | valcarcel a las 01:38:20 |
| ¿Quién pudo estar en un módulo en un intervalo? | GEN entre 01:30 y 01:38 |
| ¿Quién pudo usar una tarjeta? | LP-04 a las 01:39:47 |
| ¿Era posible un recorrido en cierto tiempo? | valcarcel de GEN a EXT a las 01:45 en 5 minutos |
| ¿Se abrió la puerta exterior y quién pudo salir? | toda la noche |

Cada respuesta indica su estado (`seguro`, `posible`, `no`, `no_se_puede_saber`, `contradictoria`...)
y los registros de evidencia que la sostienen.

## Pruebas

```bash
(cd haskell && runghc Pruebas.hs)                     # integrador
(cd prolog && swipl -g run_tests -t halt pruebas.pl)  # razonador
bash pruebas/prolog.sh                                # las cinco preguntas, sin levantar el sistema
bash pruebas/robustez.sh                              # con el sistema levantado
```

## Estructura

```
halley7/
├── datos/        los 8 archivos de la estación y el escenario del simulador
├── haskell/      integrador (C1)
├── prolog/       razonador (C2) y sus pruebas
├── java/         servidor (C3, C5), simulador y bibliotecas
├── elm/          visor de los investigadores (C4, C6)
├── web/          página que sirve el visor
├── pruebas/      pruebas del razonador y de robustez
├── docs/         contratos, bitácora de decisiones e informe
├── iniciar.ps1   arranque en Windows
└── iniciar.sh    arranque en Linux, macOS o Git Bash
```

## Uso de inteligencia artificial

Declarado en el informe escrito (`docs/informe.md`), sección 8.
