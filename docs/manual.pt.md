# Manual – Noctra

[Deutsch](manual.de.md) · [English](manual.en.md) · [Français](manual.fr.md) · [Español](manual.es.md) · [Italiano](manual.it.md) · Português · [Türkçe](manual.tr.md)

## Seu primeiro dia

1. Abra o kitty. A tela de boas-vindas mostra os atalhos mais importantes.
2. Digite `noctra` e veja o menu. Ele também tem um breve **guia**.
3. Digite `p` e escolha um projeto. Os recentes ficam no topo, ● significa: já em execução. O tmux abre com as janelas *code*, *shell* e *git*.
4. Saia do projeto com **Ctrl+A**, depois **d**. Tudo continua rodando, `p` leva você de volta.

## Shell

| Entrada | Efeito |
|---|---|
| Tab | completar com busca e pré-visualização |
| → | aceitar a sugestão em cinza |
| ↑ | último comando que começa como o que você digitou |
| Ctrl+R | buscar em todo o histórico |
| Ctrl+T / Alt+C | inserir um arquivo / ir para uma pasta |
| Ctrl+X, Ctrl+E | editar o comando no editor |
| Alt+A | transformar uma descrição em comando (IA) |
| `z nome` | saltar para uma pasta que você visita com frequência |
| `y` | gerenciador de arquivos; ao sair, o shell acompanha a pasta |
| `ll`, `la`, `lt` | lista, com arquivos ocultos, em árvore |
| `b arquivo` / `md arquivo` | mostrar um arquivo em cores / Markdown renderizado |
| `v arquivo` / `btop` | editor / monitor do sistema |
| `mkcd pasta` / `..` / `...` | criar uma pasta e entrar nela / subir um nível / dois |

Atalhos do Git: `g` Git, `gs` status, `ga` stage, `gd` diff, `gds` diff do stage, `gc` commit, `gcm` commit com sugestão da IA,
`gl` histórico, `gp` push, `gpl` pull, `gsw` trocar de branch, `lg` Lazygit. `git dft` mostra um diff por sintaxe.

`noctra` e Tab mostra todos os comandos. Tab também completa temas, idiomas, ambientes e backups.

## kitty

| Teclas | Efeito |
|---|---|
| Ctrl+Shift+T | nova aba na mesma pasta |
| Ctrl+Shift+Enter | dividir a janela |
| Ctrl+Shift+Menos / Ctrl+Shift+\ | dividir uma acima da outra / lado a lado |
| Ctrl+Shift+I ou Alt+I | abrir e fechar o painel lateral de IA |
| Alt+setas | trocar de janela |
| Ctrl+Shift+Z | ampliar a janela e voltar |
| Ctrl+Mais / Ctrl+Menos | tamanho da fonte, Ctrl+0 restaura o padrão |

## tmux

Todo atalho começa com **Ctrl+A**.

| Depois | Efeito |
|---|---|
| `c` / `1`–`9` | nova janela / selecionar uma janela |
| <code>&#124;</code> / `-` | dividir lado a lado / um acima do outro |
| `h` `j` `k` `l` | trocar de painel, em maiúsculas: redimensionar |
| `p` / `g` | projeto / Lazygit em sobreposição |
| `t` | terminal flutuante, abre e oculta, permanece (`noctra float`) |
| `N` | notas do projeto |
| `b` | digitar em todos os painéis ao mesmo tempo |
| `a` | abrir e fechar o painel lateral de IA |
| `i` | painel com gato e tempo |
| `[`, depois `v` e `y` | rolar, selecionar, copiar |
| `r` | recarregar a configuração |

## Espaços de trabalho, terminal flutuante e notas

**Depois de reiniciar o computador**, o tmux está vazio. O Noctra anota a cada minuto onde você estava:

- **Recuperar:** `noctra project` oferece isso como primeira entrada na primeira meia hora. `noctra workspace restore` funciona a qualquer momento, `noctra workspace` mostra os últimos estados e `noctra workspace restore 2` pega um mais antigo.
- **O que volta:** sessões, janelas, disposição e pastas. Neovim, Vim, Helix, Lazygit, Lazydocker, Yazi, btop, htop e k9s iniciam de novo; o resto recebe um shell.
- **O que não é salvo:** o que você digita, o que aparece e os argumentos dos programas. Os arquivos ficam neste computador.
- **Desligar:** `noctra workspace off`. `noctra workspace forget` apaga o que foi lembrado.

**Terminal flutuante:** Ctrl+A, depois `t` o abre sobre a sua janela, e as mesmas teclas o ocultam. O que roda nele continua. Cada sessão tem o seu. `exit` o encerra.

**Notas:** Ctrl+A, depois `N` abre as notas do projeto no seu editor. `noctra note renovar o certificado` adiciona uma linha, `noctra note show` mostra tudo. Fora de projetos há um arquivo comum. Elas ficam em `~/.local/share/noctra/notes`, não no repositório.

## Neovim

A barra de espaço abre uma visão geral de todos os comandos após uma breve espera.

