# Declaración de uso de inteligencia artificial

**Proyecto:** #8 Monitor de energía — Gemelo digital (Prolog)  
**Autora:** Stephanie Ariana Medrano Vargas - 23212013

## Herramientas usadas

| Herramienta | Para qué |
|---|---|
| **Claude** (Anthropic), en chat | Entender el reto (`PROBLEMA.md`, `CONTEXTO_AGENTES.md`), proponer los supuestos y la topología, redactar `PLAN.md`, convertir el diseño de Stitch a una página sin dependencias externas y armar la documentación |
| **OpenCode** (agente en terminal) | Implementar en SWI-Prolog los hechos, escenarios, reglas, pruebas plunit y el servidor a partir de `PLAN.md`, siguiendo `AGENTS.md` y `CONTEXTO_AGENTES.md` |
| **Google Stitch** | Diseño de la interfaz (export original en `design/stitch/`) |

## Qué decidí yo

- Los **supuestos** de `SUPUESTOS.md`: límite de 40 kW, potencia y prioridad de los motores, umbrales de "lento" y "viejo", horarios y regla de reparto. Partí de propuestas de la IA y las acepté o ajusté.
- Cada **regla escrita en español** (sección 6 de `PLAN.md`) antes de implementarla, como pide `CONTEXTO_AGENTES.md`.
- Revisar que la interfaz **no tenga reglas del dominio** y que cada número que se ve en la demo venga del gemelo.

## Cómo se trabajó

1. Primero la **prueba plunit**, después la **regla**, una situación a la vez.
2. Cada fase se verificó con `swipl -g run_tests -t halt tests/reglas_tests.pl` antes del commit.
3. El historial de commits (fases 0 a 10) muestra el avance.

## Compromiso

Revisé el resultado y puedo explicar y defender cada regla: por qué un pico breve no rebasa la ventana, por qué el causante no es el medidor con más timeouts, cómo se decide entre red y motores, por qué el reparto es una estimación y en qué se diferencia "no sé" de "no".
