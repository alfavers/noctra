# Manual – Noctra

[Deutsch](manual.de.md) · [English](manual.en.md) · [Français](manual.fr.md) · Español · [Italiano](manual.it.md) · [Português](manual.pt.md) · [Türkçe](manual.tr.md)

## El primer día

1. Abre kitty. La bienvenida muestra los atajos más importantes.
2. Escribe `noctra` y mira el menú. También contiene una breve **guía**.
3. Escribe `p` y elige un proyecto. Los más recientes están arriba, ● significa: ya está en marcha. tmux se abre con las ventanas *code*, *shell* y *git*.
4. Sal del proyecto con **Ctrl+A**, luego **d**. Todo sigue en marcha, `p` te lleva de vuelta.

## Shell

| Entrada | Efecto |
|---|---|
| Tab | completar con búsqueda y vista previa |
| → | aceptar la sugerencia gris |
| ↑ | último comando que empieza como lo escrito |
| Ctrl+R | buscar en todo el historial |
| Ctrl+T / Alt+C | insertar un archivo / cambiar de carpeta |
| Ctrl+X, Ctrl+E | editar el comando en el editor |
| Alt+A | convertir una descripción en un comando (IA) |
| `z nombre` | saltar a una carpeta frecuente |
| `y` | gestor de archivos; el shell te sigue al cerrar |
| `ll`, `la`, `lt` | lista, con archivos ocultos, como árbol |
| `b archivo` / `md archivo` | mostrar un archivo en color / Markdown con formato |
| `v archivo` / `btop` | editor / monitor del sistema |
| `mkcd carpeta` / `..` / `...` | crear una carpeta y entrar / subir un nivel / dos |

Atajos de Git: `g` Git, `gs` estado, `ga` preparar, `gd` diff, `gds` diff preparado, `gc` commit, `gcm` commit con propuesta de la IA,
`gl` historial, `gp` push, `gpl` pull, `gsw` cambiar de rama, `lg` Lazygit. `git dft` muestra un diff según la sintaxis.

`noctra` y Tab muestra todos los comandos. Tab también completa temas, idiomas, stacks y copias de seguridad.

## kitty

| Teclas | Efecto |
|---|---|
| Ctrl+Mayús+T | nueva pestaña en la misma carpeta |
| Ctrl+Mayús+Intro | dividir la ventana |
| Ctrl+Mayús+Menos / Ctrl+Mayús+\ | dividir uno sobre otro / en paralelo |
| Ctrl+Mayús+I o Alt+I | abrir y cerrar el panel de la IA |
| Alt+flechas | cambiar de ventana |
| Ctrl+Mayús+Z | ampliar la ventana y volver |
| Ctrl+Más / Ctrl+Menos | tamaño de letra, Ctrl+0 lo restablece |

## tmux

Cada atajo empieza con **Ctrl+A**.

| Después | Efecto |
|---|---|
| `c` / `1`–`9` | nueva ventana / elegir ventana |
| <code>&#124;</code> / `-` | dividir en paralelo / uno sobre otro |
| `h` `j` `k` `l` | cambiar de panel, en mayúscula: cambiar el tamaño |
| `p` / `g` | proyecto / Lazygit superpuestos |
| `t` | terminal flotante, se abre y se oculta, permanece (`noctra float`) |
| `N` | notas del proyecto |
| `b` | escribir en todos los paneles a la vez |
| `a` | abrir y cerrar el panel de la IA |
| `i` | panel en vivo con gato y tiempo |
| `[`, luego `v` e `y` | retroceder, seleccionar, copiar |
| `r` | recargar la configuración |

## Espacios de trabajo, terminal flotante y notas

**Tras reiniciar el ordenador**, tmux está vacío. Noctra anota cada minuto dónde estabas:

- **Recuperar:** `noctra project` lo ofrece como primera entrada durante la primera media hora. `noctra workspace restore` funciona siempre, `noctra workspace` muestra los últimos estados y `noctra workspace restore 2` toma uno anterior.
- **Qué vuelve:** sesiones, ventanas, distribución y carpetas. Neovim, Vim, Helix, Lazygit, Lazydocker, Yazi, btop, htop y k9s arrancan de nuevo; lo demás recibe un shell.
- **Qué no se guarda:** lo que escribes, lo que se muestra y los argumentos de los programas. Los archivos se quedan en este ordenador.
- **Desactivar:** `noctra workspace off`. `noctra workspace forget` borra lo recordado.

**Terminal flotante:** Ctrl+A, luego `t` lo abre sobre tu ventana y las mismas teclas lo ocultan. Lo que corre dentro sigue. Cada sesión tiene el suyo. `exit` lo termina.

**Notas:** Ctrl+A, luego `N` abre las notas del proyecto en tu editor. `noctra note renovar el certificado` añade una línea, `noctra note show` muestra todo. Fuera de proyectos hay un archivo común. Están en `~/.local/share/noctra/notes`, no en el repositorio.

## Neovim

La barra espaciadora abre tras un momento un resumen de todos los comandos.

