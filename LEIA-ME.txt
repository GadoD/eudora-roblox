EUDORA NO ROBLOX - v6.7 (portal do chefao abre de verdade)
==============================

O QUE MUDOU NA V6.7
--------------------------------------------
- PORTAL NO FIM DO CAMINHO ABRE: antes o portao do chefao era so
  decoracao - matar o chefao resetava o mundo na hora, os monstros
  respawnavam e o portal do outro lado nunca abria. Agora, ao
  derrotar o chefao: a barreira de pedra do portao some, o portal
  acende girando na cor do proximo mundo (luz + particulas), a
  placa troca pra "-> proximo mundo (aberto!)", aparece o aviso
  "PORTAL ABERTO! Entre no portal no fim do caminho" e o objetivo
  no topo aponta pro portal. Chegar perto dele teleporta DIRETO
  pro inicio do proximo mundo (nao precisa voltar pra vila - mas
  o portal da vila continua funcionando igual). No ultimo mundo
  (Cemiterio Antigo) o portal leva de volta pra Vila do Paulo.
- RESPAWN PAUSADO: enquanto o portal esta aberto os monstros NAO
  respawnam (os que sobraram no caminho somem). O mundo so volta
  a spawnar depois de 90 segundos ou quando todo mundo sai dele,
  pra farmar de novo.
- PORTAL FECHADO AVISA: antes de derrotar o chefao, a placa diz
  "Derrote o chefao para abrir o portal!" e chegar perto do
  portao mostra o aviso com o nome do chefao.
- DESBLOQUEIO SALVA NA HORA: o proximo mundo desbloqueado agora
  salva no DataStore imediatamente ao matar o chefao (antes so
  salvava a cada 2,5 minutos ou ao sair). Quem ja tinha
  desbloqueado o proximo mundo em outra sessao ja encontra o
  portal do fim aberto ao entrar no mundo.
- Vale pra todo mundo que estiver no mundo quando o chefao morre,
  nao so pra quem deu o ultimo golpe.

O QUE MUDOU NA V6.6
--------------------------------------------
- OBJETIVO COMPACTO: o banner enorme no meio da tela virou uma
  barrinha fina no topo (maximo ~55% da largura, 1 linha,
  semitransparente): seta + texto curto, ex.: "Monstros: 3/8 ->
  mini-chefe (25 studs)" e "CHEFÃO no fim do caminho! (40 studs)".
  A linha da bussola (Norte/Sul/Oeste/Leste) so aparece na vila,
  bem pequena embaixo da barrinha. Nada tampa mais o meio da tela.
- CERCAS BAIXAS E AFASTADAS NOS MUNDOS: a parede alta da v6.5
  ficou claustrofobica, entao virou cerca tematica baixa
  (~5,5 studs) bem mais longe do caminho (area livre de 64 de
  largura, quase o triplo de antes): da pra ver o ceu e o cenario
  por cima. Temas mantidos: gelo, basalto com lava, pedra roxa,
  cerca viva, arenito, cristal translucido e grade de ferro no
  cemiterio, com pilares baixos espacados. Acima da cerca, so na
  borda afastada, tem colisao invisivel ate ~12 studs pra ninguem
  pular ou cair pra fora do mapa.
- ILUMINACAO SEM ESTOURAR: fim de tarde dourado (16h45), brilho e
  exposicao bem menores, sombras azuladas, bloom fraco e correcao
  de cor com um pouco mais de contraste/saturacao. Neve, gelo e
  areia ficaram menos brancos. Nevoa mais perto esconde o mapa
  vazio ao longe, e o chao em volta da vila e das ilhas encolheu
  (menos mapa sobrando em volta).


