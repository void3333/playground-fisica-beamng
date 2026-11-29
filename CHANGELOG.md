# Histórico

## 1.1.0 — 28/11/2026
**Novo**
- Painel, fichas das 50 experiências, manual, instalador e LEIA-ME em **português, inglês e espanhol**.
- Seletor 🌐 na tela inicial e em Ajustes. Na primeira abertura o painel segue o idioma do jogo (`Lua:getSelectedLanguage()`).
- Troca de idioma instantânea e reversível: o tradutor guarda o texto original de cada elemento.
- Números com o separador do idioma (vírgula em pt/es, ponto em en).
- Nomes de objetos vindos do jogo ficam no idioma do jogo (`translate="no"`).
- READMEs em inglês e espanhol; site de divulgação e shorts nos três idiomas (`divulgacao/`).

**Verificado no jogo (0.40.6)**
- Varredura de todas as abas em inglês: nenhuma frase do mod em português (só nomes de objetos do jogo, que seguem o idioma do jogo).
- Espanhol revisado na tela; volta ao português restaura todos os textos.
## 1.0.0 — 28/11/2026
**Novo**
- Boliche de garagem de um toque: 10 barris reais, prévia do arranjo no mapa (fantasmas laranja) e no painel, montagem um a um, lançamento, placar de pinos, recorde, “Jogar de novo” (volta à largada) e “Limpar pista”.
- Motor de cenas reutilizável (triângulo, fila, muro, torre, anel, chuva, espalhado, par, único) com efeitos (tornado, vórtice, repulsão, onda de choque, catapulta, foguete, voo, congelar, freada, ímã) e medições (derrubados, deslocamento, altura, distância, reunidos, capotados, distância da IA, tempo até ser pego, velocidade).
- Biblioteca de 50 experiências com IDs estáveis `pg-NNN`, busca, filtros, modos Ensine-me / Prepare para mim / Execute e evidência medida no jogo em cada ficha.
- Caixa de brinquedos com os 125 itens reais da instalação (oficiais + mods ativos), 12 categorias do briefing, prévias, criar, duplicar e remover só o que o mod criou.
- Poderes: 10 presets do briefing, velocidade pedida × atingida (0,5 s e 2 s), modo experimental até 5.000 km/h, hiperaceleração, foguete, voo, rodopio, ejeção, congelamento individual, teletransporte, atração/repulsão (campo nativo), onda de choque, sabonete e superaderência.
- IA com participantes e alvo escolhidos (perseguir, fugir, seguir, passear, parar) e vigia que neutraliza o acelerador se a IA desligar sozinha.
- Gerador de caos com plano descrito, custo, versão e impressão digital do catálogo; plano antigo fica bloqueado se a seed ou a intensidade mudarem.
- Manual pesquisável com atalhos reais do jogador.
- Registro de sessão: objetos, gravidade, tempo, atrito, IA, campos, congelamentos e tarefas; PARAR e Limpar tudo; limite de objetos, modo desempenho e confirmação de cenas pesadas.
- Painel maior (520 × 760), arrastável, redimensionável, minimizável, com navegação lateral quando largo e que desvia do minimapa.
- Instalador (.exe, .cmd), backup, desinstalar e voltar à versão anterior; pacote de reversão 0.4.0.

**Corrigido (encontrado jogando)**
- Freio de precisão impossível: o freio de mão do carro parado travava a largada a ~16 m. As largadas agora soltam o freio de mão.
- IA de trânsito ligada no carro segurava as largadas: missões e cenas desligam a IA do carro do jogador antes de lançar; novo botão “Devolver o volante”.
- Erro `ngModel:numfmt` ao arrastar sliders (Angular 1.5 trata `range` como texto).
- Chamadas da interface para extensões não carregadas geravam erro no log; agora todas são protegidas.
- Elevador invertido mais jogável (+3 m/s² em vez de +5).

## 0.4.0
- Três missões com telemetria do veículo, placar em metros, gráfico da tentativa e melhor marca local.

## 0.3.0 / 0.2.0 / 0.1.0
- Caos com seed, 12 desafios manuais, velocidade-alvo, IA de trânsito, impulsos, modos rápidos e controles de gravidade e tempo.