| Teclas | Efecto |
|---|---|
| Espacio, Espacio | buscar un archivo |
| Espacio, `f` `g` | buscar texto en el proyecto |
| Espacio, `f` `b` / `f` `r` | archivos abiertos / recientes |
| Espacio, `f` `s` / `f` `d` | símbolos del archivo / errores y avisos |
| Espacio, `e` | árbol de archivos |
| `gd` / `K` | ir a la definición / documentación |
| Espacio, `c` `a` / `c` `r` / `c` `f` | acción / renombrar / dar formato |
| Espacio, `c` `d` / `g` `l` | mensaje en este punto / commits |
| Espacio, `g` `g` / `g` `d` / `g` `h` | Lazygit / mostrar cambios / historial de este punto |
| Espacio, `t` `t` / `t` `f` / `t` `a` | prueba en este punto / todas las del archivo / todas las del proyecto |
| Espacio, `t` `l` / `t` `o` / `t` `s` | repetir la última prueba / salida / resumen |
| F9 o Espacio, `d` `b` | poner y quitar un punto de interrupción, con condición `d` `B` |
| F5 o Espacio, `d` `c` | iniciar el programa en el depurador, después continuar |
| Espacio, `t` `d` | iniciar la prueba de este punto en el depurador |
| Espacio, `d` `n` / `d` `i` / `d` `o` | línea siguiente / entrar en la función / salir de ella |
| Espacio, `d` `v` / `d` `u` / `d` `x` | valor bajo el cursor / abrir y cerrar la vista / terminar |
| Espacio, `/` / `x` / `?` | comentar la línea / cerrar el búfer / buscar entre todas las teclas |
| Espacio, `w` / `q` | guardar / cerrar |
| Ctrl+H / J / K / L | cambiar de ventana |
| Ctrl+\ | abrir y cerrar el terminal; dos veces Esc para retroceder y copiar |

Tus propios ajustes van en `~/.config/noctra/nvim.lua`, por ejemplo `vim.g.format_on_save = true`.

Los servidores de lenguaje se instalan en segundo plano en el primer inicio. `:Mason` muestra el progreso.
Los de TypeScript, Python, Rust, Go, Java y Dart pueden ejecutar código del proyecto. Por eso el editor pregunta la primera vez
si confías en el proyecto. `:NoctraTrust` cambia la respuesta a sí, `:NoctraTrust!` a no.

### Pruebas y depuración

Funciona con JavaScript y TypeScript (Vitest, Jest), Python (pytest, unittest), Go y Rust. ✓ y ✗ aparecen junto a la prueba, el mensaje en la línea
del error. Al detenerse, la vista muestra variables, llamadas, puntos de interrupción y la salida. Noctra descarga el depurador la primera vez.
Las pruebas y los programas solo se ejecutan en proyectos en los que confías.
También valen F10 y F11: línea siguiente y entrar en la función. En GNOME Terminal y Ptyxis, F11 activa en cambio la pantalla completa.

## Comandos

| Comando | Función |
|---|---|
| `noctra` | abrir el menú |
| `noctra help` / `noctra help tema` | mostrar todos los comandos / la guía de un tema, por ejemplo `ai` o `git` |
| `noctra guide` | guía con selección de temas |
| `noctra project`, `p` | elegir un proyecto y abrirlo en tmux |
| `noctra workspace` / `noctra workspace restore` | mostrar / recuperar espacios de trabajo |
| `noctra note` / `noctra note …` | abrir las notas del proyecto / añadir una línea |
| `noctra run`, `nr` | mostrar y ejecutar las tareas del proyecto: `nr test`, `nr build`, `nr start` |
| `noctra env` / `noctra env set NOMBRE` | variables del proyecto / guardar un secreto en el llavero |
| `noctra db` / `noctra db query SQL` | ver las bases de datos del proyecto / preguntar en SQL |
| `noctra new` / `noctra new next shop` | proyecto nuevo con una plantilla |
| `noctra ssh` / `noctra ssh web1` | elegir un servidor / conectar con Noctra |
| `noctra ssh --tiles web1 web2` / `--run "uptime" web1 web2` / `--look web1` | varios servidores lado a lado / una orden para todos / mostrar qué se ejecuta allí |
| `noctra speed` | medir la velocidad de internet |
| `noctra scene` / `noctra scene saver 10` | escenas vivas, también como salvapantallas |
| `noctra backdrop` / `noctra backdrop off` | fondo en movimiento detrás del texto |
| `noctra container` | elegir un contenedor en marcha y entrar con Noctra |
| `noctra sync` / `noctra sync add .gitconfig` | mantener iguales los ajustes en otros ordenadores / añadir otro archivo |
| `noctra ai`, `ai` | agente de IA, ver más abajo |
| `noctra ai until "just test"` | la IA trabaja hasta que pase la orden |
| `noctra commit`, `gcm` | proponer un mensaje de commit para los cambios preparados |
| `noctra theme` | cambiar de tema con vista previa, o directamente: `noctra theme dawn` |
| `noctra theme auto` | claro y oscuro con el sistema |
| `noctra theme new` | crear tu propio tema, Noctra comprueba el contraste |
| `noctra motion on` / `noctra motion off` | activar o desactivar las animaciones |
| `noctra dash` / `noctra cat` | panel en vivo con todos los gadgets / solo el gato, en toda la ventana |
| `noctra gadgets` / `noctra gadgets city Madrid` | activar o desactivar gadgets / ciudad para el tiempo |
| `noctra focus 25` / `noctra focus stop` | temporizador con aviso al final |
| `noctra todo Text` / `noctra todo done 1` | anotar una tarea / marcarla como hecha |
| `noctra agenda` / `noctra agenda add` | las citas de las próximas dos semanas / añadir un calendario |
| `noctra status` / `noctra status add dueño/proyecto` | estado de tus sitios web y de tu CI / vigilar un sitio o un proyecto de GitHub |
| `noctra gadgets new cafe` / `noctra gadgets test cafe` | crear un gadget propio / probarlo |
| `noctra notify 30` / `noctra notify off` | notificación para comandos de más de 30 segundos / desactivarla |
| `noctra lang` | cambiar de idioma |
| `noctra stack` / `noctra stack rust` | mostrar y añadir lenguajes de programación |
| `noctra keys` | atajos |
| `noctra doctor` / `noctra doctor --fix` | comprobar la instalación / corregir lo que encuentra |
| `noctra bench` | medir el tiempo de arranque del shell |
| `noctra install` | completar o reparar la instalación, opciones con `--help` |
| `noctra update` | descargar e instalar la nueva versión |
| `noctra restore` | listar y recuperar copias de seguridad |
| `noctra uninstall` | quitarlo de tu configuración |

