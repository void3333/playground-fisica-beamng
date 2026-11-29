# Registro de verificação — 1.0.0 (28/11/2026)

Legenda: **A** = teste automatizado (`testar.ps1`); **J** = observado no jogo 0.40.6, executado pelo MCP local do BeamNG (Lua no jogo, cliques no painel, capturas de tela, log); **L** = limitação do motor, documentada.

## Testes automatizados (`.\testar.ps1`)
1. **Dados:** 50 fichas com todos os campos, IDs `pg-NNN` únicos e nenhuma ficha prometendo automação sem cena.
2. **Painel:** Angular 1.5.8 do próprio jogo com ponte simulada. Cobre:
   - Boliche de um toque, prévia, montagem e navegação oculta durante a ação.
   - Resultado, recorde, troca de variável e Jogar de novo.
   - Missões da 0.4 (mesmos recordes).
   - Biblioteca (busca por material e dificuldade).
   - Caixa (criar, duplicar).
   - Caos (mesma seed = mesmo plano; seed alterada bloqueia a execução).
   - Manual com atalhos.
   - Minimizar e mover (posição salva).
   - Tamanhos 300 × 300, 520 × 760 e largo com fonte maior (nada invadindo).
   - Desvio do minimapa e PARAR.
3. **Missões (Lua):** pontuação, pausa, cancelamento, troca de gravidade externa e restauração.
4. **Sessão e cenas (Lua):** limites de entrada, layout determinístico, gravidade com dono, tarefas pausáveis, clique duplo, replay, cancelar sem tocar em carros do jogador, falha no meio da montagem, limite de objetos, substituto de material, troca de mapa, IA alterada fora do mod, emergência.

## Requisitos do briefing

| Requisito | Onde | Evidência |
|---|---|---|
| App na interface nativa, pt-BR, industrial escuro e laranja, botões grandes, redimensionável, tooltips, sem console | Esc → Aplicativos de interface → “Playground: Física” | J: aberto pelo menu, com capturas a 520 × 760 e largo; A: 300 × 300 |
| Sliders com valores editáveis, validação | Poderes, Universo, Ajustes | A + J: sem `numfmt` no log após a correção |
| Mover, minimizar, não sobrepor o minimapa | Título (arrastar), “–”, canto laranja | J: o painel terminou em y 698 com o minimapa em 706; A |
| Hiperaceleração, foguete, salto vertical e direcional, propulsão lateral, voador, rotação, ejeção | Poderes | J: 35 chamadas, todas sem erro no log |
| Supervelocidade e experimentais 500–5.000 km/h | Poderes (+ Ajustes → Experimental) | J: tabela pedida × atingida em `TECNICO.md` |
| Multiplicador de potência | — | L: substituído por forças (hiperaceleração e foguete) |
| Superaderência, pneus escorregadios | Poderes → Sabonete / Superaderência | J: derrapagem de 12,8 m (normal), 40,9 m (×0,15) e 12,9 m (restaurado) |
| Superfreio | Missão Freio de precisão / Parar carro | J |
| Indestrutível | — | L: sem API; existe o oposto (frágil = Carro de papel, J) |
| Repulsão e atração entre veículos | Poderes → Atração/Repulsão; ficha pg-044 | J: os carros grudaram (0 m) |
| 10 presets temáticos | Poderes → Modos temáticos | J (Caos Absoluto abre o gerador nível 4) |
| Gravidade zero, invertida, lunar, extrema, personalizada | Universo | J |
| Câmera lenta, congelar física, congelar veículo | Universo; Poderes → Congelar | J |
| Forças direcionais, ondas de choque, tornados, vórtices, repulsão | Poderes; fichas pg-012 a pg-016 | J: tornado a 11,6 m e 28,6 m; vórtice com 12/12 reunidos; onda com 500,9 m |
| Teletransporte, chuva de veículos | Poderes; pg-010 / pg-011 | J |
| Interromper e reverter efeitos | PARAR; Ajustes → Limpar tudo | J: emergência devolveu g -9,81, tempo 1× e 0 tarefas; A |
| Catálogo real por categorias, mods ativos, prévias | Brinquedos | J: 125 itens em 81 ms, nomes pt-BR do jogo, prévias locais, fonte oficial × mod |
| Selecionar, gerar, duplicar, remover | Brinquedos | J: criar e remover; A: duplicar |
| GERAR CAOS, 5 intensidades, seed reproduzível, prévia divertida | Caos | J: plano executado (541,8 m) e mesma seed = mesmo plano; A |
| Biblioteca expansível (1.000+), 50 experiências com todos os campos | Biblioteca | A: esquema; J: 46 fichas executáveis rodadas no jogo; evidência em cada ficha |
| Ensine-me / Prepare / Execute conforme suporte | Cartão da ficha | A: botões desabilitados quando a ficha não suporta |
| Manual pesquisável com atalhos reais e personalizados | Manual | J: [R], [Insert], [Shift+R], [Ctrl+R], [J] lidos do jogo |
| IA: perseguir, fugir, seguir, ir a um ponto, arena, perseguições coletivas, corridas, batalhas | IA; pg-028 a pg-032, pg-047 | J: chase, flee e follow na Grade Pequena; random na Grade Gigante. L: “ir a um ponto” é pelo mapa do jogo (pg-047), sem ponto arbitrário |
| Selecionar participantes individualmente | IA | J |
| Limite de veículos e forças, validação, desempenho, modo desempenho, confirmação | Ajustes; prévia | J: medições; A: limite e confirmação |
| Remover só objetos do mod | Brinquedos, cenas, Limpar tudo | A: carro externo preservado; J |
| Offline, sem alterar arquivos do jogo | — | Todos os dados e imagens são locais (`/vehicles/*/default.jpg`) |