| Teclas | Efeito |
|---|---|
| Espaço, Espaço | encontrar um arquivo |
| Espaço, `f` `g` | encontrar texto no projeto |
| Espaço, `f` `b` / `f` `r` | arquivos abertos / recentes |
| Espaço, `f` `s` / `f` `d` | símbolos do arquivo / erros e avisos |
| Espaço, `e` | árvore de arquivos |
| `gd` / `K` | ir para a definição / documentação |
| Espaço, `c` `a` / `c` `r` / `c` `f` | ação / renomear / formatar |
| Espaço, `c` `d` / `g` `l` | mensagem neste ponto / commits |
| Espaço, `g` `g` / `g` `d` / `g` `h` | Lazygit / mostrar alterações / histórico deste ponto |
| Espaço, `t` `t` / `t` `f` / `t` `a` | teste neste ponto / todos do arquivo / todos do projeto |
| Espaço, `t` `l` / `t` `o` / `t` `s` | repetir o último teste / saída / visão geral |
| F9 ou Espaço, `d` `b` | definir e remover um breakpoint, com condição `d` `B` |
| F5 ou Espaço, `d` `c` | iniciar o programa no depurador, depois continuar |
| Espaço, `t` `d` | iniciar no depurador o teste neste ponto |
| Espaço, `d` `n` / `d` `i` / `d` `o` | próxima linha / entrar na função / sair dela |
| Espaço, `d` `v` / `d` `u` / `d` `x` | valor sob o cursor / abrir e fechar a visualização / parar |
| Espaço, `/` / `x` / `?` | comentar a linha / fechar o buffer / buscar em todos os atalhos |
| Espaço, `w` / `q` | salvar / fechar |
| Ctrl+H / J / K / L | trocar de janela |
| Ctrl+\ | abrir e fechar o terminal; nele, pressione Esc duas vezes para rolar e copiar |

Suas próprias configurações ficam em `~/.config/noctra/nvim.lua`, por exemplo `vim.g.format_on_save = true`.

Os servidores de linguagem se instalam em segundo plano na primeira inicialização. `:Mason` mostra o progresso.
Os servidores para TypeScript, Python, Rust, Go, Java e Dart podem executar código do projeto. Por isso, na primeira
abertura, o editor pergunta se você confia no projeto. `:NoctraTrust` muda a resposta para sim, `:NoctraTrust!` para não.

### Testes e depuração

Funciona com JavaScript e TypeScript (Vitest, Jest), Python (pytest, unittest), Go e Rust. ✓ e ✗ aparecem ao lado do teste, a mensagem na linha
do erro. Quando o programa para, a visualização mostra variáveis, chamadas, breakpoints e a saída. O Noctra baixa o depurador na primeira vez.
Testes e programas só são executados em projetos em que você confia.
F10 e F11 também funcionam: próxima linha e entrar na função. No GNOME Terminal e no Ptyxis, porém, F11 ativa a tela cheia.

## Comandos

| Comando | Finalidade |
|---|---|
| `noctra` | abrir o menu |
| `noctra help` / `noctra help tópico` | listar todos os comandos / guia sobre um tópico, por exemplo `ai` ou `git` |
| `noctra guide` | guia com uma lista de tópicos |
| `noctra project`, `p` | escolher um projeto e abri-lo no tmux |
| `noctra workspace` / `noctra workspace restore` | mostrar / recuperar espaços de trabalho |
| `noctra note` / `noctra note …` | abrir as notas do projeto / adicionar uma linha |
| `noctra run`, `nr` | mostrar e executar as tarefas do projeto: `nr test`, `nr build`, `nr start` |
| `noctra env` / `noctra env set NOME` | variáveis do projeto / guardar um segredo no chaveiro |
| `noctra db` / `noctra db query SQL` | ver os bancos de dados do projeto / perguntar em SQL |
| `noctra new` / `noctra new next shop` | novo projeto a partir de um template |
| `noctra ssh` / `noctra ssh web1` | escolher um servidor / conectar com o Noctra |
| `noctra ssh --tiles web1 web2` / `--run "uptime" web1 web2` / `--look web1` | vários servidores lado a lado / um comando para todos / mostrar o que roda lá |
| `noctra speed` | medir a velocidade da internet |
| `noctra scene` / `noctra scene saver 10` | cenas vivas, também como protetor de tela |
| `noctra backdrop` / `noctra backdrop off` | fundo em movimento atrás do texto |
| `noctra container` | escolher um container em execução e entrar nele com o Noctra |
| `noctra sync` / `noctra sync add .gitconfig` | manter as configurações iguais em outros computadores / adicionar outro arquivo |
| `noctra ai`, `ai` | agente de IA, veja abaixo |
| `noctra ai until "just test"` | a IA trabalha até o comando passar |
| `noctra commit`, `gcm` | deixar a IA sugerir uma mensagem de commit para as alterações no stage |
| `noctra theme` | trocar o tema com pré-visualização ao vivo, ou diretamente: `noctra theme dawn` |
| `noctra theme auto` | claro e escuro com o sistema |
| `noctra theme new` | criar o seu próprio tema, o Noctra verifica o contraste |
| `noctra motion on` / `noctra motion off` | ativar ou desativar as animações |
| `noctra dash` / `noctra cat` | painel ao vivo com todos os gadgets / só o gato, na janela inteira |
| `noctra gadgets` / `noctra gadgets city Recife` | ligar ou desligar gadgets / cidade para o tempo |
| `noctra focus 25` / `noctra focus stop` | temporizador com um aviso no fim |
| `noctra todo Text` / `noctra todo done 1` | anotar uma tarefa / marcar como feita |
| `noctra agenda` / `noctra agenda add` | os compromissos das próximas duas semanas / adicionar um calendário |
| `noctra status` / `noctra status add dono/projeto` | estado dos seus sites e da sua CI / monitorar um site ou um projeto do GitHub |
| `noctra gadgets new cafe` / `noctra gadgets test cafe` | criar um gadget próprio / testá-lo |
| `noctra notify 30` / `noctra notify off` | notificação para comandos com mais de 30 segundos / desativá-la |
| `noctra lang` | trocar o idioma |
| `noctra stack` / `noctra stack rust` | mostrar e adicionar linguagens de programação |
| `noctra keys` | atalhos |
| `noctra doctor` / `noctra doctor --fix` | verificar a instalação / corrigir o que encontrar |
| `noctra bench` | medir o tempo de inicialização do shell |
| `noctra install` | completar ou reparar a instalação, opções com `--help` |
| `noctra update` | baixar e instalar a nova versão |
| `noctra restore` | listar e restaurar backups |
| `noctra uninstall` | remover o Noctra da sua configuração |

## Executar e criar projetos