## Iniciar y crear proyectos

`noctra run`, o `nr`, muestra todo lo que sabe hacer el proyecto y ejecuta lo que elijas. Con un nombre va directo: según el proyecto,
`nr test` ejecuta por ejemplo `pnpm run test`, `cargo test` o `php artisan test`. Añade sin más los demás argumentos: `nr test --watch`.
Noctra reconoce el gestor de paquetes por el archivo de bloqueo. Incluye las tareas de `package.json`, `composer.json`, `justfile` y `Makefile`.
La lista solo lee archivos; el código del proyecto se ejecuta cuando eliges una tarea.

`noctra new` crea un proyecto con la plantilla oficial del framework, con Git y la versión del lenguaje en `mise.toml`. Si falta el
lenguaje, Noctra ofrece instalarlo. El proyecto va a tu primera carpeta de proyectos, normalmente `~/Projects`. Las plantillas vienen de Internet.
Inicia un proyecto nuevo de Next.js con `nr dev`, porque `nr start` espera antes `nr build`.

## Secretos y .env

Un proyecto suele necesitar contraseñas y claves. Con Noctra pueden quedarse en el llavero del sistema en lugar de en un archivo legible, y `noctra run` se las da al programa al iniciarlo. Un archivo `.env` sigue funcionando, solo o junto con el llavero.

| Comando | Para qué |
|---|---|
| `noctra env` | nombres de todas las variables y su origen, nunca los valores |
| `noctra env set NOMBRE` | pide el valor y lo guarda, los largos así: `noctra env set KEY <key.pem` |
| `noctra env show NOMBRE` / `noctra env remove NOMBRE` | mostrar un valor / eliminarlo |
| `noctra env import` / `noctra env export` | pasar `.env` al llavero / escribir `.env` desde el llavero |
| `noctra env file on` / `noctra env file off` | `noctra run` también carga `.env` / ya no |
| `noctra env run comando` | iniciar cualquier comando con las variables |
| `noctra env copy carpeta` | copiar de otro proyecto, por ejemplo tras mover la carpeta |
| `noctra env list` / `noctra env clear` | todos los proyectos con variables / eliminar las de este proyecto |

- **Usar .env como antes:** No tienes que hacer nada. La mayoría de los frameworks leen el archivo por sí mismos. Para los programas que no lo hacen existe `noctra env file on`, también con otro nombre: `noctra env file .env.local`.
- **Qué prevalece:** primero lo que ya está definido en la shell, luego el llavero, luego el archivo.
- **Qué cuenta como proyecto:** la carpeta con `.git`, sin Git la carpeta en la que guardaste las variables, con todo lo que contiene. Si más tarde hay otro proyecto en el mismo lugar, Noctra pregunta antes.
- **Importar:** Tu archivo queda como está. Elimínalo tú cuando todo funcione sin él. Los valores con `$` se toman literalmente.
- **Límites:** El llavero protege los valores en el disco y evita que acaben en Git. Un programa que inicias los ve, y otros programas de tu cuenta también pueden consultar un llavero desbloqueado. Noctra guarda los valores solo en este equipo, `noctra sync` no los copia.
- **Agente de IA:** No recibe las variables, tampoco mediante `noctra run`. Para iniciar tú sin ellas: `NOCTRA_ENV=0 noctra run`.
- **Dónde:** GNOME Keyring o KWallet en Linux, el llavero en un Mac, cifrado por Windows en WSL. En un servidor sin llavero, usa `.env`.

## Bases de datos

`noctra db` muestra las tablas y filas de las bases de datos de un proyecto. Solo lee.

| Comando | Para qué |
|---|---|
| `noctra db` / `noctra db shop.sqlite` | abrir la vista / con una base de datos o un archivo concreto |
| `noctra db list` | todas las bases de datos encontradas |
| `noctra db tables` / `noctra db show orders` | las tablas / las primeras filas de una |
| `noctra db query "select …"` | una pregunta en SQL, con `--json` o `--csv` para scripts, `--limit 50` para el número de filas |
| `noctra db explain "select …"` | cómo encuentra las filas la base de datos, sin hacer la pregunta |

Si hay varias bases de datos, `--on NOMBRE` elige una.

- **Qué encuentra:** archivos SQLite del proyecto, direcciones como `DATABASE_URL` y las variables `DB_…` de Laravel de la shell, el llavero y `.env`, y los contenedores en marcha del proyecto con PostgreSQL, MySQL o MariaDB.
- **Otros contenedores:** Noctra no los abre por sí solo, únicamente por su nombre: `noctra db NOMBRE`.
- **Contraseñas guardadas por los programas:** `noctra db` no usa `~/.mylogin.cnf`. Si una línea de `~/.pgpass` empieza por `*:`, ese archivo no vale para otros servidores indicados en un archivo del proyecto. Las líneas con un host fijo funcionan mientras no haya una línea así.
- **Qué necesita:** nada para SQLite ni para bases de datos en Docker o Podman. Para un servidor en otro lugar debe estar instalado `psql` o `mariadb` (o `mysql`).
- **Teclas:** las flechas mueven, Enter muestra la fila completa, `s` ordena, `/` busca en todas las columnas, `d` muestra la estructura, `y` copia, `:` pregunta en SQL, `?` muestra todas las teclas, Esc vuelve.
- **Seguir referencias:** `↗` marca las columnas que apuntan a otra tabla. `f` salta allí a la fila correspondiente. En cualquier otra columna muestra todo lo conectado con la fila, también las tablas que la referencian, con el número de filas. Esc vuelve paso a paso.
- **Plan:** `x` muestra cómo encuentra las filas la base de datos. Amarillo significa que un paso recorre todas las filas.
- **A un archivo:** `e` guarda la vista con su búsqueda y orden como CSV o JSON, según la extensión del nombre, hasta 100.000 filas. Los archivos existentes no cambian.
- **Historial:** Ctrl+R muestra preguntas anteriores en SQL. Enter pregunta de nuevo, → edita, `*` conserva una para siempre, `x` borra. Están sin cifrar en `~/.local/state/noctra/db` y solo tú puedes leerlas. Una pregunta que empieza con un espacio no se guarda.
- **Solo lectura:** Noctra acepta una pregunta de lectura cada vez, en servidores sin `;` ni siquiera dentro de un texto, e indica a la base de datos que rechace cambios. Eso protege de errores. Las funciones de la base de datos con otros efectos se ejecutan igualmente, así que para datos importantes usa una cuenta que solo pueda leer.
- **Límites:** Una pregunta termina a los 15 segundos. La contraseña va por el entorno, nunca en una línea de comandos. Noctra no envía una contraseña de la shell o del llavero a una dirección que solo está en `.env`. SQLite puede dejar sus archivos auxiliares `-wal` y `-shm` junto a una base de datos.

