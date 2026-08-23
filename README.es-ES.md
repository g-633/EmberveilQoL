# EmberveilQoL

[English](README.md) · [Русский](README.ru-RU.md) · **Español** · [简体中文](README.zh-CN.md)

> Debería funcionar. Al menos, ese es el plan.

Un addon QoL pequeño y opcional para **Emberveil / Unreal Azeroth**. No sustituye la interfaz del juego: añade unas pocas mejoras concretas y, en una instalación nueva, no activa ninguna automatización de juego.

**Versión:** `0.4.1` · **Interface:** `11200`
**Licencia:** [GPL-3.0-or-later](LICENSE)

## Funciones

| Función | Qué hace |
| --- | --- |
| **Misiones** | `Desactivado` — velocidad normal del texto y todas las acciones manuales.<br>`Instantáneo` — muestra todo el texto de la misión al instante; aceptar, avanzar y entregar siguen siendo manuales.<br>`Autoaceptar` — texto instantáneo, aceptación/avance automáticos y entrega prudente. Con 2 o más recompensas para elegir, la selección siempre es manual; mantén **Mayús** para dejar manual la interacción actual. |
| **Vender objetos grises** | Vende objetos de calidad gris al abrir un mercader. |
| **Reparación automática** | Repara con tu propio dinero. Mantén **Mayús** al abrir un mercader para omitir la reparación esa vez. |
| **Configuración** | Panel compacto con `/evqol` y descripciones localizadas al pasar el cursor. |

<p align="center">
  <img src="assets/settings.png" alt="Configuración de EmberveilQoL" width="520">
</p>

## Idiomas

Inglés (`enUS`) · Ruso (`ruRU`) · Español — España (`esES`) · Chino simplificado (`zhCN`)

## Instalación

Coloca el addon en:

```text
Azeroth/Interface/AddOns/EmberveilQoL/
```

Después, inicia el cliente de forma normal. Los cambios de código requieren reiniciar por completo el cliente en Emberveil.

## Comandos

```text
/evqol
/evqol status
/evqol locale auto|enUS|esES|ruRU|zhCN
/evqol quest off|instant|auto
/evqol vendor on|off
/evqol repair on|off
```

## Estado

Consulta [TODO.es-ES.md](TODO.es-ES.md) para ver lo que ya está terminado y lo que está previsto.

¿Has encontrado un error o algo se comporta de forma extraña? [Avísame aquí](https://github.com/g-633/EmberveilQoL/issues/new).