`noctra run`, ou `nr`, mostra tudo o que o projeto sabe fazer e executa o que você escolher. Com um nome, começa na hora: dependendo do
projeto, `nr test` executa por exemplo `pnpm run test`, `cargo test` ou `php artisan test`. Basta acrescentar outros argumentos: `nr test --watch`.
O Noctra encontra o gerenciador de pacotes certo pelo lockfile. As tarefas de `package.json`, `composer.json`, `justfile` e `Makefile` estão incluídas.
A lista apenas lê arquivos, o código do projeto só é executado quando você escolhe uma tarefa.

`noctra new` cria um projeto com o template oficial do framework, além do Git e da versão da linguagem em `mise.toml`. Se a
linguagem não estiver instalada, o Noctra oferece a instalação. O projeto vai para a sua primeira pasta de projetos, geralmente `~/Projects`. Os templates vêm da internet.
Inicie um projeto Next.js recém-criado com `nr dev`, porque nele `nr start` exige `nr build` antes.

## Segredos e .env

Um projeto costuma precisar de senhas e chaves. Com o Noctra, elas podem ficar no chaveiro do sistema em vez de em um arquivo legível, e `noctra run` as entrega ao programa na hora de iniciar. Um arquivo `.env` continua funcionando, sozinho ou junto com o chaveiro.

| Comando | Finalidade |
|---|---|
| `noctra env` | nomes de todas as variáveis e de onde vêm, nunca os valores |
| `noctra env set NOME` | pede o valor e o salva, os mais longos assim: `noctra env set KEY <key.pem` |
| `noctra env show NOME` / `noctra env remove NOME` | mostrar um valor / excluí-lo |
| `noctra env import` / `noctra env export` | levar `.env` para o chaveiro / gravar `.env` a partir do chaveiro |
| `noctra env file on` / `noctra env file off` | `noctra run` também carrega `.env` / não carrega mais |
| `noctra env run comando` | iniciar qualquer comando com as variáveis |
| `noctra env copy pasta` | copiar de outro projeto, por exemplo depois de mover a pasta |
| `noctra env list` / `noctra env clear` | todos os projetos com variáveis / excluir as deste projeto |

- **Usar .env como antes:** Você não precisa fazer nada. A maioria dos frameworks lê o arquivo sozinha. Para programas que não fazem isso existe `noctra env file on`, também com outro nome: `noctra env file .env.local`.
- **O que prevalece:** primeiro o que já está definido no shell, depois o chaveiro, depois o arquivo.
- **O que conta como projeto:** a pasta com `.git`, sem Git a pasta em que você salvou as variáveis, com tudo o que há nela. Se mais tarde houver outro projeto no mesmo lugar, o Noctra pergunta antes.
- **Importar:** Seu arquivo fica como está. Exclua-o você mesmo quando tudo funcionar sem ele. Valores com `$` são usados literalmente.
- **Limites:** O chaveiro protege os valores no disco e evita que acabem no Git. Um programa que você inicia os vê, e outros programas da sua conta também podem consultar um chaveiro desbloqueado. O Noctra guarda os valores só neste computador, `noctra sync` não os copia.
- **Agente de IA:** Ele não recebe as variáveis, nem por `noctra run`. Para iniciar você mesmo sem elas: `NOCTRA_ENV=0 noctra run`.
- **Onde:** GNOME Keyring ou KWallet no Linux, o chaveiro no Mac, criptografado pelo Windows no WSL. Em um servidor sem chaveiro, use `.env`.

## Bancos de dados

`noctra db` mostra as tabelas e linhas dos bancos de dados de um projeto. Ele só lê.

| Comando | Finalidade |
|---|---|
| `noctra db` / `noctra db shop.sqlite` | abrir a visualização / com um certo banco de dados ou arquivo |
| `noctra db list` | todos os bancos de dados encontrados |
| `noctra db tables` / `noctra db show orders` | as tabelas / as primeiras linhas de uma |
| `noctra db query "select …"` | uma pergunta em SQL, com `--json` ou `--csv` para scripts, `--limit 50` para o número de linhas |
| `noctra db explain "select …"` | como o banco encontra as linhas, sem fazer a pergunta |

Com vários bancos de dados, `--on NOME` escolhe um deles.

- **O que ele encontra:** arquivos SQLite do projeto, endereços como `DATABASE_URL` e as variáveis `DB_…` do Laravel vindas do shell, do chaveiro e de `.env`, e contêineres em execução do projeto com PostgreSQL, MySQL ou MariaDB.
- **Outros contêineres:** O Noctra não os abre sozinho, só pelo nome: `noctra db NOME`.
- **Senhas salvas pelos programas:** `noctra db` não usa `~/.mylogin.cnf`. Se uma linha de `~/.pgpass` começa com `*:`, esse arquivo não vale para outros servidores indicados em um arquivo do projeto. Linhas com um host fixo funcionam enquanto não houver uma linha assim.
- **O que é preciso:** nada para SQLite e para bancos de dados em Docker ou Podman. Para um servidor em outro lugar, `psql` ou `mariadb` (ou `mysql`) precisa estar instalado.
- **Teclas:** as setas movem, Enter mostra a linha inteira, `s` ordena, `/` busca em todas as colunas, `d` mostra a estrutura, `y` copia, `:` pergunta em SQL, `?` mostra todas as teclas, Esc volta.
- **Seguir referências:** `↗` marca as colunas que apontam para outra tabela. `f` salta para a linha correspondente. Em qualquer outra coluna mostra tudo o que está ligado à linha, também as tabelas que se referem a ela, com o número de linhas. Esc volta passo a passo.
- **Plano:** `x` mostra como o banco encontra as linhas. Amarelo significa que um passo percorre todas as linhas.
- **Em arquivo:** `e` salva a visão com busca e ordem como CSV ou JSON, conforme a extensão do nome, até 100.000 linhas. Arquivos existentes não mudam.
- **Histórico:** Ctrl+R mostra perguntas anteriores em SQL. Enter pergunta de novo, → edita, `*` guarda uma para sempre, `x` apaga. Ficam sem criptografia em `~/.local/state/noctra/db`, legíveis só por você. Uma pergunta que começa com um espaço não é salva.
- **Somente leitura:** O Noctra aceita uma pergunta de leitura por vez, em servidores sem `;` nem dentro de um texto, e manda o banco de dados recusar mudanças. Isso protege de enganos. Funções do banco de dados com outros efeitos são executadas mesmo assim, então use para dados importantes uma conta que só possa ler.
- **Limites:** Uma pergunta termina após 15 segundos. A senha vai pelo ambiente, nunca em uma linha de comando. O Noctra não envia uma senha do shell ou do chaveiro para um endereço que só está em `.env`. O SQLite pode colocar seus arquivos auxiliares `-wal` e `-shm` ao lado de um banco de dados.

