# Procedimento de testes

## Automatizados (fora do jogo)
```powershell
.\testar.ps1
```
O script confere os dados, o painel (com o Angular do jogo), as missões e o motor de cenas. Termina em “Todos os testes automatizados passaram”.

## No jogo — checklist da 1.0 (~10 min)
Pré-requisito: jogo **fechado** → rode `dist\InstalarPlayground.exe` → abra o jogo.

1. **Cópia única.** Em `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods` deve haver só `playground_georg.zip`, sem `unpacked\playground_georg`.
2. **Abrir o app.** Modo livre → **Grade, Pequena, Pura** → **Esc → Aplicativos de interface → Editar → Adicionar → “Playground: Física”** → Salvar. *Observe:* o painel abre grande, sem cobrir o minimapa.
3. **Boliche.** Pare o carro de frente para a grade vazia → **Início → Jogar agora** → veja os fantasmas laranja no mapa → **Montar agora**. *Observe:* os 10 barris nascem um a um, o carro dispara e o placar mostra os pinos. Toque em **Jogar de novo**: o carro volta e os pinos são remontados.
4. **Mude uma variável.** Em **Pinos**, escolha **Cones** → **Execute** → **Montar agora** → toque em **Encerrar** antes de terminar. *Observe:* nenhum cone fica no mapa.
5. **Missão.** **Missões → Salto da Lua → 7 m/s → Iniciar tentativa**. *Observe:* altura acima de 10 m, gráfico e recorde; ao fim, a gravidade volta a -9,81 (chip “g” no topo).
6. **Freio de precisão.** Aponte para a grade vazia → **Iniciar tentativa** → **Frear agora** perto de 36 m. *Observe:* o carro para perto de 40 m.
7. **Caos.** **Caos → seed 777, nível 3 → PREPARAR CAOS** → leia o plano → **EXECUTAR**. Depois troque a seed para 778. *Observe:* o botão Executar fica bloqueado até preparar de novo.
8. **IA.** Crie um carro em **Brinquedos** (categoria Carros) → **IA → ⟳** → marque o carro → **Perseguir**. *Observe:* ele vem atrás de você. Depois → **Desligar a IA dos participantes**.
9. **Painel.** Arraste pelo título, redimensione pelo canto laranja e minimize/abra com “–”. Use **Tab/Enter** para navegar.
10. **PARAR.** Durante qualquer experiência, toque em **PARAR**. *Observe:* tudo para; gravidade e tempo voltam.
11. **Troca de mapa.** Monte o Boliche, vá para a Grade Gigante e volte. *Observe:* o painel continua funcionando.
12. **Log.** Abra `beamng.log`. *Observe:* nenhuma linha `|E|` com `playground` ou `Playground`.

## Voltar à 0.4 (teste de reversão)
Feche o jogo → `dist\Instalador-Playground\Voltar versao anterior.cmd` → abra o jogo. *Observe:* o painel antigo, com 7 abas. Para voltar à 1.0, rode o instalador de novo com o jogo fechado.