## Roteiro do prompt (etapas 1–7)

- **Ciclo da 0.4 no jogo:**
  - **Missões:** Salto da Lua (13,2 m e 13,8 m) e Elevador (1.0, +3 m/s²: soltando a 9,2 m, pico de 12,3 m) passaram. O Freio de precisão estava impossível (freio de mão); corrigido e jogável (38,9 m). O tempo restante acompanha a simulação a 0,25×.
  - **Robustez:** recarga do painel, troca e reinício de veículo e troca de mapa terminaram sem erro do mod no log.
  - **Caos com prévia:** a seed alterada bloqueia o plano antigo.
  - **Devolver controle após IA:** o modo `stop` deixava o freio de mão puxado, e `traffic` segurava o carro. Existe agora “Devolver o volante” (`disabled` + freio de mão solto), e os lançamentos desligam a IA do jogador.
- **Boliche de garagem:** J, completo. Material real (`trafficbarrel`) com substitutos, prévia no mundo e no painel, checagem de espaço, montagem, lançamento, medição de deslocamento e pinos, repetição, limpeza só da pista e cancelamento no meio da montagem.
- **Casos de borda (J):**
  - clique duplo criou 6 objetos (não 12);
  - objeto apagado por fora foi contado como “sumiu”;
  - a pausa congela o placar;
  - na troca de mapa o registro zera sem erro;
  - falha de criação (A) remove tudo.
- **Pacote:** `playground_georg.zip` com raiz `lua/` e `ui/`, instalado pelo instalador como **cópia única**. O jogo lê os arquivos de dentro do zip (`FS:getFileRealPath`). Missão de veículo único (13,8 m) e Boliche (10/10) feitos a partir do zip.

## Definição de pronto — rodada final a partir do zip (J, 28/11/2026)
O jogo carregou o mod de dentro de `mods\playground_georg.zip`, com `FS:getFileRealPath` apontando para dentro do zip e `mods\unpacked` vazio (cópia única).

| Item | Resultado |
|---|---|
| Repetir uma seed | Mesma seed (424242) gerou o arranjo idêntico; a seed 424243 gerou outro |
| Missão com objetos | Boliche (pg-001) em Execute: 10/10 pinos; a limpeza deixou 0 objetos do mod |
| Missão de veículo único | Salto da Lua (13,8 m) e Elevador (pico de 12,3 m), com o mesmo zip |
| Cancelar durante a montagem | “Encerrar” e PARAR com 4 de 12 objetos montados: a montagem parou e restaram 0 objetos do mod e 0 tarefas. O carro do jogador ficou e a gravidade voltou a -9,81 |
| Trocar de mapa com cena montada e gravidade alterada | Grade Pequena → Gridmap v2: 0 objetos, 0 tarefas, g -9,81, extensão carregada; volta à Grade Pequena sem erro |
| Log | Nenhum erro do mod. Os erros presentes são do jogo (`gameplay_drift`, `track_builder_pieces` do gridmap_v2, `gameplay_achievement`) |

Nota: fechar o painel encerra a missão da 0.4 em andamento, mas não uma cena. A cena termina sozinha pela duração, e PARAR ou Ajustes → Limpar tudo removem os objetos.

**Status: 1.0.0 final.** As evidências acima e as das seções anteriores sustentam os critérios do prompt. Os únicos itens que ainda dependem de você estão abaixo.

## Ainda depende de você (não automatizável daqui)
- Abrir o jogo do zero (inicialização a frio) com o zip instalado e adicionar o app pelo menu. Roteiro em `TESTES.md`.
- Usar mouse e teclado de verdade: clicar, arrastar o título e o canto e navegar com Tab/Enter. Os cliques do teste foram simulados.