## Servidores e containers

`noctra ssh web1` conecta como `ssh web1`, mas com o prompt, as cores e os atalhos do Noctra. As opções do ssh continuam funcionando,
por exemplo `noctra ssh -p 2222 eu@web1`. Sem um nome, você escolhe entre os servidores de `~/.ssh/config`.

- **No servidor:** o Noctra não instala nada e não precisa de root. Os arquivos dele ficam em `~/.cache/noctra-lean`, os seus arquivos lá não são alterados.
- **As configurações do servidor** são carregadas primeiro. As dele para tmux e Vim são mantidas, assim como starship, Oh My Zsh e Powerlevel10k. O Noctra substitui qualquer outro prompt, a menos que você defina `NOCTRA_PROMPT=0` lá.
- **`local.zsh` nunca é transferido**, porque pode conter segredos.
- **tmux no servidor:** Ctrl+A também lá. Se você já estiver no tmux em casa, pressione Ctrl+A duas vezes para o interno.
- **Vários lado a lado:** `noctra ssh --tiles web1 web2 web3` os abre em uma janela do tmux. Na lista, Tab marca vários. Ctrl+A, depois `b` digita em todos ao mesmo tempo enquanto a moldura estiver vermelha. Funciona em qualquer janela dividida. Os painéis abertos depois também contam, inclusive a barra lateral de IA.
- **Um comando para todos:** `noctra ssh --run "uptime" web1 web2` o executa ao mesmo tempo e mostra as respostas em ordem. O código é 1 se falhar em um servidor. O ssh não pede senhas aqui, então você precisa de uma chave.
- **O que roda lá:** `noctra ssh --look web1`, ou Ctrl+O na lista, mostra carga, memória e disco, suas sessões do tmux e screen e os contêineres em execução. Enter abre o que você escolher. Você vê os contêineres se o seu usuário puder usar Docker ou Podman lá sem root.
- **Remover:** `noctra ssh --clean web1`
- **Se não funcionar**, por exemplo com um shell restrito, basta usar `ssh` lá.

`noctra container` faz o mesmo para containers em execução do Podman e do Docker. Em containers sem bash e zsh, como o Alpine, o prompt é mais simples.

Para dev containers, informe o Noctra como dotfiles no VS Code. Cada novo dev container passa a iniciar com prompt, cores e atalhos:

```json
"dotfiles.repository": "alfavers/noctra"
```

## Teste de internet

`noctra speed` mede em cerca de 20 segundos o download, o upload e a rapidez de uma resposta.

- **A nota** de A+ a F mostra quanto mais demoram as respostas enquanto a linha está cheia. Uma nota ruim explica por que chamadas de vídeo travam mesmo com uma linha rápida. SQM ou QoS no roteador costuma ajudar.
- **Resultados anteriores:** `noctra speed history` os mostra, `noctra speed history clear` os apaga. Para scripts existe `--json`.
- **Do outro lado** está o serviço público de medição da Cloudflare. Ele vê o seu endereço IP como qualquer site. O Noctra só mede quando você inicia o comando, e os resultados ficam no seu computador.
- **Quantidade de dados:** quanto mais rápida a linha, mais. 500 Mbit/s precisam de cerca de 250 MB por direção, e nunca passa de 4 GB por direção. Não use com um plano móvel pequeno.
- **Não com muita frequência:** a Cloudflare limita quanto um endereço pode pedir. Depois de testes grandes pode ser preciso esperar até uma hora; o Noctra diz quanto.
- **Limites:** um proxy não é usado, e outros downloads ao mesmo tempo distorcem o resultado.

## Cenas e protetor de tela

`noctra scene` preenche a janela com um pequeno mundo que responde ao mouse:

| Cena | Mouse | Clique |
|---|---|---|
| `pond` lago de carpas | faz ondas | comida, e as carpas vêm |
| `space` voo estelar | dirige | salto |
| `fire` fogueira | é o vento | faíscas |
| `fireworks` fogos de artifício | – | envia um foguete até lá |
| `aurora` aurora boreal | os vaga-lumes o seguem | estrela cadente |
| `code` chuva de código | afasta os caracteres | envia um anel |

- **Teclas:** ← e → trocam a cena, 1 a 6 escolhem diretamente, Espaço clica em um lugar ao acaso, `q` sai.
- **Protetor de tela:** `noctra scene saver 10` inicia uma cena ao acaso após 10 minutos sem teclas, `noctra scene saver off` o desliga. No início está desligado. Qualquer tecla e qualquer movimento do mouse o encerra. Os programas continuam por trás. Um bloqueio seu no tmux ou um `TMOUT` seu no zsh permanece, e então ele não inicia ali.
- **Sem bloqueio:** ele não pede senha. Para bloquear, use o seu sistema.
- **Onde começa:** sempre no tmux; fora dele, só quando o shell espera um comando. Fora do tmux, um novo ajuste vale em janelas novas.
- **As cores** vêm do seu tema. Sem animações (`noctra motion off`) há uma imagem parada. Na bateria e por SSH há menos imagens por segundo.