## Servidores y contenedores

`noctra ssh web1` conecta como `ssh web1`, pero con el prompt, los colores y los atajos de Noctra. Las opciones de ssh siguen funcionando,
por ejemplo `noctra ssh -p 2222 yo@web1`. Sin nombre eliges entre los servidores de `~/.ssh/config`.

- **En el servidor:** Noctra no instala nada y no necesita root. Sus archivos están en `~/.cache/noctra-lean`; los tuyos no cambian.
- **Los ajustes del servidor** se cargan primero. Se conservan los suyos para tmux y Vim, y también starship, Oh My Zsh y Powerlevel10k. Noctra sustituye cualquier otro prompt, salvo que pongas allí `NOCTRA_PROMPT=0`.
- **`local.zsh` no se transfiere nunca**, porque puede contener secretos.
- **tmux en el servidor:** también Ctrl+A. Si ya estás en tmux en casa, pulsa Ctrl+A dos veces para el interior.
- **Varios lado a lado:** `noctra ssh --tiles web1 web2 web3` los abre en una ventana de tmux. En la lista, Tab marca varios. Ctrl+A, luego `b` escribe en todos a la vez mientras el marco esté rojo. Funciona en cualquier ventana dividida. Los paneles que abras después también cuentan, incluida la barra lateral de IA.
- **Una orden para todos:** `noctra ssh --run "uptime" web1 web2` la ejecuta al mismo tiempo y muestra las respuestas en orden. El código es 1 si falla en un servidor. ssh no pregunta contraseñas aquí, así que necesitas una clave.
- **Qué se ejecuta allí:** `noctra ssh --look web1`, o Ctrl+O en la lista, muestra carga, memoria y disco, tus sesiones de tmux y screen y los contenedores en marcha. Intro abre lo que elijas. Ves los contenedores si tu usuario puede usar Docker o Podman allí sin root.
- **Eliminar:** `noctra ssh --clean web1`
- **Si no funciona**, por ejemplo con un shell restringido, usa allí simplemente `ssh`.

`noctra container` hace lo mismo con los contenedores en marcha de Podman y Docker. En contenedores sin bash ni zsh, como Alpine, el prompt es más sencillo.

Para los dev containers, indica Noctra como dotfiles en VS Code. Cada dev container nuevo se inicia con prompt, colores y atajos:

```json
"dotfiles.repository": "alfavers/noctra"
```

## Prueba de internet

`noctra speed` mide en unos 20 segundos la descarga, la subida y lo rápido que llega una respuesta.

- **La nota** de A+ a F muestra cuánto más tardan las respuestas mientras la línea está llena. Una mala nota explica por qué se cortan las videollamadas aunque la línea sea rápida. Suele ayudar SQM o QoS en el router.
- **Resultados anteriores:** `noctra speed history` los muestra, `noctra speed history clear` los borra. Para scripts existe `--json`.
- **Al otro lado** está el servicio público de medición de Cloudflare. Ve tu dirección IP como cualquier sitio web. Noctra solo mide cuando inicias la orden, y los resultados se quedan en tu ordenador.
- **Cantidad de datos:** cuanto más rápida la línea, más. 500 Mbit/s necesitan unos 250 MB por dirección, y nunca son más de 4 GB por dirección. No lo uses con una tarifa móvil pequeña.
- **No muy a menudo:** Cloudflare limita cuánto puede pedir una dirección. Tras pruebas grandes puede hacer falta una pausa de hasta una hora; Noctra indica cuánto.
- **Límites:** no se usa un proxy, y otras descargas a la vez falsean el resultado.

## Escenas y salvapantallas

`noctra scene` llena la ventana con un pequeño mundo que responde al ratón:

| Escena | Ratón | Clic |
|---|---|---|
| `pond` estanque de koi | hace olas | comida, y los koi vienen |
| `space` vuelo estelar | dirige | salto |
| `fire` hoguera | es el viento | chispas |
| `fireworks` fuegos artificiales | – | envía un cohete allí |
| `aurora` aurora boreal | las luciérnagas lo siguen | estrella fugaz |
| `code` lluvia de código | aparta los caracteres | envía un anillo |

- **Teclas:** ← y → cambian de escena, 1 a 6 eligen directamente, Espacio hace clic en un lugar al azar, `q` sale.
- **Salvapantallas:** `noctra scene saver 10` inicia una escena al azar tras 10 minutos sin teclear, `noctra scene saver off` lo apaga. Al principio está apagado. Cualquier tecla o movimiento del ratón lo termina. Los programas siguen detrás. Un bloqueo propio en tmux o un `TMOUT` propio en zsh se mantiene, y entonces no se inicia allí.
- **No bloquea:** no pide contraseña. Para bloquear usa tu sistema.
- **Dónde se inicia:** siempre en tmux; fuera, solo cuando el shell espera una orden. Fuera de tmux, un ajuste nuevo vale en ventanas nuevas.
- **Los colores** vienen de tu tema. Con las animaciones apagadas (`noctra motion off`) hay una imagen quieta. Con batería y por SSH hay menos imágenes por segundo.

