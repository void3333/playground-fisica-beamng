angular.module('beamng.apps').directive('playgroundGeorg', [function () {
  return {
    templateUrl: '/ui/modules/apps/PlaygroundGeorg/app.html',
    replace: true, restrict: 'EA', scope: true,
    link: function (scope) {
      scope.gravity = -9.81;
      scope.rate = 1;
      scope.power = 12;
      scope.tab = 'lab';
      scope.routes = [
        ['lab', 'Missões'], ['brincar', 'Impulsos'], ['modos', 'Poderes'],
        ['universo', 'Universo'], ['caos', 'Caos'], ['desafios', 'Desafios'], ['oficina', 'Oficina']
      ];
      scope.missions = [
        {id:'moon', name:'Salto da Lua', goal:'Chegue a 10 m', target:10, metric:'Altura máxima', hint:'Escolha o impulso. O carro salta sozinho. Qual ajuste chega mais perto dos 10 metros?', action:''},
        {id:'brakes', name:'Freio de precisão', goal:'Estacione nos 40 m', target:40, metric:'Distância da largada', hint:'Comece em uma reta livre. O carro arranca sozinho. Aperte o freio para tentar parar a 40 metros da largada.', action:'Frear agora'},
        {id:'lift', name:'Elevador invertido', goal:'Encoste nos 12 m', target:12, metric:'Altura máxima', hint:'A gravidade vai puxar para cima. Solte o elevador antes dos 12 metros. O carro ainda sobe um pouco!', action:'Soltar o elevador'}
      ];
      scope.mission = scope.missions[0];
      scope.launchSpeed = 6;
      scope.lab = {phase:'connecting'};
      scope.records = {};
      var recordKey = 'playgroundGeorg.records.v1';
      try { scope.records = JSON.parse(window.localStorage.getItem(recordKey)) || {}; } catch (_) {}
      function labCall(command) { bngApi.engineLua('playgroundGeorgLab.' + command); }
      scope.choose = function (mission) {
        if (scope.lab.phase === 'running') return;
        scope.mission = mission;
      };
      scope.startLab = function () {
        var speed = [5,6,7].indexOf(scope.launchSpeed) >= 0 ? scope.launchSpeed : 6;
        labCall("start('" + scope.mission.id + "'," + speed + ")");
      };
      scope.actLab = function () { labCall('action()'); };
      scope.cancelLab = function () { labCall('cancel()'); };
      scope.$on('PlaygroundGeorgLab', function (_, data) {
        scope.$evalAsync(function () {
          scope.lab = data;
          if (data.phase === 'done' && Array.isArray(data.samples)) {
            var ceiling = Math.max.apply(null, data.samples.concat([1]));
            scope.trace = data.samples.map(function (sample) {
              return Math.max(3, Math.round(100 * sample / ceiling));
            });
          } else { scope.trace = []; }
          if (data.phase === 'running') {
            scope.mission = scope.missions.filter(function (m) {return m.id === data.kind;})[0] || scope.mission;
            scope.tab = 'lab';
          }
          if (data.phase === 'done' && isFinite(data.errorM)) {
            var best = scope.records[data.kind];
            if (best === undefined || data.errorM < best) {
              scope.records[data.kind] = data.errorM;
              try { window.localStorage.setItem(recordKey, JSON.stringify(scope.records)); } catch (_) {}
            }
          }
        });
      });
      scope.connectLab = function () {
        bngApi.engineLua('extensions.load("playgroundGeorgLab")');
        labCall('status()');
      };
      scope.connectLab();
      scope.$on('$destroy', function () { labCall('cancel()'); });
      scope.seed = 12345;
      scope.intensity = 2;
      scope.targetSpeed = 100;
      scope.challengeIndex = 0;
      scope.challenges = [
        {name:'Pulo lunar', steps:'No mapa de grades, selecione Lua. Dê um salto e tente pousar sobre as rodas.', variation:'Experimente metade da potência.'},
        {name:'Foguete em câmera lenta', steps:'Em uma área aberta, escolha Cinema e observe a deformação do carro.', variation:'Repita em outro carro.'},
        {name:'Aterrissagem espacial', steps:'Selecione OVNI, empurre para cima e depois use gravidade terrestre para descer.', variation:'Tente parar o carro no ar.'},
        {name:'Pipoca gigante', steps:'Em um lugar aberto, use Pipoca e observe o salto.', variation:'Experimente com um caminhão.'},
        {name:'Teste de velocidade', steps:'Em uma reta longa, defina 50 km/h e depois 100 km/h. Freie antes do fim da pista.', variation:'Compare dois veículos.'},
        {name:'Dança lateral', steps:'Use impulsos curtos para a esquerda e a direita enquanto o veículo está parado.', variation:'Tente em gravidade lunar.'},
        {name:'Carro no teto', steps:'Em uma área aberta, selecione gravidade invertida por alguns segundos e restaure.', variation:'Faça em câmera lenta.'},
        {name:'Queda de meteoro', steps:'Salte, escolha Meteoro e observe a queda.', variation:'Compare gravidade terrestre e extrema.'},
        {name:'Corrida até a parada', steps:'Em uma reta aberta, acelere com Foguete e experimente Parar carro.', variation:'Teste diferentes potências.'},
        {name:'Grande passeio na Lua', steps:'Selecione gravidade lunar e dirija em uma área com rampas.', variation:'Repita em câmera lenta.'},
        {name:'Mergulho espacial', steps:'Use gravidade zero, salte e depois use um impulso para baixo.', variation:'Repita com potência menor.'},
        {name:'Carro em câmera lenta', steps:'Escolha 10% em Universo e faça uma curva em baixa velocidade.', variation:'Compare com 50%.'}
      ];
      scope.message = 'Escolha um efeito. Valores são aplicados ao mapa atual.';
      function finiteInRange(value, min, max) {
        var n = Number(value);
        return value !== null && value !== '' && isFinite(n) && n >= min && n <= max ? n : null;
      }
      scope.applyGravity = function (value) {
        var n = finiteInRange(value, -30, 10);
        if (n === null) { scope.message = 'Gravidade inválida: use valores entre -30 e 10.'; return; }
        scope.gravity = n;
        bngApi.engineLua('core_environment.setGravity(' + n + ')');
        scope.message = 'Gravidade solicitada: ' + n + ' m/s².';
      };
      scope.applyRate = function (value) {
        var n = finiteInRange(value, 0.01, 1);
        if (n === null) { scope.message = 'Tempo inválido: use valores entre 0,01 e 1.'; return; }
        scope.rate = n;
        bngApi.engineLua('simTimeAuthority.set(' + n + ')');
        scope.message = 'Velocidade do tempo solicitada: ' + n + 'x.';
      };
      scope.push = function (direction, strength) {
        var n = finiteInRange(strength === undefined ? scope.power : strength, 1, 30);
        var vectors = {front:'obj:getDirectionVector()', back:'-obj:getDirectionVector()', up:'vec3(0,0,1)', down:'vec3(0,0,-1)', left:'obj:getDirectionVectorUp():cross(obj:getDirectionVector())', right:'-obj:getDirectionVectorUp():cross(obj:getDirectionVector())'};
        if (n === null || !vectors[direction]) { scope.message = 'Força inválida: use valores de 1 a 30.'; return; }
        var code = 'local id=(v.data.refNodes and v.data.refNodes[0].cid) or 0; local vel=obj:getClusterVelocityWithoutWheels(id)+' + vectors[direction] + '*' + n + '; if vel:length()>80 then vel=vel:normalized()*80 end; thrusters.applyVelocity(vel,0.3,id)';
        bngApi.engineLua('local car=getPlayerVehicle(0); if car then car:queueLuaCommand(' + JSON.stringify(code) + ') end');
        scope.message = 'Empurrão solicitado!';
      };
      scope.stopCar = function () {
        bngApi.engineLua('local car=getPlayerVehicle(0); if car then car:queueLuaCommand("thrusters.applyVelocity(vec3(0,0,0),0.3)") end');
        scope.message = 'Parada do carro solicitada.';
      };
      scope.setSpeed = function (value) {
        var n = finiteInRange(value, 0, 288);
        if (n === null) { scope.message = 'Velocidade inválida: use 0 a 288 km/h.'; return; }
        scope.targetSpeed = n;
        var code = 'thrusters.applyVelocity(obj:getDirectionVector()*' + (n / 3.6) + ',0.5)';
        bngApi.engineLua('local car=getPlayerVehicle(0); if car then car:queueLuaCommand(' + JSON.stringify(code) + ') end');
        scope.message = 'Velocidade-alvo solicitada: ' + n + ' km/h na direção do carro.';
      };
      scope.setAI = function (mode) {
        if (mode !== 'traffic' && mode !== 'stop') return;
        bngApi.engineLua('local car=getPlayerVehicle(0); if car then car:queueLuaCommand(' + JSON.stringify('ai.setMode("' + mode + '")') + ') end');
        scope.message = mode === 'traffic' ? 'IA de trânsito solicitada para o veículo atual; use em vias com navegação.' : 'Parada da IA solicitada para o veículo atual.';
      };
      scope.physicsPause = function (paused) {
        bngApi.engineLua('simTimeAuthority.pause(' + (paused ? 'true' : 'false') + ')');
        scope.message = paused ? 'Pausa solicitada. Use CONTINUAR para retomar.' : 'Retomada da simulação solicitada.';
      };
      scope.prepareChaos = function () {
        var seed = finiteInRange(scope.seed, 0, 2147483647);
        var level = finiteInRange(scope.intensity, 1, 5);
        if (seed === null || level === null || Math.floor(seed) !== seed || Math.floor(level) !== level) { scope.message = 'Seed deve ser um inteiro entre 0 e 2147483647.'; return; }
        var state = seed >>> 0;
        function pick(n) { state = (Math.imul(state, 1664525) + 1013904223) >>> 0; return state % n; }
        var gravities = [-9.81,-1.62,0,-15,-25];
        var rates = [1,0.5,0.25,0.1,0.05];
        var dirs = ['front','up','left','right','back'];
        var labels = {front:'para frente',up:'para cima',left:'para a esquerda',right:'para a direita',back:'para trás'};
        var g = gravities[pick(Math.min(level + 1, gravities.length))];
        var t = rates[pick(Math.min(level + 1, rates.length))];
        var d = dirs[pick(dirs.length)];
        var p = Math.min(30, 4 + level * 4 + pick(5));
        scope.chaos = {gravity:g, rate:t, direction:d, power:p, seed:seed, level:level,
          description:'Seed ' + seed + ' • gravidade ' + g + ' m/s² • tempo ' + t + 'x • empurrão ' + labels[d] + ' (' + p + ').'};
        scope.message = 'Plano preparado. Leia e clique em EXECUTAR CAOS.';
      };
      scope.runChaos = function () {
        var c = scope.chaos;
        if (!c) { scope.message = 'Prepare o caos antes de executar.'; return; }
        scope.applyGravity(c.gravity); scope.applyRate(c.rate); scope.push(c.direction, c.power);
        scope.message = 'Caos da seed ' + c.seed + ' solicitado!';
      };
      scope.nextChallenge = function (delta) {
        scope.challengeIndex = (scope.challengeIndex + delta + scope.challenges.length) % scope.challenges.length;
      };
      scope.preset = function (name) {
        scope.reset();
        if (name === 'foguete') scope.push('front', 25);
        if (name === 'lua') { scope.applyGravity(-1.62); scope.push('up', 12); }
        if (name === 'ovni') { scope.applyGravity(0); scope.push('up', 8); }
        if (name === 'meteoro') { scope.applyGravity(-20); scope.push('down', 20); }
        if (name === 'pipoca') scope.push('up', 25);
        if (name === 'cinema') { scope.applyRate(0.15); scope.push('front', 20); }
        scope.message = 'Modo ' + name.toUpperCase() + ' solicitado!';
      };
      scope.reset = function () {
        scope.applyGravity(-9.81);
        scope.applyRate(1);
        scope.message = 'Gravidade terrestre e tempo normal solicitados.';
      };
    }
  };
}]);