## Fundo em movimento

`noctra backdrop` coloca uma imagem em movimento atrás do texto, nas cores do seu tema: `aurora` aurora boreal, `space` nuvens de estrelas, `pond` água, `snow` neve, `embers` brasas.

- **Ajustar:** `noctra backdrop` abre uma seleção e a janela a mostra na hora. `noctra backdrop space soft` faz isso diretamente, as intensidades são `soft`, `normal` e `strong`. `noctra backdrop off` desliga. No início está desligado.
- **Onde funciona:** no kitty a partir da 0.49 e no Ghostty, também com tmux e Neovim. O Ghostty lê o ajuste de novo com Ctrl+Shift+, e no Mac com Cmd+Shift+,. Outros terminais como Ptyxis ou GNOME Terminal não conseguem, para eles existe `noctra scene`.
- **Carga:** quem desenha é a placa de vídeo. No kitty a imagem só se move enquanto você trabalha na janela ou um programa escreve algo nela, depois fica parada e não custa nada. Na bateria reduz a autonomia, aí é melhor `off`.
- **Legibilidade:** o brilho tem um limite fixo, texto, barras e seleção ficam como estão. Comentários pálidos são mais fáceis de ler com `soft` e mais difíceis com `strong`. Com `noctra motion off` é uma imagem parada.

## Vários computadores

`noctra sync` mantém iguais em todos os computadores o tema, o idioma, o nome, as linguagens de programação, o modelo de IA, `local.zsh` e as configurações do yazi e do btop.

1. **Primeiro computador:** `noctra sync`. Se você estiver conectado ao GitHub com `gh`, o Noctra cria lá o repositório privado `noctra-sync`. Caso contrário: `noctra sync setup` com o endereço de um repositório Git vazio.
2. **Chave:** `noctra sync key` a mostra. Guarde-a no seu gerenciador de senhas. Sem ela ninguém consegue ler os dados, nem mesmo você.
3. **Outro computador:** também lá `noctra sync`, depois cole a chave.

Depois disso, basta `noctra sync` em cada computador sempre que você tiver alterado algo.

- **Criptografado:** o `age` criptografa tudo no seu computador. O repositório contém apenas um arquivo ilegível.
- **Mais arquivos:** `noctra sync add ~/.gitconfig` adiciona arquivos ou pastas da sua pasta pessoal, `noctra sync remove` os retira.
- **Nunca são incluídas** as chaves de IA e a memória da IA. O Noctra deixa de fora arquivos típicos com chaves privadas e senhas, mesmo em pastas que você adicionou. Ele não reconhece senhas em outros arquivos.
- **Alterado em dois computadores:** o Noctra mostra a diferença e pergunta. Você encontra tudo o que foi sobrescrito com `noctra restore`.
- **Excluir:** se você excluir um arquivo sincronizado ou um tema, o próximo `noctra sync` pergunta se ele também deve sumir dos outros computadores. Com não, ele volta. Se outro computador o alterou nesse meio-tempo, ele fica. O que foi excluído lá está em `noctra restore`. Todos os computadores precisam do Noctra 1.28. Se algo só falta porque um disco não está conectado, pare com Ctrl+C. O `noctra sync remove` tira uma entrada por completo da sincronização, e os arquivos ficam em cada computador.
- **Encerrar:** `noctra sync off`

## Seu próprio tema

`noctra theme new` abre um assistente. Você escolhe fundo e destaque, e o Noctra encontra as outras cores. Uma imagem mostra prompt, código e diff enquanto você muda, e ao lado de cada cor está o contraste.

- **Legível:** O texto precisa de um contraste de 7:1 no fundo, as outras cores de 4,5:1. ✗ marca o que é difícil de ler, `f` repara com a menor mudança possível. **Contraste: alto** pede 7:1 (WCAG AAA) em todas as cores, 4,5:1 em seleções e palavras destacadas.
- **Teclas:** ←→ muda, `+` `-` para a claridade, `<` `>` para a intensidade, Enter aceita uma cor como `#7fb0ff`, `z` sorteia, `u` desfaz, `s` salva.
- **De outro terminal:** `noctra theme import Dracula.conf` lê temas do kitty, Ghostty e Windows Terminal (JSON).
- **Sem perguntas:** `noctra theme new mar --background '#0a1a20' --accent '#ff9966'`, também com `--light`, `--soft`, `--strong` ou `--contrast`.
- **Verificar:** `noctra theme check mar` lista o contraste de todas as cores, `--fix` repara. Também existem `noctra theme edit mar` e `noctra theme remove mar`.
- **Compartilhar:** Um tema é o arquivo `~/.config/noctra/themes/mar.theme`. Ele só contém cores, nada nele é executado. O `noctra sync` leva o tema para os outros computadores. Se você remover um tema, a próxima sincronização pergunta se ele também deve sumir de lá.

## Claro, escuro e alto contraste

`noctra theme auto` alterna o tema entre claro e escuro com o sistema. Se o seu tema atual é escuro, ele continua sendo o do modo escuro; se é claro, o do modo claro.
Para escolher os dois de uma vez: `noctra theme auto dawn velvet`. Um tema fixo como `noctra theme night` encerra a alternância.

- **Alto contraste:** `contrast-dark` e `contrast-light`. Toda cor de texto atinge pelo menos 7:1 (WCAG AAA) sobre o fundo e em linhas alteradas. Palavras destacadas e seleções têm pelo menos 4,5:1.
- **Contraste ativado no sistema:** com `auto`, o Noctra passa então a usar sozinho os temas de contraste.
- **Janelas abertas:** tmux, Neovim e kitty mudam na hora, shells abertos no próximo prompt.
- **Como funciona:** Linux e macOS avisam da mudança por meio de um pequeno serviço que o `auto` configura. No WSL e sem um serviço, o Noctra verifica sempre que um shell é aberto.

