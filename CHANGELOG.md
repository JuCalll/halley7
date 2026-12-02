# Cambios

El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones siguen
[Semantic Versioning](https://semver.org/lang/es/).

## [1.0.1] - 2026-12-02

### Corregido

- Razonador: una lectura de presencia excluye en el mismo instante en que se tomó, y si los sensores
  cuentan a todas las personas dentro, nadie estaba en el exterior (antes Vidal "pudo estar" en ALM a
  la 01:30, cuando ese sensor contaba 0).
- Razonador: `recorrido` ya no responde `no` cuando la ruta existe con una tarjeta reportada perdida;
  responde `posible` y cita la tarjeta (Irene de GEN a EXT a la 01:30, con LP-04).
- Razonador: `exterior` encuentra las caídas de temperatura que se cruzan con el intervalo preguntado,
  no solo las que caben completas; ya no repite evidencia, y solo dice "sin registro en P8" si es verdad.
- Razonador: las horas de otro día se muestran con la fecha (12/06 12:00:00).
- Servidor: dos preguntas iguales al mismo tiempo reciben la misma versión y la misma respuesta aunque
  en ese instante se publique una versión nueva.
- Servidor: acepta personas, módulos y tarjetas sin importar mayúsculas o tildes, y explica mejor los
  errores de JSON, de parámetros y de correcciones sobre registros que no existen.
- Visor: la alerta dice con qué número se volvió a consultar la pregunta.
- Simulador: la lectura de presencia de las 02:30 coincidía mal con las tarjetas (LAB-A 2 y LAB-B 0,
  con Vidal en LAB-B); ahora LAB-A 0 y LAB-B 1.

## [1.0.0] - 2026-11-28

### Agregado

- Integrador en Haskell: lee las ocho fuentes, detecta duplicados, corruptos, alias y
  contradicciones, aplica correcciones de reloj y produce los hechos de Prolog (C1).
- Razonador en Prolog: cinco preguntas con respuestas de tres valores y su evidencia (C2).
- Servidor en Java: recepción en vivo idempotente, versiones de la evidencia cada segundo y
  procesos hijos para Haskell y Prolog (C3).
- Visor en Elm: varios investigadores a la vez, seguimiento de preguntas y alertas solo para
  quien preguntó (C4).
- Custodia en SQLite: tablas de solo inserción, cadena SHA-256 y reconstrucción de respuestas (C5).
- Informe del caso en el visor, imprimible en PDF (C6).
- Simulador de la estación con reintentos.
- Arranque con un solo comando (`iniciar.ps1` e `iniciar.sh`), que avisa si el puerto 8080 está ocupado.
- Pruebas: `haskell/Pruebas.hs`, `prolog/pruebas.pl`, `pruebas/prolog.sh` y `pruebas/robustez.sh` sobre el sistema levantado.
- Informe escrito en `docs/informe.md` y bitácora de 22 decisiones en `docs/bitacora.md`.