O QUE MUDOU NA V6.5
--------------------------------------------
- PAREDES NOS 7 MUNDOS: cada caminho agora e fechado dos dois
  lados, atras do portao do chefao e atras do portal de voltar,
  com parede alta (nao da pra pular por cima) no tema de cada
  mundo: Gelo = blocos de gelo com cristais; Vulcao = basalto
  escuro com faixa de lava brilhante e chamas nos pilares;
  Sombria = pedra escura com cristais roxos; Floresta = cerca
  viva de folhas com troncos e copas; Deserto = blocos de
  arenito das ruinas com tochas; Cristal = parede de cristal
  azul translucida; Cemiterio = muro de pedra com grade de
  ferro em cima e tumulos nos pilares. Ninguem cai mais pra
  fora do mapa andando pelo caminho. A vila ja tinha muralha
  em volta e protecao contra queda (volta pra fonte), entao
  la nao mudou nada.

O QUE MUDOU NA V6.4
--------------------------------------------
- ROLETA DA FORJA (K) CONSERTADA: a roda estava vazia, so com um
  pedaco creme escrito "Ance" no meio. Os 8 segmentos estavam
  empilhados no mesmo lugar. Agora a roda aparece cheia, com as
  8 fatias nas cores das raridades (Comum cinza, Incomum verde,
  Raro azul, Epico roxo, Mitico rosa, Lendario dourado, Galactico
  ciano, Ancestral branco-dourado), nome abreviado em cada fatia
  (Com, Inc, Rar, Epi, Mit, Len, Gal, Anc) e o ponteiro vermelho
  no topo. Ao girar, a roda para com a fatia da raridade ganha
  embaixo do ponteiro. A trava de giro da v6.3 continua: clicar
  varias vezes nao empilha giros.


O QUE MUDOU NA V6.3
--------------------------------------------
- BOTAO "EQUIPAR MELHORES" (1 clique, sem ler nada):
  * Inventario (I): botao verde no topo equipa o melhor item de
    cada espaco (arma, armadura, anel, botas, reliquia) e avisa o
    ganho, ex.: "Equipou 2 itens melhores (+5 dano +2 defesa)".
  * Forja (K): "EQUIPAR MELHORES PECAS" equipa a peca mais forte
    de cada espaco.
  * Pets (P): "EQUIPAR MELHORES PETS" equipa os 3 pets mais fortes.
- PROGRESSO DO MUNDO NA TELA: dentro de um mundo, o objetivo agora
  mostra "Monstros: 3/8 -> mini-chefe" com a seta apontando pro
  monstro vivo mais perto; depois "Derrote o mini-chefe!" e
  "CHEFÃO no fim do caminho!", com seta e distancia ate eles.
  A cada monstro morto aparece "Monstros: X/8 - faltam Y".
  Pra passar de mundo: mate 8 monstros, depois o mini-chefe, depois
  o chefao no fim do caminho; o proximo mundo desbloqueia no portal
  da vila (vale pra todo mundo que estiver no mundo, nao so pra quem
  deu o ultimo golpe).
- ANTI-TRAVAMENTO: se o mini-chefe/chefao for empurrado pra fora do
  caminho ou cair da ilha, ele volta sozinho (a fase nao fica presa)
  e monstro perdido teleporta de volta pra casa.
- ROLETA TRAVADA DURANTE O GIRO: clicar varias vezes em GIRAR nao
  empilha mais giros nem abre instantaneo. O botao desabilita
  ("GIRANDO..."), a roda gira ~3 segundos desacelerando e so entao
  revela a peca; o servidor tambem tem cooldown de giro.

O QUE MUDOU NA V6.2 (ver o que esta equipado)
---------------------------------------------
- INVENTARIO (I) NOVO: no topo tem a area verde "EQUIPADO AGORA"
  com 1 cartao pra cada espaco (Arma, Armadura, Anel, Botas,
  Reliquia): icone, nome, raridade e bonus do item equipado, ou
  "vazio". Clicar num cartao desequipa. Logo acima, a linha
  "Bonus total equipado" soma tudo (+dano +defesa +HP +mana
  +velocidade).