## Linguagens de programação

`noctra stack` mostra e adiciona ambientes. Para usar outra versão em um projeto, execute lá `mise use node@24`.
A versão é registrada em `mise.toml` e fica ativa quando você entra na pasta.

| Ambiente | Contém |
|---|---|
| `node`, `deno` | JavaScript e TypeScript, com pnpm e Bun ou com Deno |
| `python`, `ruby`, `php` | Python, Ruby, PHP com Composer |
| `go`, `rust`, `zig`, `cpp` | Go, Rust, Zig, CMake e Ninja para C e C++. O compilador C vem do sistema |
| `java`, `kotlin`, `dotnet`, `swift` | Java, Kotlin com Gradle, .NET com C#, Swift |
| `flutter` | Flutter e Dart |
| `infra`, `cloud` | OpenTofu e Helm, kubectl, k9s e lazydocker |

O próprio Neovim configura os servidores de linguagem e as cores de sintaxe para eles. Ele encontra frameworks em `package.json`: Vue, Nuxt, Svelte, Astro,
Angular, Tailwind CSS, Prisma, GraphQL e Biome. O servidor de linguagem deles chega com o primeiro projeto em que você confiar. React, Next.js, Django,
Laravel, Rails e Spring usam o servidor da respectiva linguagem. Espaço, depois `cf` formata com o Prettier do projeto, ou então com Biome, Ruff ou o servidor de linguagem.

## Animações

Em todos os terminais: uma luz sobre o logo em uma nova aba e no menu, movimento no Neovim e no indicador da IA. Só o kitty tem o rastro do cursor.
`noctra motion off` desativa tudo, `noctra motion on` ativa de novo.
Se você não escolher nada, vale a configuração do seu sistema para movimento reduzido. Janelas abertas do Neovim acompanham na hora.

## Gadgets

`noctra dash` ou Ctrl+A e depois `i` abre o painel: relógio, tempo, processador, memória, rede, placa de vídeo, bateria, armazenamento, foco, tarefas, música, seus commits, calendário, programas ativos, contêineres, relógio mundial e GitHub. Pequenos valores também aparecem no topo do tmux e abaixo da saudação.

Ali vive um gato. Ele corre quando o processador tem muito a fazer, dança com a música, trabalha com você durante o foco, dorme à noite, fica cansado com a bateria vazia e pula depois de um commit. Atrás dele você vê o tempo real da sua cidade com chuva, neve, neblina ou trovoada, e sem cidade a estação do ano.

- **Ligar e desligar:** `noctra gadgets` mostra todos, no painel pressione `e`. Direto: `noctra gadgets off cat media`, `noctra gadgets bar off` para o tmux, `noctra gadgets welcome off` para a saudação e `noctra gadgets off` para tudo.
- **Fina ou econômica:** `noctra gadgets quality high` desenha o gato e o céu com o dobro da resolução e mais fluidez, `eco` com pontos maiores e menos processamento. `auto` usa a fina, e a econômica na bateria e por SSH. No painel, a tecla `h` alterna.
- **Tempo:** só depois de `noctra gadgets city Recife`. O Open-Meteo.com recebe então o nome para a pesquisa e depois só a posição, arredondada para cerca de um quilômetro. `noctra gadgets city off` a apaga, `noctra gadgets unit f` mostra Fahrenheit. Dados: Open-Meteo.com, CC BY 4.0.
- **Compromissos:** `noctra agenda add` pede um arquivo de calendário, uma pasta com esses arquivos ou o endereço privado de um calendário (iCal, `https://…`), como Google, Outlook, iCloud e Nextcloud oferecem. O Noctra o lê a cada 15 minutos e nunca altera nada nele. O endereço é como uma senha: fica em `~/.config/noctra/calendars.txt`, só você pode ler esse arquivo, e `noctra sync` o deixa de fora. O tmux mostra apenas a hora do próximo compromisso, nunca o título.
- **GitHub:** desligado no início. `noctra gadgets on github` mostra os pull requests abertos pelo seu login do `gh`.
- **Estado:** `noctra status add example.com` monitora um site, `noctra status add dono/projeto` a CI de um projeto do GitHub com o seu `gh` conectado, mesmo que a CI rode em outro lugar e só informe o GitHub. O Noctra pergunta a cada 5 minutos enquanto o tmux com a sua barra ou o painel estiver aberto. Se algo falha, ele olha uma segunda vez antes de enviar uma notificação e avisa de novo quando volta a funcionar. O cartão também avisa 14 dias antes de um certificado vencer. `noctra status` termina com o código 1 se algo falha e com 3 se não conseguiu saber, prático em scripts. Os endereços ficam em `~/.config/noctra/status.txt` neste computador.
- **Relógio mundial:** `noctra gadgets world America/New_York Asia/Tokyo`.
- Todos os outros valores ficam no seu computador. Alguns não existem em todo lugar: música só no Linux, a temperatura do processador não no macOS.
- Os gadgets precisam de `python3`. Com `noctra motion off` a imagem fica parada.

## Seus próprios gadgets

`noctra gadgets new cafe` cria um pequeno programa em `~/.config/noctra/gadgets`, `noctra gadgets test cafe` o executa e mostra o cartão e todos os erros. A linguagem é livre.

- O que ele escreve vira o cartão. A primeira linha também é o texto curto para o tmux e a saudação. Um tab leva o resto de uma linha para a direita.
- `:green Texto` dá cor a uma linha (red, orange, yellow, green, cyan, blue, purple, pink, muted), `:bar 70` desenha uma barra em porcentagem, `:graph 1 4 2 8` uma curva.
- Comentários no início do arquivo decidem como ele aparece: `noctra-title`, `noctra-icon`, `noctra-every` (`30s`, `5m`, `1h`), `noctra-bar: on` para o tmux e `noctra-greeting: on` para a saudação.
- Um programa assim roda com as suas permissões, então adicione só o que você conhece. O Noctra inicia apenas programas que pertencem a você e que mais ninguém pode alterar, e os encerra após 20 segundos. `noctra sync` não os copia.
- Sem texto não há cartão. `noctra gadgets off cafe` o desativa, e um painel aberto encontra um gadget novo depois de reiniciado.