## Fondo en movimiento

`noctra backdrop` pone una imagen en movimiento detrás del texto, con los colores de tu tema: `aurora` aurora boreal, `space` nubes de estrellas, `pond` agua, `snow` nieve, `embers` ascuas.

- **Ajustarlo:** `noctra backdrop` abre una selección y la ventana lo muestra al momento. `noctra backdrop space soft` lo hace directamente, las intensidades son `soft`, `normal` y `strong`. `noctra backdrop off` lo apaga. Al principio está apagado.
- **Dónde funciona:** en kitty desde la 0.49 y en Ghostty, también con tmux y Neovim dentro. Ghostty vuelve a leer el ajuste con Ctrl+Mayús+, y en el Mac con Cmd+Mayús+,. Otros terminales como Ptyxis o GNOME Terminal no pueden hacerlo, para ellos está `noctra scene`.
- **Carga:** lo dibuja la tarjeta gráfica. En kitty la imagen solo se mueve mientras trabajas en la ventana o un programa escribe algo en ella, después se queda quieta y no consume nada. Con batería reduce la autonomía, ahí es mejor `off`.
- **Legibilidad:** el brillo tiene un límite fijo, el texto, las barras y la selección no cambian. Los comentarios pálidos se leen mejor con `soft` y peor con `strong`. Con `noctra motion off` es una imagen fija.

## Varios ordenadores

`noctra sync` mantiene iguales en todos los ordenadores el tema, el idioma, el nombre, los lenguajes de programación, el modelo de IA, `local.zsh` y los ajustes de yazi y btop.

1. **Primer ordenador:** `noctra sync`. Si has iniciado sesión en GitHub con `gh`, Noctra crea allí el repositorio privado `noctra-sync`. Si no: `noctra sync setup` con la dirección de un repositorio Git vacío.
2. **Clave:** `noctra sync key` la muestra. Guárdala en tu gestor de contraseñas. Sin ella nadie puede leer los datos, tampoco tú.
3. **Otro ordenador:** también allí `noctra sync`, luego pega la clave.

Después basta con `noctra sync` en cada ordenador cuando hayas cambiado algo.

- **Cifrado:** `age` lo cifra todo en tu ordenador. En el repositorio solo hay un archivo ilegible.
- **Más archivos:** `noctra sync add ~/.gitconfig` añade archivos o carpetas de tu carpeta personal, `noctra sync remove` los quita.
- **Nunca se incluyen** las claves de IA ni la memoria de la IA. Noctra omite los archivos típicos con claves privadas y contraseñas, también en las carpetas añadidas. No reconoce contraseñas en otros archivos.
- **Modificado en dos ordenadores:** Noctra muestra la diferencia y pregunta. Todo lo sobrescrito está en `noctra restore`.
- **Borrar:** si borras un archivo sincronizado o un tema, el siguiente `noctra sync` pregunta si también debe desaparecer de los otros ordenadores. Si respondes que no, vuelve. Si otro ordenador lo ha cambiado entretanto, se queda. Lo borrado allí está en `noctra restore`. Todos los ordenadores necesitan Noctra 1.28. Si algo falta solo porque un disco no está conectado, detente con Ctrl+C. `noctra sync remove` saca una entrada por completo de la sincronización, y los archivos se quedan en cada ordenador.
- **Terminar:** `noctra sync off`

## Tu propio tema

`noctra theme new` abre un asistente. Eliges fondo y acento, y Noctra encuentra los demás colores. Una imagen muestra el prompt, código y un diff mientras los cambias, y junto a cada color aparece su contraste.

- **Legible:** El texto necesita un contraste de 7:1 sobre el fondo, los demás colores 4,5:1. ✗ marca lo que se lee mal, `f` lo repara con el menor cambio posible. **Contraste: alto** pide 7:1 (WCAG AAA) en todos los colores, 4,5:1 sobre selecciones y palabras destacadas.
- **Teclas:** ←→ cambia, `+` `-` para la claridad, `<` `>` para la intensidad, Enter acepta un color como `#7fb0ff`, `z` elige al azar, `u` deshace, `s` guarda.
- **De otro terminal:** `noctra theme import Dracula.conf` lee temas de kitty, Ghostty y Windows Terminal (JSON).
- **Sin preguntas:** `noctra theme new mar --background '#0a1a20' --accent '#ff9966'`, también con `--light`, `--soft`, `--strong` o `--contrast`.
- **Comprobar:** `noctra theme check mar` muestra el contraste de todos los colores, `--fix` los repara. También existen `noctra theme edit mar` y `noctra theme remove mar`.
- **Compartir:** Un tema es el archivo `~/.config/noctra/themes/mar.theme`. Solo contiene colores, nada en él se ejecuta. `noctra sync` lo lleva a tus otros ordenadores. Si eliminas un tema, la próxima sincronización pregunta si también debe desaparecer allí.

## Claro, oscuro y alto contraste

`noctra theme auto` cambia el tema entre claro y oscuro con el sistema. Si tu tema actual es oscuro, se queda para el modo oscuro; si es claro, para el claro.
Así eliges los dos a la vez: `noctra theme auto dawn velvet`. Un tema fijo como `noctra theme night` termina el cambio automático.

- **Alto contraste:** `contrast-dark` y `contrast-light`. Cada color de texto alcanza al menos 7:1 (WCAG AAA) sobre el fondo y en las líneas modificadas. Las palabras resaltadas y las selecciones tienen al menos 4,5:1.
- **Contraste activado en el sistema:** con `auto`, Noctra usa entonces por sí mismo los temas de contraste.
- **Ventanas abiertas:** tmux, Neovim y kitty cambian al instante, las shells abiertas en la próxima línea de entrada.
- **Cómo funciona:** Linux y macOS avisan del cambio mediante un pequeño servicio que instala `auto`. En WSL y sin servicio, Noctra lo comprueba al abrir una shell.