- SELO EM CADA ITEM da mochila: verde "EQUIPADO" (cartao verde,
  clique pra desequipar) ou dourado "EQUIPAR" (clique pra equipar).
  Pocao tem selo azul "USAR". Embaixo de cada equipamento aparece a
  comparacao com o equipado do mesmo espaco ("vs equipado: +3 dano
  -1 defesa"), verde se for melhor no total, vermelho se for pior.
- 1 ITEM POR ESPACO: equipar uma arma nova desequipa a antiga
  sozinho (antes dava pra equipar duas do mesmo espaco).
- PETS (P): area "PETS EQUIPADOS (x/3)" com os 3 espacos no topo
  (clique pra desequipar) e selo EQUIPADO/EQUIPAR em cada pet.
- FORJA (K): pecas equipadas com selo verde EQUIPADA, total de
  dano das pecas no titulo, comparacao "vs equipada: +5 dano" em
  cada peca da lista, e clicar na peca equipada desequipa.
  (Correcao: antes o selo da peca equipada nunca aparecia na lista.)
- Tudo atualiza NA HORA ao equipar/desequipar, sem fechar o painel.

O QUE MUDOU NA V6.1 (correcao do teste da v6)
---------------------------------------------
- INTERFACE CONSERTADA: Forja (K), Pets (P) e Arvore (T) abriam so
  com um quadrado preto. Causa: a area de rolagem dos paineis tinha
  largura ZERO, entao todas as linhas colapsavam. Agora os paineis
  abrem cheios: titulo, botao X, linhas com icone, nome e descricao.
- ICONES DESENHADOS: espada, machado, cajado, violao, escudo,
  armadura, anel, botas, pocoes, ovo, pet e caixa desenhados na
  propria interface (sem imagem externa), na cor da raridade.
  Aparecem no inventario (I), na loja (B), na abertura de caixa
  (item grande no meio da tela), na Forja, nos Pets e na Arvore.
- HEROIS (C): cada cartao mostra o PERSONAGEM desenhado (cabeca,
  tronco nas cores dele, capa/cachecol/bandana/tiara e a arma),
  alem de nome, classe, HP/mana/dano e nivel de desbloqueio.
- ROLETA DE VERDADE NA FORJA (K): roda circular com 8 segmentos
  nas cores das raridades (Comum ate Ancestral), ponteiro vermelho
  no topo e botao GIRAR A ROLETA. A roda gira desacelerando e para
  no segmento da raridade da peca ganha.
- OBJETIVO SEMPRE NA TELA: painel no topo com o que fazer, onde, a
  distancia em studs e uma SETA que aponta pro alvo (campo de
  goblins ao norte, portal do seu mundo ao sul, chefao no fim do
  caminho). Linha de dicas: norte goblins, sul portais, oeste
  treino, leste Cantinho de XP.
- ENTRAR NOS MUNDOS FICOU FACIL: e so CHEGAR PERTO do portal
  brilhante ao sul da vila que entra (nao precisa acertar o meio).
  Mundo 1 (Ilha do Gelo) e aberto desde o comeco. Mundo trancado
  avisa qual chefao derrotar pra desbloquear. Placas dos portais
  agora mostram o numero do mundo.
- CANTINHO DE XP (leste da vila, placa roxa): orbes roxas de XP
  INFINITAS - pegou, nasce outra (ate 12 vivas). Cada orbe da XP
  que cresce com seu nivel: da pra subir e desbloquear Thiago (5),
  Paulo (10), Francisca (15) e Timoteo (20) testando ali.
- COMANDO DO DONO: digite /testarherois no chat (so o dono do jogo
  ou no Studio) pra liberar TODOS os herois naquela sessao e testar
  cada personagem. Jogador normal nao e afetado.
- ADM DO DONO (tecla F8 ou botao vermelho "ADM (F8)"; F9 e o
  console do proprio Roblox): so aparece pro dono do jogo ou no
  Studio, e o servidor confere em cada clique. Botoes: liberar
  tudo (herois+mundos), +10 niveis, +100.000 ouro, XP cheio, dar
  ovo+pet, invencivel liga/desliga, matar monstros proximos,
  girar roleta gratis e teleportar pra vila ou pra qualquer mundo.

- Goblins do campo ao norte: agora sao 8, mais juntinhos e repoem
  rapido, pra sempre ter monstro pra bater.

O QUE MUDOU NA V6
-----------------
- MUNDOS EM CAMINHO RETO: cada mundo e um caminho reto cercado, com
  monstros ao longo dele e o CHEFAO no portao no fim. Derrotar o
  chefao desbloqueia o proximo mundo (portal na vila, ao sul).
  Ordem: 1 Ilha do Gelo > 2 Ilha do Vulcao > 3 Ilha Sombria >
  4 Floresta Encantada > 5 Deserto das Ruinas > 6 Caverna de
  Cristal > 7 Cemiterio Antigo. Mundo trancado avisa o requisito.
  Monstros mais fortes e mais ouro/XP a cada mundo. Dentro do
  mundo: mate 8 monstros -> mini-chefe -> chefao no fim do caminho.
- CHEFAO DE EVENTO: a cada ~20 segundos pode aparecer um mini-chefe
  aleatorio no caminho do mundo onde voce esta (aviso na tela).
- AREA DE TREINO: a oeste da vila (placa "Area de Treino"). Ficar
  nela ganha FORCA com o tempo; Forca aumenta seu dano (teto +200%).
  O contador aparece no painel inferior esquerdo.
- OVOS E PETS (tecla P ou botao "Pets (P)"): compre ovos com ouro
  (Ovo da Vila 500, Ovo das Ilhas 3.000, Ovo Ancestral 15.000),
  choque e ganhe um pet com raridade (Comum ate Ancestral). Ate 3
  pets equipados seguem voce flutuando e dao bonus de dano, ouro,
  XP, HP, mana ou velocidade. Chefao de mundo tambem dropa ovo.
- ROLETA E CRAFT DE PECAS (tecla K ou botao "Forja (K)"): gire a
  roleta (gratis a cada 2 minutos, depois 300 de ouro por giro) e
  ganhe pecas de arma - Lamina/Cristal, Cabo, Guarda e Runa - com
  raridade. Equipe 1 peca por espaco pra somar dano. CRAFT: funda
  3 pecas iguais (mesmo espaco e raridade) numa da raridade acima.
- ARVORE DE HABILIDADES (tecla T ou botao "Arvore (T)"): compre
  nos com ouro - dano, HP, ouro, XP, critico, mana, velocidade,
  recarga e Furia Ancestral. Alguns nos pedem o anterior.
- RENASCER (botao no fim do painel da Arvore, tecla T): zera nivel,
  XP, ouro, itens, pecas, arvore, treino e mundos - mas MANTEM OS
  PETS - e ganha +50% de dano e ouro permanentes por renascimento.
  Requisito: nivel 25 OU ter desbloqueado o Mundo 3. Pede
  confirmacao (clique duas vezes) mostrando o que zera e o que fica.
- SALVAMENTO (DataStore): salva nivel, XP, ouro, heroi, inventario,
  pets, ovos, pecas, arvore, treino, mundos e renascimentos. Salva
  ao sair, a cada 2,5 minutos e ao fechar o servidor. Se o
  carregamento falhar, a sessao NAO salva (nunca apaga save bom).
  No jogo publicado salva sozinho. Pra testar no Studio: publique
  uma vez (File > Publish to Roblox, pode deixar privado), depois
  ligue Home > Game Settings > Security >
  "Enable Studio Access to API Services", aperte Play, ganhe algo,
  saia e entre de novo: deve aparecer "Progresso carregado!".
  Atencao: teste no Studio grava no mesmo save do jogo publicado.

MAPA DE TECLAS (sem conflito)
-----------------------------
- Clique / Q ......... ataque basico
- E, R, F, G ......... poderes (G = assinatura)
- C .................. herois
- I ou Tab ........... inventario
- B .................. loja de caixas
- T .................. arvore de habilidades (+ renascer)
- P .................. pets e ovos
- K .................. forja: roleta e craft de pecas
Todos os paineis tambem tem botao na tela (celular).

COMO ABRIR E JOGAR (2 minutos)
------------------------------
1. Abra o Roblox Studio (gratis, em create.roblox.com).
2. Menu File > Open from File... e escolha o arquivo Eudora_Roblox.rbxlx.
3. Aperte o Play (F5) ou o botao Play na aba Home/Test.
4. Voce nasce na fonte da Vila do Paulo. Pronto, ja esta jogando!

CONTROLES
---------
- WASD / setas ....... andar
- Espaco ............. pular
- Clique do mouse ou Q  ataque basico
- E, R, F, G ......... poderes (G e o poder assinatura de cada heroi)
- C .................. escolher heroi (ou botao "Herois" na tela)
- I ou Tab ........... inventario (ou botao "Itens" na tela);
                       clique num item pra usar pocao ou equipar
- B .................. LOJA de caixas (ou botao "Loja (B)" na tela).
                       Tecla B de proposito: nao conflita com
                       Q/E/R/F/G (poderes), C (herois) nem I (itens)
- Camera: botao direito do mouse + arrastar; zoom na rodinha.

O QUE MUDOU NA V4.2 (correcao do acerto)
------------------------------
- O GOLPE AGORA ACERTA: antes o ataque basico so pegava numa
  esfera pequena bem na frente do personagem -- monstro do lado
  ou atras errava quase sempre. Agora o golpe alcanca 10 studs
  num arco bem largo, acerta TODOS os monstros no arco de uma
  vez, e tem mira assistida: se ninguem estiver na frente, o
  monstro mais perto leva o golpe mesmo assim.
- Projetil (cajado/violao e poderes de tiro) sai mirado no
  monstro mais perto e nao atravessa mais o alvo sem acertar;
  no impacto respinga em quem estiver colado.
- Poderes de area maiores (R/E de area, drenar, avanco e a
  assinatura G alcancam mais longe).
- Confirmacao do acerto: numero de dano, flash branco no
  monstro e um empurraozinho pra tras.

O QUE MUDOU NA V4.1 (correcao)
------------------------------
- ARMA NA MAO CORRIGIDA: na v4 a espada do Francisco (e as armas
  dos outros herois) ficava fixa e apontada PRA BAIXO. Agora a
  espada fica em pe, inclinada pra frente em pose de prontidao,
  com a guarda acima do punho; o machadao do Thiago fica com a
  cabeca pra cima; o cajado da Francisca e do Timoteo fica em pe
  com o cristal no topo; o violao do Paulo fica atravessado na
  frente do corpo. O braco direito repousa levemente pra frente,
  entao a arma nao fica colada/rigida ao lado do corpo.
- O golpe continua igual: arma de mao levanta e corta, cajado
  sobe e varre pro lado, com rastro brilhante.

O QUE MUDOU NA V4
-----------------
- ANIMACAO DE GOLPE: quem tem arma de mao (Francisco, Heroi Base,
  Thiago) levanta a arma e corta pra frente e pro lado; quem tem
  cajado (Francisca, Timoteo) levanta o cajado PRA CIMA e varre
  pro LADO; Paulo dedilha o violao rapido; cura levanta a mao;
  poder assinatura (G) gira o corpo inteiro. A arma deixa um
  RASTRO brilhante na cor do heroi durante o golpe.
- PARTICULAS E EFEITOS: explosao de particulas na cor de cada
  poder, anel de choque no chao nos poderes em area, rastro nos
  projeteis, brilho verde na cura, numero de dano flutuando
  (vermelho e maior quando e critico, 15% de chance com +60%),
  explosao ao matar monstro, ao subir de nivel, ao abrir o bau
  e ao pegar drop.
- LOJA DE CAIXAS (tecla B ou botao "Loja (B)"): o ouro dos
  monstros compra caixas de equipamento:
    Caixa Comum ...... 100 ouro     Caixa Mitica ..... 4.000
    Caixa Incomum .... 250          Caixa Lendaria ... 10.000
    Caixa Rara ....... 600          Caixa Galactica .. 25.000
    Caixa Epica ...... 1.500        Caixa Ancestral .. 60.000
  Raridades: Comum, Incomum, Raro, Epico, Mitico, Lendario,
  Galactico e Ancestral. Caixa melhor = raridade maior, e sempre
  ha chance pequena de vir ACIMA do nivel da caixa. Ao abrir,
  aparece a revelacao grande na cor da raridade com explosao de
  particulas; o equipamento (arma, armadura, anel, botas ou
  reliquia) vai pro inventario (tecla I) e da bonus de dano,
  defesa, HP, mana e velocidade ao equipar. A loja tambem vende
  Pocao de Vida e Pocao de Mana por 60 ouro. O servidor controla
  ouro e sorteio (nao da pra trapacear pelo cliente).
- DROPS MELHORES: monstros podem dropar ate Ancestral (bem raro);
  mini-chefe dropa Epico pra cima; chefao sempre Lendario pra
  cima, com chance de Galactico e Ancestral.
- DEFESA funciona: equipamento com defesa reduz o dano recebido.


O QUE MUDOU NA V3
-----------------
- VILA COMPLETA ja no mapa (aparece no Studio mesmo sem apertar Play):
  ruas de pedra em cruz + ruas do mercado, estradas pro campo de
  monstros e pros portais, faixas de pedestre, placas de rua,
  12 casas nomeadas (Taverna, Ferraria com forja acesa e bigorna,
  Padaria, Alquimista, Guilda dos Herois...), igreja com torre do
  relogio, moinho de vento, fazenda com celeiro/silo/plantacao de
  trigo, estabulo, 4 bancas de mercado com toldo, poco, bancos,
  barris, caixas, carrocas, rio com ponte de madeira, muralha em
  volta da vila com portao sul "Vila do Paulo" e 4 torres de guarda,
  lampioes acesos nas ruas, dezenas de arvores/pinheiros, arbustos,
  flores, pedras, montanhas com neve e nuvens ao fundo.
- PORTAIS GRANDES: escada, pilares de pedra, arco, estandartes,
  cristais brilhantes, redemoinho com particulas e luz colorida.
- ILHAS TEMATICAS: Gelo (cristais, pinheiros nevados, boneco de
  neve, lago congelado), Vulcao (lava brilhante, brasas, ponte sobre
  a lava) e Sombria (cristais roxos, tumulos, lago sombrio), todas
  com estrada, praca e lampioes.
- ASSETS GRATUITOS DO ROBLOX: ao apertar Play, o servidor busca
  modelos gratis da Creator Store (casas medievais, arvores, bancas,
  lampioes, torres, moinho, igreja, fazenda, ponte, portal etc.,
  ate 36 modelos) e coloca nos pontos de decoracao da vila.
  SEGURANCA: antes de entrar no jogo, todo script/objeto perigoso de
  dentro do modelo gratis e APAGADO (modelo gratis pode trazer
  backdoor escondido) e as pecas sao ancoradas. Nenhum codigo de
  terceiros roda no seu jogo.
  IMPORTANTE: se os assets gratis nao aparecerem, abra no Studio
  Home > Game Settings > Security e ligue a opcao
  "Allow Loading Third Party Assets" (permitir carregar assets de
  terceiros). Sem isso o Roblox bloqueia a carga - mas nao se
  preocupe: a vila procedural ja vem completa, os assets sao so um
  extra. No Output (View > Output) aparece o resumo do carregamento.

O QUE MUDOU NA V2
-----------------
- Chao de verdade: grama, praca de pedra, caminhos, terra no campo
  de monstros e pedra na area dos portais (na v1 o chao e as
  paredes viravam esfera por um codigo de forma trocado).
- Placas pequenas sobre portais/areas (na v1 eram gigantes e
  cobriam a tela).
- Inventario de verdade em grade: comeca com Espada Inicial
  equipada, 3 Pocoes de Vida e 2 de Mana; clique usa/equipa.
- Arma na mao de cada heroi (espada, machado, violao, cajado).
- 3 aldeoes passeando na praca, bau de recompensa perto da fonte
  (encoste pra ganhar ouro + pocao), texto de missao na tela e
  protecao contra queda (volta pra fonte).

O QUE TEM NESTA VERSAO
----------------------
- Vila do Paulo: praca, fonte, 12 casas, taverna, ferraria, igreja,
  moinho, fazenda, mercado, muralha com portao, rio com ponte,
  ruas/estradas, arvores, lampioes, campo de
  monstros ao norte (goblins) e iluminacao dourada de fim de tarde,
  com ciclo de dia/noite devagar.
- 6 herois, um por vez, desbloqueados por nivel:
  Francisco (Paladino, nivel 1), Heroi Base (Cavaleiro, nivel 1),
  Thiago (Guerreiro, nivel 5), Paulo (Bardo, nivel 10),
  Francisca (Necromante, nivel 15), Timoteo (Magico, nivel 20).
  Cada um muda a cor do corpo, ganha acessorio (capa, bandana, lenco,
  diadema) e etiqueta com nome/classe.
- 5 poderes por heroi (Q/E/R/F/G) com mana e tempo de recarga,
  incluindo as assinaturas: Julgamento Dourado, Investida Heroica,
  Terremoto Vermelho, Sinfonia das Ilhas, Chuva de Ossos e
  Meteoro Arcano.
- 3 portais ao sul da praca: Ilha do Gelo, Ilha do Vulcao e
  Ilha Sombria. E so andar dentro do portal. Cada ilha tem portal
  de volta pra vila.
- Ondas por ilha: mate 8 monstros -> aparece o mini-chefe ->
  depois o chefao da ilha (Dragao de Gelo Eterno, Fenix de Brasas
  Primordial, Lich Rei das Sombras). Chefao sempre dropa item
  Lendario. Depois as ondas recomecam.
- Monstros com barra de HP sobre a cabeca, que perseguem e atacam.
- XP, nivel, ouro, mana regenerando e HUD opaca simples
  (HP/mana/XP, nivel, ouro, poderes com recarga).
- Drops por raridade (Comum, Incomum, Raro, Epico, Lendario):
  pegue o orbe colorido e o item entra no inventario somando dano.
- Multiplayer pronto: o servidor comanda monstros, dano, XP e
  drops; varios jogadores podem jogar juntos na mesma vila.

COMO PUBLICAR PRA GALERA JOGAR
------------------------------
1. No Studio, com o jogo aberto: File > Publish to Roblox...
2. De um nome (ex.: Eudora - Vila do Paulo), descricao e clique
   em Create/Publish.
3. Pra deixar publico: aba Home > Game Settings > Permissions >
   Public. Ai qualquer pessoa entra pelo link do jogo.
4. Pra testar com amigos antes: aba Test > Start (2 players)
   simula servidor com varios jogadores no seu PC.

O QUE AINDA NAO TEM (proximos passos)
-------------------------------------
- Modelos 3D dos personagens (por enquanto: cores + acessorios
  simples sobre o avatar do Roblox; da pra importar os FBX do
  Blender depois pelo Asset Manager).
- Salvar progresso entre sessoes (DataStore) - hoje nivel/ouro
  recomecam ao sair. E o proximo passo natural.
- Loja de poderes com ouro e mais ilhas (Floresta, Deserto,
  Caverna, Cemiterio) igual a versao Unity.
- Sons e musicas.

ESTRUTURA DOS ARQUIVOS
----------------------
- Eudora_Roblox.rbxlx ..... o jogo pronto pra abrir no Studio
- src/ .................... codigo-fonte Luau (layout compativel
                            com Rojo, ver default.project.json)
  - ReplicatedStorage/EudoraData.lua ........ herois/poderes/ilhas
  - ServerScriptService/GameServer.server.lua  servidor do jogo
  - ServerScriptService/AssetsGratis.server.lua modelos gratis da
    Creator Store com limpeza de seguranca (apaga scripts)
  - StarterPlayer/.../HudClient.client.lua .... HUD e controles
- gerar_rbxlx.py .......... gera o .rbxlx a partir do src/ e do mapa

OBSERVACAO HONESTA
------------------
Esta versao foi gerada e conferida por codigo (XML valido, sintaxe
Luau verificada), mas ainda nao foi aberta no Roblox Studio de
verdade. Se algo aparecer diferente ou der erro no Output do
Studio (View > Output), manda print do erro que eu corrijo.