## Notificações

Se um comando demorou mais de 20 segundos e a janela dele não está à vista, uma notificação diz que ele terminou ou falhou. `noctra notify 60` muda o tempo, `noctra notify off` desativa, `noctra notify test` envia uma de teste.

- Ela cita só o programa, por exemplo `just test`, nunca opções, nomes de arquivos ou o que vem depois.
- Editores, `ssh`, `less` e outros programas em que você trabalha ficam em silêncio, assim como tudo o que você encerra com Ctrl+C. Para acrescentar mais: `NOCTRA_QUIET=(name)` em `~/.config/noctra/local.zsh`.
- Por SSH, o seu próprio terminal a mostra: kitty, Foot, iTerm2, Ghostty e WezTerm conseguem fazer isso.
- Se um terminal não revela se a janela dele está na frente, a notificação sempre chega. No Mac, o Noctra verifica então qual programa está na frente.

## Terminais

O Noctra configura cada um destes terminais que encontrar durante `noctra install`. Instalou um depois? `noctra install --config-only`.

| Terminal | Depois da instalação |
|---|---|
| kitty | nada a fazer |
| iTerm2 | a instalação oferece o **Noctra** como padrão, mais tarde `noctra doctor --fix` faz isso. Depois reinicie o iTerm2. Seus perfis ficam como estão |
| Ghostty | as abas abertas seguem o tema no próximo prompt, exceto dentro do tmux ou com cores próprias. Caso contrário, recarregue a configuração: Ctrl+Shift+, no Linux, Cmd+Shift+, no macOS |
| WezTerm, Alacritty | nada a fazer, trocas de tema têm efeito imediato |
| GNOME Terminal | a instalação oferece definir o **Noctra** como padrão, mais tarde `noctra doctor --fix` faz isso. Trocas de tema têm efeito imediato |
| Ptyxis (Fedora), não como Flatpak | como o GNOME Terminal, e o Noctra também altera a fonte. No Ptyxis ela vale para todos os perfis |
| Foot, Terminator | nada a fazer, novas janelas usam o Noctra. Se você já tinha configurado o Terminator, clique com o botão direito e escolha **Noctra** em Perfis |
| Konsole, Tilix, COSMIC Terminal | execute `noctra doctor --fix` nesse terminal, depois abra uma nova aba. O Konsole só mostra um novo tema após ser reiniciado |
| Xfce Terminal 1.1 ou mais recente | como o Konsole. Ele não tem perfis, por isso o Noctra altera as próprias configurações e as restaura na desinstalação |
| Terminal do macOS | como o iTerm2, mas sem reiniciar, se você executar a instalação neste terminal. A partir do macOS 26, as versões anteriores não mostram todas as cores. O Terminal guarda as cores de um perfil carregado. Se você mudar um tema próprio, o Noctra oferece carregá-lo de novo. À mão: primeiro apague o perfil nos ajustes, depois abra o arquivo, senão surge um segundo perfil com um 1 no nome. As janelas abertas passam para o perfil padrão |
| Windows Terminal | reinicie-o e abra **Noctra (Ubuntu)** na lista de perfis, veja abaixo |

Se você já tem sua própria configuração do WezTerm, ou sua própria seção `[general]` no Alacritty, a instalação mostra a linha que você
precisa adicionar. Converta antes um `alacritty.yml` antigo com `alacritty migrate`. Nestes terminais, Ctrl+Shift+I abre a IA como painel lateral, em janelas estreitas com menos de 110 colunas, na janela inteira.
O Foot aceita os dois; nos outros terminais do Linux e no Windows Terminal use Alt+I, no Terminal do macOS `noctra ai side`. Fora do tmux, o Noctra abre para isso uma sessão do tmux, que termina com o shell.
Em um Mac, iTerm2, Ghostty, WezTerm, kitty e o Terminal foram testados no macOS 27 com Apple Silicon.

### Windows Terminal com WSL 2

O Noctra roda dentro do WSL. Se você ainda não o tem, abra o PowerShell como administrador, execute `wsl --install -d Ubuntu` e reinicie o Windows.
Depois, no PowerShell, sem direitos de administrador:

