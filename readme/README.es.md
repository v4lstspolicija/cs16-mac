[English](../README.md) | [Українська](README.uk.md) | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md) | **Español** | [Português (Brasil)](README.pt-BR.md) | [Français](README.fr.md) | [Polski](README.pl.md) | [Türkçe](README.tr.md) | [Română](README.ro.md) | [Русский](README.ru.md)

# Counter-Strike 1.6 para Mac

Counter-Strike 1.6 funcionando de forma nativa en los Mac actuales, Apple Silicon (M1 o posterior) e Intel. El juego clásico con los menús del Steam de antes, inicio de sesión de Steam para servidores solo de Steam y una lista de servidores limpia de spam y servidores falsos, para que solo veas los reales.

<p align="center"><img src="../screenshots/notepad.gif" width="268" alt="Counter-Strike - Notepad"></p>

<p align="center">
  <b><a href="https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg">Descargar Counter-Strike-Mac.dmg</a></b> (45 MB)
  &nbsp;·&nbsp; macOS 11 o posterior &nbsp;·&nbsp; <a href="https://github.com/v4lstspolicija/cs16-mac/releases">Todas las versiones</a>
</p>

Necesitas tu propia copia de Counter-Strike 1.6 de Steam: mira «Qué necesitas».

## Funciones

- **Nativo en Apple Silicon e Intel.** Sin Windows, sin emulador, sin Wine. macOS 11 Big Sur o posterior.
- **Instalación fácil.** Encuentra el juego en Steam en tu Mac por sí solo. ¿No tienes Steam en el Mac? Descarga los archivos del juego de Steam desde el propio instalador, o elige una carpeta o un .zip (también de un PC con Windows).
- **El aspecto del Steam de antes.** Menú principal, opciones, consola y navegador de servidores como Counter-Strike en Steam en aquellos tiempos.
- **Una lista de servidores sin spam.** La lista normal de servidores de Counter-Strike está llena de spam: copias de servidores reales, jugadores falsos y servidores que te mandan a otro sitio. Todo eso se quita cada día, así que solo ves servidores reales.
- **Inicio de sesión de Steam** para servidores que solo dejan entrar a jugadores de Steam.
- **Juega sin conexión con bots** o crea tu propia partida.
- **Chat de voz** con el micrófono del Mac.
- **Hecho para Mac:** F1–F12 funcionan como teclas del juego, texto nítido en pantallas Retina, y los atajos del Mac vuelven en cuanto abres el menú.
- **11 idiomas**, entre ellos el español.
- **Muchas opciones:** mira, HUD, radar, vídeo, teclas, sonido, estado en Discord.
- **Tus ajustes se mantienen** al instalar una versión nueva.

## Capturas

| | |
|---|---|
| ![](../screenshots/choose-class.jpg) | ![](../screenshots/chat-console.jpg) |
| ![](../screenshots/server-browser.jpg) | ![](../screenshots/options.jpg) |

## Qué necesitas

- Un Mac con **macOS 11 Big Sur o posterior**.
- **Counter-Strike 1.6 de Steam.** Esta descarga es solo el programa que ejecuta el juego: los mapas, modelos y sonidos vienen de tu propia copia.
  1. Compra **Counter-Strike** en [Steam](https://store.steampowered.com/app/10/CounterStrike/) si aún no lo tienes.
  2. Instala Steam para Mac, inicia sesión e instala Counter-Strike desde tu biblioteca. Da igual que no se abra desde Steam en un Mac nuevo: solo hacen falta sus archivos.

## Instalación

1. Descarga **[Counter-Strike-Mac.dmg](https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg)** y ábrelo.
2. Arrastra **Counter-Strike** a **Aplicaciones**.
3. Abre **Counter-Strike** desde Aplicaciones.

### La primera vez: «Apple no ha podido verificar…»

Apple no ha revisado la app, así que macOS bloquea el primer arranque. Para permitirlo, una sola vez:

1. Haz clic en **OK** en el mensaje.
2. Abre **Ajustes del Sistema** > **Privacidad y seguridad**.
3. Baja. Junto a *Se ha bloqueado «Counter-Strike»*, haz clic en **Abrir igualmente**.
4. Escribe la contraseña del Mac y vuelve a hacer clic en **Abrir igualmente**.

En macOS 14 o anterior también puedes hacer clic derecho (Control-clic) en la app, elegir **Abrir** y luego **Abrir** otra vez. Después se abre con normalidad.

### Instalador

El primer arranque muestra la ventana de instalación. Elige de dónde vienen los archivos del juego:

- **Steam en este Mac**: se encuentra solo si Counter-Strike está instalado en Steam. ¿Juegos en otro disco? Haz clic en **Buscar Steam…**.
- **Descargar…** (junto a «Steam en este Mac»): descarga los archivos del juego de Steam con tu cuenta. Inicias sesión escaneando un código QR con la app de Steam del móvil.
- **Archivos del juego (.zip o carpeta)**: una carpeta de Half-Life o Counter-Strike 1.6, por ejemplo copiada de un PC con Windows, o un .zip de ella.

Haz clic en **Instalar**, espera alrededor de un minuto y luego **Jugar**. La próxima vez solo abre Counter-Strike. Una versión nueva vuelve a mostrar el instalador; tus ajustes se mantienen.

### Permisos

El juego puede pedir una vez:

- **Micrófono**: solo para el chat de voz. Puedes decir que no.
- **Conexiones de red entrantes**: haz clic en **Permitir** (hace falta para partidas en red local y para crear partidas).

Nada más: ni accesibilidad, ni grabación de pantalla, ni permisos de administrador.

## Servidores solo de Steam

Algunos servidores solo dejan entrar a jugadores con sesión de Steam. Para ellos, deja Steam abierto con la cuenta que tiene el juego y activa **Opciones > Extras > Entrar en los servidores con mi cuenta de Steam (Steam debe estar abierto)**.

## Desinstalar

Arrastra Counter-Strike de Aplicaciones a la Papelera. Los archivos del juego y los ajustes están en `~/Library/Application Support/Xash3D`. Borra también esa carpeta para quitarlo todo.

---

Cómo funciona, código fuente y créditos: en el [README en inglés](../README.md#why-a-server-list-without-fake-servers).

*Esto es una traducción. La versión más nueva está siempre en el [README en inglés](../README.md).*

## Aviso legal

Este es un proyecto no oficial hecho por fans. No está hecho, apoyado ni relacionado con Valve. Counter-Strike, Half-Life y Steam son marcas comerciales de Valve Corporation y se usan aquí solo para decir qué juego ejecuta. Esta descarga no incluye archivos de juegos de Valve: necesitas tu propia copia de Counter-Strike 1.6 de [Steam](https://store.steampowered.com/app/10/CounterStrike/).