## Lenguajes de programación

`noctra stack` muestra y añade entornos. Para usar otra versión en un proyecto, ejecuta allí `mise use node@24`.
La versión queda anotada en `mise.toml` y se activa al entrar en la carpeta.

| Entorno | Contiene |
|---|---|
| `node`, `deno` | JavaScript y TypeScript, con pnpm y Bun o con Deno |
| `python`, `ruby`, `php` | Python, Ruby, PHP con Composer |
| `go`, `rust`, `zig`, `cpp` | Go, Rust, Zig, CMake y Ninja para C y C++. El compilador de C lo pone el sistema |
| `java`, `kotlin`, `dotnet`, `swift` | Java, Kotlin con Gradle, .NET con C#, Swift |
| `flutter` | Flutter y Dart |
| `infra`, `cloud` | OpenTofu y Helm, kubectl, k9s y lazydocker |

Neovim instala por sí mismo los servidores de lenguaje y los colores de sintaxis. Reconoce los frameworks en `package.json`: Vue, Nuxt, Svelte, Astro,
Angular, Tailwind CSS, Prisma, GraphQL y Biome. Su servidor llega con el primer proyecto en el que confíes. React, Next.js, Django,
Laravel, Rails y Spring usan el servidor de su lenguaje. Espacio y luego `cf` da formato con el Prettier del proyecto, si no con Biome, Ruff o el servidor de lenguaje.

## Animaciones

En todos los terminales: una luz sobre el logotipo al abrir y en el menú, movimiento en Neovim y el indicador de la IA. La estela del cursor solo existe en kitty.
`noctra motion off` lo desactiva todo, `noctra motion on` lo vuelve a activar.
Si no eliges nada, vale el ajuste de tu sistema para reducir el movimiento. Las ventanas de Neovim abiertas cambian al momento.

## Gadgets

`noctra dash` o Ctrl+A y luego `i` abre el panel: reloj, tiempo, procesador, memoria, red, tarjeta gráfica, batería, almacenamiento, concentración, tareas, música, tus commits, calendario, programas activos, contenedores, reloj mundial y GitHub. Algunos valores están también arriba en tmux y bajo el saludo.

Allí vive un gato. Corre cuando el procesador tiene mucho que hacer, baila con la música, trabaja contigo mientras te concentras, duerme de noche, se cansa con la batería vacía y salta tras un commit. Detrás ves el tiempo real de tu ciudad con lluvia, nieve, niebla o tormenta, y sin ciudad la estación del año.

- **Activar y desactivar:** `noctra gadgets` los muestra todos, en el panel pulsa `e`. Directamente: `noctra gadgets off cat media`, `noctra gadgets bar off` para tmux, `noctra gadgets welcome off` para el saludo y `noctra gadgets off` para todo.
- **Fina o económica:** `noctra gadgets quality high` dibuja el gato y el cielo con el doble de resolución y más fluidez, `eco` con puntos más grandes y menos cálculo. `auto` usa la fina, y la económica con batería y por SSH. En el panel cambia la tecla `h`.
- **El tiempo:** solo después de `noctra gadgets city Madrid`. Open-Meteo.com recibe entonces el nombre para la búsqueda y después solo la posición, redondeada a un kilómetro aproximadamente. `noctra gadgets city off` la borra, `noctra gadgets unit f` muestra Fahrenheit. Datos: Open-Meteo.com, CC BY 4.0.
- **Citas:** `noctra agenda add` pide un archivo de calendario, una carpeta con esos archivos o la dirección privada de un calendario (iCal, `https://…`), como la que ofrecen Google, Outlook, iCloud y Nextcloud. Noctra lo lee cada 15 minutos y nunca cambia nada en él. La dirección es como una contraseña: se queda en `~/.config/noctra/calendars.txt`, solo tú puedes leer ese archivo y `noctra sync` no lo incluye. tmux muestra solo la hora de la próxima cita, nunca el título.
- **GitHub:** al principio está desactivado. `noctra gadgets on github` muestra las pull requests abiertas mediante tu sesión de `gh`.
- **Estado:** `noctra status add example.com` vigila un sitio web, `noctra status add dueño/proyecto` la CI de un proyecto de GitHub con tu `gh` conectado, también si la CI se ejecuta en otro lugar y solo informa a GitHub. Noctra pregunta cada 5 minutos mientras tmux con su barra o el panel esté abierto. Si algo falla, mira una segunda vez antes de enviar una notificación, y avisa de nuevo cuando funciona. La tarjeta también avisa 14 días antes de que termine un certificado. `noctra status` acaba con el código 1 si algo falla y con 3 si no se puede saber, útil en scripts. Las direcciones se quedan en `~/.config/noctra/status.txt` en este equipo.
- **Reloj mundial:** `noctra gadgets world America/New_York Asia/Tokyo`.
- Los demás valores se quedan en tu ordenador. Algunos no existen en todas partes: la música solo en Linux, la temperatura del procesador no en macOS.
- Los gadgets necesitan `python3`. Con `noctra motion off` la imagen queda quieta.

## Gadgets propios

`noctra gadgets new cafe` crea un pequeño programa en `~/.config/noctra/gadgets`, `noctra gadgets test cafe` lo ejecuta y muestra la tarjeta y todos los errores. Puede estar escrito en cualquier lenguaje.