```powershell
irm https://raw.githubusercontent.com/alfavers/noctra/main/install.ps1 -OutFile install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

A primeira linha apenas baixa o script, para que você possa lê-lo antes. `Bypass` vale somente para esta chamada. Se você já está dentro do WSL, a instalação normal lá é suficiente.

- **Fonte:** se ela não aparecer após reiniciar o Windows Terminal, saia do Windows e entre de novo.
- **Painel lateral de IA:** Alt+I, no tmux também Ctrl+A, depois a.
- **Área de transferência:** `y` no Neovim copia para o Windows, Ctrl+Shift+V cola do Windows.
- **Chaves de API:** o Windows as criptografa para o seu usuário do Windows. Elas ficam em `~/.config/noctra/keys`.
- **Modo automático:** no WSL os comandos continuam pedindo confirmação, a sandbox ainda não está liberada lá.

Este caminho ainda não foi testado em um computador Windows real.

## IA

`noctra ai setup` configura o provedor, `noctra ai` inicia a conversa, `noctra ai "pergunta"` executa uma única tarefa.
As respostas aparecem parágrafo por parágrafo, à medida que são escritas. Ctrl+C interrompe o agente. `noctra ai forget` exclui as chaves armazenadas.

**Ollama:** `noctra ai setup ollama` usa um modelo no seu próprio computador, sem chave e sem custos. Seu código e suas perguntas ficam
lá. Instale o Ollama a partir de ollama.com e carregue um modelo que saiba usar ferramentas, por exemplo `ollama pull qwen3:8b`. A configuração
só oferece modelos adequados e nenhum que o Ollama execute na nuvem dele. Modelos pequenos cometem mais erros do que os grandes
dos provedores, então verifique bem as alterações deles. Sem placa de vídeo, uma resposta pode levar minutos. O Noctra usa um contexto de
32.768 tokens, `OLLAMA_CONTEXT_LENGTH=65536` permite conversas mais longas e precisa de mais memória. O agente precisa de um modelo com pelo menos 8.192.
`OLLAMA_HOST` indica outro endereço. Se for outro computador, ele precisa de https, e seu código vai para lá.

**Painel lateral:** Ctrl+Shift+I ou Alt+I abre e fecha o painel, no tmux também Ctrl+A e depois a. `noctra ai side`
faz o mesmo. O agente continua trabalhando com o painel fechado, só `/exit` o encerra. Cada projeto tem sua própria conversa.

| Na conversa | Efeito |
|---|---|
| `/auto` | ativar e desativar o modo automático |
| `/until comando` | trabalhar até este comando passar; `/until off` encerra |
| `/undo` | desfazer as alterações de arquivos da última tarefa |
| `/compact` | resumir a conversa; você pode acrescentar o que importa |
| `/sessions` | mostrar todas as conversas deste projeto com número, data e modelo |
| `/resume [n.º]` | continuar a última conversa ou a escolhida, o provedor e o modelo precisam ser os mesmos |
| `/rename [n.º] nome` | renomear esta conversa ou a escolhida |
| `/delete n.º` | excluir uma conversa definitivamente, após confirmação |
| `/memory` | mostrar as notas |
| `/remember texto` | memorizar para este projeto, com `user:` na frente para todos os projetos |
| `/forget 2` | remover a nota 2 |
| `/new`, `/help`, `/exit` | nova conversa, ajuda, sair |

**Modo automático:** o agente salva as alterações sem perguntar. Os comandos rodam em uma sandbox sem rede, sobre uma visão copiada do
projeto, e depois os arquivos alterados são aplicados. `/undo` também os desfaz. Você ainda é consultado

- para arquivos que iniciam programas sozinhos, por exemplo `mise.toml`, hooks do Git ou dotfiles,
- para mais de 2000 arquivos alterados ou 100 MB de uma vez,
- se um comando falhar na sandbox ou precisar de mais, por exemplo `npm install` ou `git commit`. Nesse caso, nada dele é
  aplicado, e você decide se ele pode rodar normalmente.

A sandbox precisa de Linux e Bubblewrap 0.11 ou mais recente. Sem ela, também no macOS, cada comando pede confirmação. O código que o agente escreveu
roda com as suas permissões assim que você ou um dos seus programas o inicia, por exemplo um editor ou um serviço que
monitora arquivos. Veja antes as alterações com `gd`.

**Memória:** o agente sugere o que gostaria de memorizar e só salva com a sua autorização. As notas são
arquivos legíveis em `~/.config/noctra/memory`. Senhas e chaves não devem ficar lá.

**Conversas longas** são resumidas automaticamente. Após cada resposta, você vê o quanto o contexto está cheio. Todas as conversas
são armazenadas sem criptografia em `~/.local/state/noctra/ai`.

### Trabalhar até funcionar de verdade

`noctra ai until "just test"` faz a IA trabalhar em rodadas: alterar, verificar, melhorar. Você pode acrescentar uma tarefa: `noctra ai until "just test" "Adicione uma busca"`. Em uma conversa, `/until just test` faz o mesmo e passa a valer para cada pedido.

- **O Noctra verifica por conta própria:** quem inicia o comando é o Noctra, não a IA. Só o resultado dele encerra o trabalho, não o que a IA diz.
- **Limites:** termina após 8 rodadas, ou quando a IA não altera mais nada. `/undo` desfaz de uma vez as alterações de todas as rodadas.
- **Consentimento:** as alterações perguntam como sempre, com `a` você permite todas. A verificação roda no sandbox, porque a IA pode ter escrito o que começa ali. Se não passar, ou se não houver sandbox, o Noctra pergunta uma vez se este comando pode rodar normalmente.
- **Testes alterados:** se a IA também alterou testes, isso aparece no fim. Olhe para eles, pois um teste também passa quando é enfraquecido.
- **Custo:** cada rodada é um novo pedido ao seu provedor.

Mesmo sem `/until`, cada pedido com alterações termina com o último comando que passou depois, ou com o aviso de que as alterações não foram verificadas. Arquivos que um comando permitido normalmente altera ou apaga não são contados.

## Personalizar

| O quê | Onde |
|---|---|
| Aliases, variáveis, suas próprias funções | `~/.config/noctra/local.zsh` |
| Mais pastas de projetos | `projects=/home/eu/Projects:/srv/code` em `~/.config/noctra/settings.conf` |
| kitty, tmux, Git | no respectivo arquivo, abaixo do bloco do Noctra |
| yazi | `~/.config/noctra/yazi/yazi.toml`; os plugins do `ya pkg` são mantidos |
| Desativar a tela de boas-vindas | `export NOCTRA_WELCOME=0` em `~/.zshenv` |

Suas próprias configurações do Neovim, yazi, btop e Lazygit têm prioridade sobre as do Noctra.

## Se algo travar

| Problema | Solução |
|---|---|
| Erro pouco claro | `noctra doctor` indica a causa e o comando |
| Os símbolos aparecem como quadrados | escolher a fonte *JetBrainsMono Nerd Font* no terminal; no kitty ela já está definida |
| Recuperar um arquivo antigo | `noctra restore` |
| O shell inicia devagar | `noctra bench`, depois verificar `local.zsh` |
