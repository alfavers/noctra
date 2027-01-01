## start · Primeiros passos

1. `noctra` abre o menu, `noctra help` lista todos os comandos.
2. `p` escolhe um projeto e o abre no tmux com as janelas *code*, *shell* e *git*.
3. **Ctrl+A**, depois **d** sai do projeto. Tudo continua rodando, `p` leva você de volta.
4. **Ctrl+Shift+I** ou Alt+I abre e fecha a IA ao lado.

Esqueceu um atalho? `noctra keys`. Algo travou? `noctra doctor`.

## shell · Digitar mais rápido

- **Tab** completa com busca e pré-visualização, **→** aceita a sugestão em cinza.
- **Ctrl+R** busca no histórico, **Ctrl+T** insere um arquivo.
- `z nome` salta para uma pasta que você visita com frequência, `y` abre o gerenciador de arquivos.
- `nr` inicia, testa e compila seu projeto, `noctra new` cria um novo.
- `noctra env set NOME` guarda um segredo do projeto no chaveiro, `nr` o entrega ao programa. Arquivos `.env` continuam funcionando.
- `noctra db` mostra os bancos de dados do projeto, somente leitura: SQLite, e PostgreSQL e MySQL em contêineres. `f` segue referências a outras tabelas.
- `ll`, `la` e `lt` listam arquivos, `b arquivo` os mostra em cores, `md arquivo` renderiza Markdown.
- **Alt+A** transforma “encontrar arquivos grandes” em um comando, sem executá-lo.

## tmux · Projetos e janelas

Todo atalho começa com **Ctrl+A**, depois:

- `|` e `-` dividem o painel, `h` `j` `k` `l` trocam de painel
- `c` abre uma janela, `1` a `9` selecionam uma
- `p` projeto, `g` Lazygit, `t` shell, `a` IA
- `[` rola para trás, `v` seleciona, `y` copia

O Noctra encontra projetos em `~/Projects` e pastas semelhantes.

`noctra ssh` leva seu prompt e seus atalhos para servidores, `noctra container` para containers.

Ctrl+A, depois `b` digita em todas as partes de uma janela ao mesmo tempo, e a moldura fica vermelha. `noctra ssh --tiles web1 web2` abre assim vários servidores lado a lado.

## git · Git

- `gs` status, `gd` alterações, `ga` stage, `gc` commit
- `gcm` deixa a IA sugerir uma mensagem de commit
- `gl` histórico, `gsw` trocar de branch, `gp` push, `gpl` pull
- `lg` abre o Lazygit para todo o resto

## editor · Neovim

`v arquivo` abre o editor. A **barra de espaço** mostra todos os comandos após uma breve espera. Os mais importantes:

- Espaço Espaço: encontrar um arquivo, Espaço `f` `g`: encontrar texto
- Espaço `e`: árvore de arquivos, Espaço `/`: comentar a linha
- `gd`: ir para a definição, `K`: documentação, Espaço `c` `r`: renomear
- Espaço `t` `t`: teste neste ponto, F9: breakpoint, F5: iniciar a depuração
- **Ctrl+\\**: abrir e fechar o terminal
- Espaço `?`: buscar em todos os atalhos
- Espaço `w`: salvar, Espaço `q`: fechar

Suas próprias configurações ficam em `~/.config/noctra/nvim.lua`.

## ai · Agente de IA

`noctra ai setup` configura Claude, OpenAI, Mistral ou um modelo no seu computador (Ollama). Depois disso, `ai` inicia a conversa no projeto.

- Basta escrever o que você precisa: “Descubra por que o teste falha.”
- Cada alteração e cada comando pede confirmação antes. `/auto` deixa o agente trabalhar sozinho, `/undo` desfaz as alterações.
- `/remember texto` guarda uma nota, `/memory` mostra todas.
- `/compact` resume uma conversa longa, `/resume` continua a última.
- Toda conversa é salva: `/sessions` mostra as conversas, `/resume 2` abre, `/rename 2 nome` renomeia, `/delete 2` exclui.

Os arquivos que o agente lê vão para o provedor que você escolheu. Arquivos com segredos são bloqueados.

## look · Aparência e idioma

- `noctra theme` troca o tema com pré-visualização, `noctra lang` o idioma.
- `noctra theme auto` alterna entre claro e escuro com o sistema, `noctra theme contrast-dark` tem contraste especialmente alto.
- `noctra theme new` cria o seu próprio tema e verifica o contraste.
- `noctra motion off` desativa todas as animações, `noctra motion on` ativa de novo.
- `noctra dash` abre o painel com tempo, computador e gato. `noctra gadgets` liga ou desliga cada parte, `noctra gadgets city Recife` escolhe a cidade.
- `noctra focus 25` mede uma sessão de foco, `noctra todo Texto` guarda uma tarefa.
- `noctra agenda add` adiciona o seu calendário, `noctra agenda` o mostra. `noctra notify 30` avisa quando um comando longo termina.
- `noctra status add example.com` monitora um site ou, com `dono/projeto`, uma CI. `noctra gadgets new cafe` cria um gadget próprio.
- `noctra stack` instala linguagens de programação.
- Suas próprias configurações do Zsh ficam em `~/.config/noctra/local.zsh`.
- `noctra sync` leva suas configurações para outros computadores, criptografadas.

## trouble · Quando algo não funciona

- `noctra doctor` verifica tudo e indica a solução, `noctra doctor --fix` corrige na hora.
- Quadrados em vez de símbolos? Escolha a fonte *JetBrainsMono Nerd Font* no seu terminal.
- `noctra install` repara a instalação e não mexe nas suas configurações.
- `noctra restore` recupera um backup, `noctra uninstall` remove o Noctra.