- Lo que escribe se convierte en la tarjeta. La primera línea es también el texto corto para tmux y el saludo. Un tabulador lleva el resto de una línea a la derecha.
- `:green Texto` colorea una línea (red, orange, yellow, green, cyan, blue, purple, pink, muted), `:bar 70` dibuja una barra en porcentaje, `:graph 1 4 2 8` una curva.
- Los comentarios al principio del archivo deciden cómo aparece: `noctra-title`, `noctra-icon`, `noctra-every` (`30s`, `5m`, `1h`), `noctra-bar: on` para tmux y `noctra-greeting: on` para el saludo.
- Un programa así se ejecuta con tus permisos, así que añade solo lo que conozcas. Noctra inicia solo programas que te pertenecen y que nadie más puede cambiar, y los detiene tras 20 segundos. `noctra sync` no los copia.
- Sin salida no hay tarjeta. `noctra gadgets off cafe` lo desactiva, y un panel abierto encuentra un gadget nuevo tras reiniciarlo.

## Notificaciones

Si un comando ha tardado más de 20 segundos y su ventana no está a la vista, una notificación te dice que ha terminado o ha fallado. `noctra notify 60` cambia el tiempo, `noctra notify off` lo desactiva, `noctra notify test` envía una de prueba.

- Solo nombra el programa, por ejemplo `just test`, nunca opciones, nombres de archivo ni lo que sigue.
- Los editores, `ssh`, `less` y otros programas en los que trabajas no avisan, ni tampoco lo que terminas con Ctrl+C. Para añadir más: `NOCTRA_QUIET=(name)` en `~/.config/noctra/local.zsh`.
- Por SSH la muestra tu propio terminal: kitty, Foot, iTerm2, Ghostty y WezTerm pueden hacerlo.
- Si un terminal no revela si su ventana está delante, la notificación llega siempre. En un Mac, Noctra mira entonces qué programa está delante.

## Terminales

Noctra configura cada uno de estos terminales si lo encuentra durante `noctra install`. ¿Lo instalaste después? `noctra install --config-only`.

| Terminal | Después de la instalación |
|---|---|
| kitty | nada que hacer |
| iTerm2 | la instalación ofrece **Noctra** como predeterminado; más tarde lo hace `noctra doctor --fix`. Después reinicia iTerm2. Tus perfiles no cambian |
| Ghostty | las pestañas abiertas siguen el tema en la siguiente línea de entrada, salvo dentro de tmux o con colores propios. Si no, recargar la configuración: Ctrl+Mayús+, en Linux, Cmd+Mayús+, en macOS |
| WezTerm, Alacritty | nada que hacer, los cambios de tema actúan al momento |
| GNOME Terminal | la instalación ofrece usar **Noctra** como predeterminado; más tarde lo hace `noctra doctor --fix`. Los cambios de tema actúan al momento |
| Ptyxis (Fedora), no como Flatpak | como GNOME Terminal, y Noctra cambia también la fuente. En Ptyxis vale para todos los perfiles |
| Foot, Terminator | nada que hacer, las ventanas nuevas usan Noctra. Si ya habías configurado Terminator, haz clic derecho y elige **Noctra** en Perfiles |
| Konsole, Tilix, COSMIC Terminal | ejecuta `noctra doctor --fix` en ese terminal y abre una pestaña nueva. Konsole muestra un tema nuevo solo tras reiniciarse |
| Xfce Terminal desde 1.1 | como Konsole. No tiene perfiles, por eso Noctra cambia los propios ajustes y los restaura al desinstalar |
| Terminal de macOS | como iTerm2, pero sin reiniciar, si ejecutas la instalación en este terminal. Desde macOS 26, las versiones anteriores no muestran todos los colores. Terminal conserva los colores de un perfil cargado. Si cambias un tema propio, Noctra ofrece volver a cargarlo. A mano: primero elimina el perfil en los ajustes y después abre el archivo, si no aparece un segundo perfil con un 1 en el nombre. Las ventanas abiertas pasan entonces al perfil predeterminado |
| Windows Terminal | reiniciarlo y abrir **Noctra (Ubuntu)** en la lista de perfiles, ver más abajo |

Si ya tienes tu propia configuración de WezTerm, o una sección `[general]` en Alacritty, la instalación muestra la línea que debes
añadir. Convierte antes un `alacritty.yml` antiguo con `alacritty migrate`. En estos terminales, Ctrl+Mayús+I abre la IA como panel lateral, y en ventanas de menos de 110 columnas, en toda la ventana.
Foot conoce ambas; en los demás terminales de Linux y en Windows Terminal usa Alt+I, en el Terminal de macOS `noctra ai side`. Fuera de tmux, Noctra abre para ello una sesión de tmux que termina con el shell.
En un Mac se han probado iTerm2, Ghostty, WezTerm, kitty y el Terminal con macOS 27 y Apple Silicon.

### Windows Terminal con WSL 2

Noctra funciona dentro de WSL. Si falta, abre PowerShell como administrador, ejecuta `wsl --install -d Ubuntu` y reinicia Windows.
Después en PowerShell, sin permisos de administrador:

