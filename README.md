EUDORA NO ROBLOX - v2 (chao, placas e inventario corrigidos)
==============================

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
- Camera: botao direito do mouse + arrastar; zoom na rodinha.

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
- Vila do Paulo: praca, fonte, 6 casas, arvores, lampioes, campo de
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
- Animacoes proprias de ataque/conjuracao (usa as do avatar).
- Salvar progresso entre sessoes (DataStore) - hoje nivel/ouro
  recomecam ao sair. E o proximo passo natural.
- Loja de poderes com ouro, builds e mais ilhas (Floresta,
  Deserto, Caverna, Cemiterio) igual a versao Unity.
- Sons e musicas.

ESTRUTURA DOS ARQUIVOS
----------------------
- Eudora_Roblox.rbxlx ..... o jogo pronto pra abrir no Studio
- src/ .................... codigo-fonte Luau (layout compativel
                            com Rojo, ver default.project.json)
  - ReplicatedStorage/EudoraData.lua ........ herois/poderes/ilhas
  - ServerScriptService/GameServer.server.lua  servidor do jogo
  - StarterPlayer/.../HudClient.client.lua .... HUD e controles
- gerar_rbxlx.py .......... gera o .rbxlx a partir do src/ e do mapa

OBSERVACAO HONESTA
------------------
Esta versao foi gerada e conferida por codigo (XML valido, sintaxe
Luau verificada), mas ainda nao foi aberta no Roblox Studio de
verdade. Se algo aparecer diferente ou der erro no Output do
Studio (View > Output), manda print do erro que eu corrijo.
