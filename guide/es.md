## start · Primeros pasos

1. `noctra` abre el menú, `noctra help` muestra todos los comandos.
2. `p` elige un proyecto y lo abre en tmux con las ventanas *code*, *shell* y *git*.
3. **Ctrl+A**, luego **d** sale del proyecto. Todo sigue en marcha, `p` te lleva de vuelta.
4. **Ctrl+Mayús+I** o Alt+I abre y cierra la IA al lado.

¿Olvidaste un atajo? `noctra keys`. ¿Algo falla? `noctra doctor`.

## shell · Escribir más rápido

- **Tab** completa con búsqueda y vista previa, **→** acepta la sugerencia gris.
- **Ctrl+R** busca en el historial, **Ctrl+T** inserta un archivo.
- `z nombre` salta a una carpeta frecuente, `y` abre el gestor de archivos.
- `nr` inicia, prueba y compila tu proyecto, `noctra new` crea uno nuevo.
- `noctra env set NOMBRE` guarda un secreto del proyecto en el llavero, `nr` se lo da al programa. Los archivos `.env` siguen funcionando.
- `noctra db` muestra las bases de datos del proyecto, solo lectura: SQLite, y PostgreSQL y MySQL en contenedores. `f` sigue las referencias a otras tablas.
- `ll`, `la` y `lt` listan archivos, `b archivo` los muestra en color, `md archivo` da formato a Markdown.
- **Alt+A** convierte «buscar archivos grandes» en un comando, sin ejecutarlo.

## tmux · Proyectos y ventanas

Cada atajo empieza con **Ctrl+A**, después:

- `|` y `-` dividen el panel, `h` `j` `k` `l` cambian de panel
- `c` abre una ventana, `1` a `9` eligen una
- `p` proyecto, `g` Lazygit, `t` shell, `a` IA
- `[` retrocede, `v` selecciona, `y` copia

Noctra encuentra los proyectos en `~/Projects` y carpetas parecidas.

`noctra ssh` lleva tu prompt y tus atajos a servidores, `noctra container` a contenedores.

Ctrl+A, luego `b` escribe en todas las partes de una ventana a la vez, y el marco se pone rojo. `noctra ssh --tiles web1 web2` abre así varios servidores lado a lado.

## git · Git

- `gs` estado, `gd` cambios, `ga` preparar, `gc` commit
- `gcm` pide a la IA un mensaje de commit
- `gl` historial, `gsw` cambiar de rama, `gp` push, `gpl` pull
- `lg` abre Lazygit para todo lo demás

## editor · Neovim

`v archivo` abre el editor. La **barra espaciadora** muestra todos los comandos tras un momento. Los principales:

- Espacio Espacio: buscar un archivo, Espacio `f` `g`: buscar texto
- Espacio `e`: árbol de archivos, Espacio `/`: comentar la línea
- `gd`: ir a la definición, `K`: documentación, Espacio `c` `r`: renombrar
- Espacio `t` `t`: prueba en este punto, F9: punto de interrupción, F5: depurar
- **Ctrl+\\**: abrir y cerrar el terminal
- Espacio `?`: buscar entre todas las teclas
- Espacio `w`: guardar, Espacio `q`: cerrar

Tus propios ajustes van en `~/.config/noctra/nvim.lua`.

## ai · Agente de IA

`noctra ai setup` configura Claude, OpenAI, Mistral o un modelo en tu equipo (Ollama). Después, `ai` inicia la conversación en el proyecto.

- Escribe lo que necesitas: «Averigua por qué falla la prueba.»
- Cada cambio y cada comando pregunta antes. `/auto` deja que el agente trabaje solo, `/undo` deshace sus cambios.
- `/remember texto` guarda una nota, `/memory` las muestra todas.
- `/compact` resume una conversación larga, `/resume` continúa la última.
- Cada conversación se guarda: `/sessions` las muestra, `/resume 2` abre, `/rename 2 nombre` renombra, `/delete 2` elimina.

Los archivos leídos se envían al proveedor elegido. Los archivos con secretos están bloqueados.

## look · Aspecto e idioma

- `noctra theme` cambia el tema con vista previa, `noctra lang` el idioma.
- `noctra theme auto` cambia entre claro y oscuro con el sistema, `noctra theme contrast-dark` tiene un contraste muy alto.
- `noctra theme new` crea tu propio tema y comprueba el contraste.
- `noctra motion off` desactiva todas las animaciones, `noctra motion on` las activa de nuevo.
- `noctra dash` abre el panel con tiempo, ordenador y gato. `noctra gadgets` activa o desactiva cada parte, `noctra gadgets city Madrid` elige la ciudad.
- `noctra focus 25` mide un rato de concentración, `noctra todo Texto` guarda una tarea.
- `noctra agenda add` añade tu calendario, `noctra agenda` lo muestra. `noctra notify 30` avisa cuando termina un comando largo.
- `noctra status add example.com` vigila un sitio web o, con `dueño/proyecto`, una CI. `noctra gadgets new cafe` crea un gadget propio.
- `noctra stack` instala lenguajes de programación.
- Tus ajustes de Zsh van en `~/.config/noctra/local.zsh`.
- `noctra sync` lleva tus ajustes cifrados a otros ordenadores.

## trouble · Si algo no funciona

- `noctra doctor` lo comprueba todo e indica la solución, `noctra doctor --fix` lo corrige al momento.
- ¿Cuadros en lugar de símbolos? Elige la fuente *JetBrainsMono Nerd Font* en tu terminal.
- `noctra install` repara la instalación sin tocar tus ajustes.
- `noctra restore` recupera una copia, `noctra uninstall` elimina Noctra.