```powershell
irm https://raw.githubusercontent.com/alfavers/noctra/main/install.ps1 -OutFile install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

La primera línea solo descarga el script, puedes leerlo antes. `Bypass` vale solo para esta llamada. Si ya estás en WSL, basta con la instalación normal allí.

- **Fuente:** si falta tras reiniciar Windows Terminal, cierra la sesión de Windows y vuelve a entrar.
- **Panel de la IA:** Alt+I, en tmux también Ctrl+A, luego a.
- **Portapapeles:** `y` en Neovim copia a Windows, Ctrl+Mayús+V pega desde Windows.
- **Claves de API:** Windows las cifra para tu usuario de Windows. Están en `~/.config/noctra/keys`.
- **Modo automático:** en WSL los comandos siguen preguntando, el entorno aislado aún no está aprobado allí.

Esta vía todavía no se ha probado en un ordenador Windows real.

## IA

`noctra ai setup` configura el proveedor, `noctra ai` inicia la conversación, `noctra ai "pregunta"` encarga una sola tarea.
Las respuestas aparecen párrafo a párrafo. Ctrl+C detiene al agente. `noctra ai forget` elimina las claves guardadas.

**Ollama:** `noctra ai setup ollama` usa un modelo en tu propio equipo, sin clave y sin costes. Tu código y tus preguntas se quedan
allí. Instala Ollama desde ollama.com y carga un modelo que sepa usar herramientas, por ejemplo `ollama pull qwen3:8b`. La configuración
solo ofrece modelos adecuados y ninguno que Ollama ejecute en su nube. Los modelos pequeños cometen más errores que los grandes
de los proveedores, así que revisa bien sus cambios. Sin tarjeta gráfica, una respuesta puede tardar minutos. Noctra usa un contexto de
32 768 tokens, `OLLAMA_CONTEXT_LENGTH=65536` permite conversaciones más largas y necesita más memoria. El agente necesita un modelo con al menos 8192.
`OLLAMA_HOST` indica otra dirección. Si es otro equipo, necesita https, y tu código va allí.

**Panel lateral:** Ctrl+Mayús+I o Alt+I lo abre y lo cierra, en tmux también Ctrl+A y luego a. `noctra ai side`
hace lo mismo. El agente sigue trabajando con el panel cerrado, solo `/exit` lo termina. Cada proyecto tiene su propia conversación.

| En la conversación | Efecto |
|---|---|
| `/auto` | activar y desactivar el modo automático |
| `/until orden` | trabajar hasta que pase esta orden; `/until off` lo termina |
| `/undo` | deshacer los cambios de archivos de la última tarea |
| `/compact` | resumir la conversación; puedes añadir lo que importa |
| `/sessions` | mostrar todas las conversaciones del proyecto con número, fecha y modelo |
| `/resume [n.º]` | continuar la última conversación o la elegida, con el mismo proveedor y modelo |
| `/rename [n.º] nombre` | renombrar esta conversación o la elegida |
| `/delete n.º` | eliminar definitivamente una conversación, tras confirmarlo |
| `/memory` | mostrar las notas |
| `/remember texto` | recordar para este proyecto, con `user:` delante para todos los proyectos |
| `/forget 2` | eliminar la nota 2 |
| `/new`, `/help`, `/exit` | nueva conversación, ayuda, salir |

**Modo automático:** el agente guarda los cambios sin preguntar. Los comandos se ejecutan en un entorno aislado sin red, sobre una
vista copiada del proyecto, y después se aplican los archivos modificados. `/undo` también los deshace. Se te sigue preguntando

- por archivos que inician programas por sí mismos, por ejemplo `mise.toml`, hooks de Git o dotfiles,
- con más de 2000 archivos modificados o 100 MB a la vez,
- si un comando falla en el entorno aislado o necesita más, por ejemplo `npm install` o `git commit`. Entonces no se aplica
  nada de él, y tú decides si puede ejecutarse normalmente.

El entorno aislado necesita Linux y Bubblewrap 0.11 o posterior. Sin él, también en macOS, cada comando pregunta. El código escrito por el
agente se ejecuta con tus permisos en cuanto tú o uno de tus programas lo inicia, por ejemplo un editor o un servicio que
vigila archivos. Revisa antes los cambios con `gd`.

**Memoria:** el agente propone lo que quiere recordar y solo lo guarda con tu consentimiento. Las notas son
archivos legibles en `~/.config/noctra/memory`. Las contraseñas y claves no deben estar ahí.

**Las conversaciones largas** se resumen automáticamente. Tras cada respuesta ves lo lleno que está el contexto. Todas las conversaciones
se guardan sin cifrar en `~/.local/state/noctra/ai`.

### Trabajar hasta que funcione de verdad

`noctra ai until "just test"` hace trabajar a la IA por rondas: cambiar, comprobar, mejorar. Puedes añadir una tarea: `noctra ai until "just test" "Añade una búsqueda"`. En una conversación, `/until just test` hace lo mismo y vale para cada petición siguiente.

- **Noctra comprueba por sí mismo:** la orden la inicia Noctra, no la IA. Solo su resultado termina el trabajo, no lo que diga la IA.
- **Límites:** termina tras 8 rondas, o cuando la IA ya no cambia nada. `/undo` deshace de una vez los cambios de todas las rondas.
- **Consentimiento:** los cambios preguntan como siempre, con `a` los permites todos. La comprobación corre en el sandbox, porque la IA puede haber escrito lo que allí se inicia. Si no pasa, o no hay sandbox, Noctra pregunta una vez si esta orden puede ejecutarse normalmente.
- **Pruebas cambiadas:** si la IA también cambió pruebas, se dice al final. Míralas, porque una prueba también pasa si se debilita.
- **Coste:** cada ronda es una nueva petición a tu proveedor.

También sin `/until`, cada petición con cambios termina con la última orden que pasó después, o con el aviso de que los cambios están sin comprobar. Los archivos que cambia o borra una orden permitida normalmente no se cuentan.

## Personalizar

| Qué | Dónde |
|---|---|
| Alias, variables, funciones propias | `~/.config/noctra/local.zsh` |
| Más carpetas de proyectos | `projects=/home/yo/Projects:/srv/code` en `~/.config/noctra/settings.conf` |
| kitty, tmux, Git | en el archivo correspondiente, debajo del bloque de Noctra |
| yazi | `~/.config/noctra/yazi/yazi.toml`; los complementos de `ya pkg` se conservan |
| Desactivar la bienvenida | `export NOCTRA_WELCOME=0` en `~/.zshenv` |

Tus propias configuraciones de Neovim, yazi, btop y Lazygit tienen prioridad sobre las de Noctra.

## Si algo no funciona

| Problema | Solución |
|---|---|
| Error poco claro | `noctra doctor` indica la causa y el comando |
| Aparecen cuadros en lugar de símbolos | elegir la fuente *JetBrainsMono Nerd Font* en el terminal; en kitty ya está puesta |
| Recuperar un archivo antiguo | `noctra restore` |
| El shell arranca despacio | `noctra bench`, después revisar `local.zsh` |
