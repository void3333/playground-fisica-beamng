# Playground: Física 1.1 — caixa de brinquedos para BeamNG.drive

**Português** · [English](README.en.md) · [Español](README.es.md) · 🌐 **Site e download:** https://void3333.github.io/playground-fisica-beamng/

Painel em português, inglês e espanhol para brincar com a física do BeamNG.drive no **modo livre**, feito para um adulto e uma criança jogarem juntos. A criança toca em **“Jogar agora: Boliche de garagem”**: o mod cria dez barris de verdade, lança o carro e conta os pinos derrubados. Depois ela pode mudar **uma** coisa (velocidade, material, gravidade) e tentar de novo.

Testado no BeamNG.drive **0.40.6.0** (build 312033), Windows 11, i5‑12400F, RTX 2060 6 GB e 16 GB de RAM. Funciona **offline**, não usa console e não altera arquivos do jogo.

## Instalar

**Com o instalador (recomendado).** Feche o BeamNG.drive e dê dois cliques em `InstalarPlayground.exe`, ou em `Instalar Playground.cmd` dentro de `Playground-1.1.0-instalador.zip`. O instalador:

- encontra `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods`;
- guarda a versão anterior em `%LOCALAPPDATA%\BeamNG\BeamNG.drive\playground_georg_backups\<data>`, fora de `mods`, para nunca haver duas cópias ativas;
- move para o backup uma cópia descompactada (`mods\unpacked\playground_georg`), se houver, e limpa só o registro do Playground no `mods\db.json` (também com backup).

**Manual.** Copie `playground_georg.zip` para `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods\`, sem descompactar. Mantenha só uma cópia: nada em `mods\unpacked\playground_georg`.

## Abrir e usar

1. Abra o jogo → **Modo livre** → mapa **Grade, Pequena, Pura** (o mais plano).
2. **Esc → Aplicativos de interface → Editar → Adicionar → “Playground: Física”**.
3. Escolha o idioma no 🌐 da tela inicial (ou em Ajustes). Na primeira vez o painel segue o idioma do jogo.
4. Arraste o painel pelo título, redimensione pelo canto laranja e use **–** para minimizar. O painel desvia do minimapa sozinho.

| Seção | O que faz |
|---|---|
| **Início** | Um toque: Boliche de garagem. Também leva à Caixa de brinquedos e ao Caos. |
| **Biblioteca** | 50 experiências com busca por nome, material, dificuldade, mecânica e modo (**Ensine-me**, **Prepare para mim**, **Execute**). Cada ficha diz o que acontece, o que você controla, o que superar e o que foi medido no jogo. |
| **Brinquedos** | Os 125 veículos e objetos reais desta instalação (oficiais e de mods ativos), com prévia, categorias, criar, duplicar e remover. |
| **Missões** | Salto da Lua, Freio de precisão e Elevador invertido, com placar e recorde (os mesmos recordes da 0.4). |
| **Poderes** | 10 modos temáticos, empurrões, velocidade-alvo (pedida × atingida), foguete, voo, rodopio, congelar, teletransporte, atração/repulsão, onda de choque, sabonete/superaderência. |
| **Universo** | Gravidade, tempo da simulação, congelar a física e **Restaurar Universo** (sempre Terra -9,81 e 1×). |
| **IA** | Escolha participantes e alvo: perseguir, fugir, seguir, passear*, parar; devolva o volante. |
| **Caos** | Uma seed + intensidade (1 Tranquilo … 5 Experimental) vira um plano descrito com custo antes de executar. Mesma seed, versão e catálogo = mesmo plano. |
| **Manual** | Guia pesquisável com os **seus** atalhos de teclado (lidos das configurações do jogo). |
| **Ajustes** | Limite de objetos, modo desempenho, confirmação de cenas pesadas, modo experimental (até 5.000 km/h), registro da sessão, limpar tudo. |

\* Passear e trânsito precisam de mapas com estradas (ex.: Grade Gigante). Perseguir, fugir e seguir funcionam até na Grade Pequena.

**Botão PARAR (vermelho, sempre visível):** encerra a experiência, cancela agendamentos, desliga campos, IA e congelamentos e devolve gravidade, tempo e atrito que o mod ainda controla. Seus carros nunca são apagados; para remover objetos do mod, use Ajustes → Limpar tudo.

## Atualizar e voltar à versão anterior

- **Atualizar:** feche o jogo e rode o instalador novo. Com o jogo aberto ele recusa, porque o BeamNG continua lendo o índice do zip antigo e o painel some até reiniciar.
- **Voltar:** feche o jogo e rode `Voltar versao anterior.cmd`. Ele restaura o último backup ou, se não houver, a **0.4.0** incluída em `reversao-0.4.0\playground_georg.zip`.
- **Desinstalar:** `Desinstalar Playground.cmd`. O backup fica guardado.

## Limites honestos

- **Indestrutível:** carros indestrutíveis não existem no jogo. O oposto, “Carro de papel”, solta as peças.
- **Multiplicador de potência:** em vez de mexer no motor, usamos **forças** (hiperaceleração, foguete).
- **Velocidades experimentais:** chegam ao valor pedido (5.000 → 4.972 km/h em 0,5 s), mas o arrasto derruba para ~1.500 km/h em 2 s e o carro decola. A “Velocidade da Luz” é só um nome.
- **Cabo de guerra:** depende de engates entre veículos e não foi automatizado.

Detalhes em `docs/VERIFICACAO.md`.

## Para quem desenvolve

- Fonte do mod: `mod/` (raiz interna do zip: `lua/` e `ui/`). Versão de reversão: `versoes/0.4.0/`.
- Testes: `.\testar.ps1` (dados, painel Angular com o Angular do jogo, missões e motor de cenas em Lua).
- Pacotes: `.\empacotar.ps1` gera `dist\playground_georg.zip`, `dist\reversao-0.4.0\`, `dist\Instalador-Playground\`, `dist\InstalarPlayground.exe` e `dist\Playground-1.1.0-instalador.zip`.
- Documentos: `docs/TECNICO.md` (arquitetura e APIs), `docs/TESTES.md` (roteiro), `docs/VERIFICACAO.md` (requisito × evidência), `CHANGELOG.md`, `ROADMAP.md`.
