# Cambios

El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones siguen
[Semantic Versioning](https://semver.org/lang/es/).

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
