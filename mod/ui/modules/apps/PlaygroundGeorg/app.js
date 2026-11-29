angular.module('beamng.apps').directive('playgroundGeorg', ['$http', '$interval', function ($http, $interval) {
  return {
    templateUrl: '/ui/modules/apps/PlaygroundGeorg/app.html',
    replace: true, restrict: 'EA', scope: true,
    link: function (scope, element) {
      var VERSION = '1.1.0';
      var BASE = '/ui/modules/apps/PlaygroundGeorg/';
      var KEYS = {records: 'playgroundGeorg.records.v1', exp: 'playgroundGeorg.expRecords.v1', layout: 'playgroundGeorg.layout.v1',
        chaos: 'playgroundGeorg.chaos.v1', settings: 'playgroundGeorg.settings.v1'};
      function load(key, fallback) { try { var v = JSON.parse(window.localStorage.getItem(key)); return v === null || v === undefined ? fallback : v; } catch (_) { return fallback; } }
      function save(key, value) { try { window.localStorage.setItem(key, JSON.stringify(value)); } catch (_) {} }

      // ---- Idiomas: pt (fonte), en, es -----------------------------------------------------------------
      // O painel é escrito em português. Para en/es, um tradutor troca as frases do DOM (texto e title,
      // placeholder, aria-label) usando ui.<lang>.json, inclusive mensagens montadas com números pela Lua.
      // As fichas e o manual vêm de arquivos próprios por idioma.
      var LANG_KEY = 'playgroundGeorg.lang.v1';
      scope.langs = [{id: 'pt', name: 'Português'}, {id: 'en', name: 'English'}, {id: 'es', name: 'Español'}];
      scope.lang = load(LANG_KEY, null);
      // orig: nó -> texto original em português; out: nó -> o que o tradutor escreveu (para não reprocessar).
      var i18n = {dict: null, rx: null, orig: new WeakMap(), out: new WeakMap(), attrOrig: new WeakMap(), observer: null};
      function escRx(s) { return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); }
      function buildRx(dict) {
        var keys = Object.keys(dict).filter(function (k) { return k && dict[k] && dict[k] !== k; })
          .sort(function (a, b) { return b.length - a.length; });
        if (!keys.length) return null;
        try { return new RegExp('(^|[^\\p{L}\\p{N}])(' + keys.map(escRx).join('|') + ')(?=$|[^\\p{L}\\p{N}])', 'gu'); }
        catch (_) { return new RegExp('(^|[^A-Za-zÀ-ú0-9])(' + keys.map(escRx).join('|') + ')(?=$|[^A-Za-zÀ-ú0-9])', 'g'); }
      }
      function tr(text) {
        if (!i18n.rx || !text || !/[A-Za-zÀ-ú]/.test(text)) return text;
        var t = text.trim();
        if (i18n.dict[t]) return text.replace(t, i18n.dict[t]);
        i18n.rx.lastIndex = 0;
        return text.replace(i18n.rx, function (_, pre, k) { return pre + i18n.dict[k]; });
      }
      scope.tr = tr;
      var ATTRS = ['title', 'placeholder', 'aria-label'];
      // Traduz um nó a partir do original em português. Se o Angular reescreveu o texto (valor diferente do
      // que o tradutor deixou), o novo valor passa a ser o original. Com i18n.rx nulo, restaura o português.
      function translateNode(node) {
        if (node.nodeType === 3) {
          if (node.parentElement && node.parentElement.closest && node.parentElement.closest('[translate="no"]')) return;
          var v = node.nodeValue;
          var orig = i18n.out.get(node) === v ? i18n.orig.get(node) : v;
          if (orig === undefined) orig = v;
          var res = tr(orig);
          i18n.orig.set(node, orig); i18n.out.set(node, res);
          if (res !== v) node.nodeValue = res;
          return;
        }
        if (node.nodeType !== 1 || node.tagName === 'SCRIPT' || node.tagName === 'STYLE' || node.tagName === 'TEXTAREA') return;
        if (node.getAttribute('translate') === 'no') return;   // nomes vindos do jogo (já no idioma do jogo)
        var ao = i18n.attrOrig.get(node) || {};
        ATTRS.forEach(function (a) {
          var v = node.getAttribute(a);
          if (!v) return;
          var rec = ao[a];
          var orig = rec && rec.out === v ? rec.orig : v;
          var res = tr(orig);
          ao[a] = {orig: orig, out: res};
          if (res !== v) node.setAttribute(a, res);
        });
        i18n.attrOrig.set(node, ao);
        for (var c = node.firstChild; c; c = c.nextSibling) translateNode(c);
      }
      function startTranslator() {
        var root = element[0];
        if (i18n.observer) { i18n.observer.disconnect(); i18n.observer = null; }
        translateNode(root);   // com rx nulo, devolve os originais em português
        if (!i18n.rx || typeof MutationObserver !== 'function') return;
        i18n.observer = new MutationObserver(function (list) {
          list.forEach(function (m) {
            if (m.type === 'characterData') translateNode(m.target);
            else if (m.type === 'attributes') translateNode(m.target);
            else for (var i = 0; i < m.addedNodes.length; i++) translateNode(m.addedNodes[i]);
          });
        });
        i18n.observer.observe(root, {subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ATTRS});
      }
      function applyLang(lang) {
        scope.lang = lang;
        scope.decimal = lang === 'en' ? '.' : ',';
        loadData(lang);
        if (lang === 'pt') {
          i18n.dict = null; i18n.rx = null;
          setTimeout(startTranslator, 0);
          return;
        }
        $http.get(BASE + 'data/ui.' + lang + '.json').then(function (res) {
          if (scope.lang !== lang) return;
          i18n.dict = res.data || {};
          i18n.rx = buildRx(i18n.dict);
          setTimeout(startTranslator, 0);
        }, function () { i18n.dict = null; i18n.rx = null; });
      }
      scope.setLang = function (lang) {
        if (!lang || lang === scope.lang) return;
        save(LANG_KEY, lang);
        applyLang(lang);
      };
      scope.$on('$destroy', function () { if (i18n.observer) i18n.observer.disconnect(); });

      // ---- Ponte com o motor (GE Lua) ------------------------------------------------------------------
      function toLua(v) {
        if (v === null || v === undefined) return 'nil';
        if (typeof v === 'number') return isFinite(v) ? String(v) : 'nil';
        if (typeof v === 'boolean') return v ? 'true' : 'false';
        if (typeof v === 'string') return JSON.stringify(v);
        if (Array.isArray(v)) return '{' + v.map(toLua).join(',') + '}';
        var parts = [];
        Object.keys(v).forEach(function (k) {
          if (v[k] === undefined || typeof v[k] === 'function' || k.charAt(0) === '$') return;
          parts.push((/^[A-Za-z_][A-Za-z0-9_]*$/.test(k) ? k : '[' + JSON.stringify(k) + ']') + '=' + toLua(v[k]));
        });
        return '{' + parts.join(',') + '}';
      }
      scope.toLua = toLua;
      function lua(cmd) { bngApi.engineLua(cmd); }
      // Toda chamada é protegida: se a extensão ainda não carregou (ou foi descarregada), nada quebra no log.
      function call(mod, fn) {
        var args = Array.prototype.slice.call(arguments, 2).map(toLua).join(',');
        var target = mod + '.' + fn;
        lua('if ' + mod + ' and ' + target + ' then ' + target + '(' + args + ') end');
      }
      var LAB = 'playgroundGeorgLab', SES = 'playgroundGeorg_session', SCN = 'playgroundGeorg_scenes',
        CAT = 'playgroundGeorg_catalog', POW = 'playgroundGeorg_powers', AI = 'playgroundGeorg_ai';

      // ---- Estado geral --------------------------------------------------------------------------------
      scope.version = VERSION;
      // Números com o separador decimal do idioma (vírgula em pt/es, ponto em en).
      scope.decimal = ',';
      scope.br = function (n, d) { n = Number(n); if (!isFinite(n)) return '–'; return n.toFixed(d === undefined ? 1 : d).replace('.', scope.decimal); };
      scope.brv = function (n) { n = Number(n); if (!isFinite(n)) return '–'; return Math.round(n) === n ? String(n) : n.toFixed(1).replace('.', scope.decimal); };
      scope.view = 'home';
      scope.session = {};
      scope.message = 'Bem-vindo! Escolha uma brincadeira.';
      scope.routes = [
        {id: 'home', icon: '⌂', name: 'Início'}, {id: 'biblioteca', icon: '📚', name: 'Biblioteca'},
        {id: 'caixa', icon: '🧸', name: 'Brinquedos'}, {id: 'lab', icon: '🎯', name: 'Missões'},
        {id: 'poderes', icon: '⚡', name: 'Poderes'}, {id: 'universo', icon: '🌍', name: 'Universo'},
        {id: 'ia', icon: '🤖', name: 'IA'}, {id: 'caos', icon: '🎲', name: 'Caos'},
        {id: 'manual', icon: '📖', name: 'Manual'}, {id: 'ajustes', icon: '⚙', name: 'Ajustes'}
      ];
      scope.go = function (view) { if (!scope.busy()) scope.view = view; };
      scope.busy = function () {
        var p = scope.scene && scope.scene.phase;
        return scope.lab.phase === 'running' || p === 'building' || p === 'settling' || p === 'running';
      };

      // ---- Missões (0.4, preservadas) ------------------------------------------------------------------
      scope.missions = [
        {id: 'moon', name: 'Salto da Lua', goal: 'Chegue a 10 m', target: 10, metric: 'Altura máxima', hint: 'Escolha o impulso. O carro salta sozinho. Qual ajuste chega mais perto dos 10 metros?', action: ''},
        {id: 'brakes', name: 'Freio de precisão', goal: 'Estacione nos 40 m', target: 40, metric: 'Distância da largada', hint: 'Comece em uma reta livre. O carro arranca sozinho. Aperte o freio para tentar parar a 40 metros da largada.', action: 'Frear agora'},
        {id: 'lift', name: 'Elevador invertido', goal: 'Encoste nos 12 m', target: 12, metric: 'Altura máxima', hint: 'A gravidade vai puxar para cima. Solte o elevador antes dos 12 metros. O carro ainda sobe um pouco!', action: 'Soltar o elevador'}
      ];
      scope.mission = scope.missions[0];
      scope.f = {launchSpeed: 6, power: 12, targetSpeed: 100, gravity: -9.81, rate: 1};
      scope.setLaunch = function (v) { scope.f.launchSpeed = v; };
      scope.lab = {phase: 'connecting'};
      scope.records = load(KEYS.records, {}) || {};
      scope.trace = [];
      scope.choose = function (mission) { if (scope.lab.phase !== 'running') scope.mission = mission; };
      scope.startLab = function () {
        var speed = [5, 6, 7].indexOf(scope.f.launchSpeed) >= 0 ? scope.f.launchSpeed : 6;
        call(LAB, 'start', scope.mission.id, speed);
      };
      scope.actLab = function () { call(LAB, 'action'); };
      scope.cancelLab = function () { call(LAB, 'cancel'); };
      scope.$on('PlaygroundGeorgLab', function (_, data) {
        scope.$evalAsync(function () {
          scope.lab = data || {phase: 'idle'};
          if (data.phase === 'done' && Array.isArray(data.samples)) {
            var ceiling = Math.max.apply(null, data.samples.concat([1]));
            scope.trace = data.samples.map(function (s) { return Math.max(3, Math.round(100 * s / ceiling)); });
          } else { scope.trace = []; }
          if (data.phase === 'running') {
            scope.mission = scope.missions.filter(function (m) { return m.id === data.kind; })[0] || scope.mission;
            if (scope.view !== 'exp') scope.view = 'lab';
          }
          if (data.phase === 'done' && isFinite(data.errorM)) {
            var best = scope.records[data.kind];
            if (best === undefined || data.errorM < best) { scope.records[data.kind] = data.errorM; save(KEYS.records, scope.records); }
          }
        });
      });

      // ---- Sessão, ajustes e emergência --------------------------------------------------------------------
      scope.settings = angular.extend({maxObjects: 24, perfMode: false, experimental: false, heavyThreshold: 12, maxImpulse: 30}, load(KEYS.settings, {}));
      scope.applySettings = function () {
        var s = scope.settings;
        s.maxObjects = Math.max(1, Math.min(60, Math.round(Number(s.maxObjects) || 24)));
        s.heavyThreshold = Math.max(2, Math.min(60, Math.round(Number(s.heavyThreshold) || 12)));
        s.maxImpulse = Math.max(1, Math.min(60, Math.round(Number(s.maxImpulse) || 30)));
        save(KEYS.settings, s);
        call(SES, 'configure', s);
      };
      scope.askExperimental = function () {
        if (scope.settings.experimental) { scope.settings.experimental = false; scope.applySettings(); return; }
        scope.confirmExperimental = true;
      };
      scope.cancelExperimental = function () { scope.confirmExperimental = false; };
      scope.enableExperimental = function () { scope.settings.experimental = true; scope.confirmExperimental = false; scope.applySettings(); };
      scope.emergency = function () { call(SES, 'emergency'); scope.message = 'Tudo parado. Efeitos desligados e ajustes do mod restaurados.'; };
      scope.cleanAll = function () { call(SES, 'cleanAll'); scope.message = 'Todos os objetos criados pelo mod foram removidos.'; };
      scope.$on('PlaygroundGeorgSession', function (_, d) { scope.$evalAsync(function () { scope.session = d || {}; }); });

      // ---- Biblioteca de experiências ----------------------------------------------------------------------
      scope.library = {list: [], mechanics: {}, loaded: false};
      scope.filter = {text: '', mechanic: '', difficulty: '', mode: ''};
      scope.expRecords = load(KEYS.exp, {}) || {};
      // Fichas e manual no idioma escolhido (mesmos IDs e cenas em todos os idiomas).
      function loadData(lang) {
        var sfx = lang === 'en' || lang === 'es' ? '.' + lang : '';
        $http.get(BASE + 'data/experiencias' + sfx + '.json').then(function (res) {
          if (scope.lang !== lang) return;
          scope.library.list = res.data.experiencias || [];
          scope.library.mechanics = res.data.mecanicas || {};
          scope.library.loaded = true;
          if (scope.exp) {
            var same = scope.library.list.filter(function (e) { return e.id === scope.exp.id; })[0];
            if (same) scope.exp = same;
          }
        }, function () { scope.library.error = 'Não foi possível ler a biblioteca local.'; });
        $http.get(BASE + 'data/manual' + sfx + '.json').then(function (res) {
          if (scope.lang !== lang) return;
          scope.manual.list = res.data.artigos || [];
          var actions = [];
          scope.manual.list.forEach(function (a) { (a.acoes || []).forEach(function (x) { if (actions.indexOf(x) < 0) actions.push(x); }); });
          call(SES, 'keys', actions);
        });
      }
      function norm(s) { return String(s || '').toLowerCase().normalize ? String(s || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '') : String(s || '').toLowerCase(); }
      scope.filteredLibrary = function () {
        var f = scope.filter, q = norm(f.text);
        return scope.library.list.filter(function (e) {
          if (f.mechanic && e.mecanica !== f.mechanic) return false;
          if (f.difficulty && String(e.dificuldade) !== String(f.difficulty)) return false;
          if (f.mode && !(e.modos && e.modos[f.mode])) return false;
          if (!q) return true;
          return norm(e.nome + ' ' + e.id + ' ' + (e.materiais || []).join(' ') + ' ' + e.objetivo + ' ' + (scope.materialNames((e.materiais || [])))).indexOf(q) >= 0;
        });
      };
      scope.countMode = function (mode) { return scope.library.list.filter(function (e) { return e.modos && e.modos[mode]; }).length; };
      scope.stars = function (n) { return new Array((n || 0) + 1).join('★') + new Array(6 - (n || 0)).join('☆'); };
      scope.materialNames = function (keys) {
        return (keys || []).map(function (k) { var it = scope.catalogIndex[k]; return it ? it.name : k; }).join(', ');
      };
      scope.preview = function (key) { return '/vehicles/' + key + '/default.jpg'; };

      // ---- Cartão da experiência e motor de cenas -----------------------------------------------------------
      scope.exp = null; scope.work = null; scope.scene = {phase: 'idle'}; scope.teach = false;
      function clone(o) { return JSON.parse(JSON.stringify(o)); }
      scope.openExp = function (e) {
        if (scope.busy()) return;
        if (scope.scene.phase === 'done' || scope.scene.phase === 'ready' || scope.scene.phase === 'preview') call(SCN, 'clear');
        scope.exp = e; scope.work = e.cena ? clone(e.cena) : null; scope.teach = false;
        scope.scene = {phase: 'idle'}; scope.view = 'exp';
        if (e.missao) scope.mission = scope.missions.filter(function (m) { return m.id === e.missao; })[0] || scope.mission;
      };
      scope.openById = function (id) { var e = scope.library.list.filter(function (x) { return x.id === id; })[0]; if (e) scope.openExp(e); };
      scope.quickBowling = function () { scope.openById('pg-001'); if (scope.exp) scope.prepareExp('execute'); };
      function getPath(o, path) { return path.split('.').reduce(function (a, k) { return a ? a[k] : undefined; }, o); }
      function setPath(o, path, value) {
        var keys = path.split('.'), last = keys.pop(), cur = o;
        keys.forEach(function (k) { if (!cur[k] || typeof cur[k] !== 'object') cur[k] = {}; cur = cur[k]; });
        cur[last] = value;
      }
      scope.varValue = function (v) {
        var val = getPath(scope.work || {}, v.campo);
        if (val === undefined && v.campo === 'gravity') return -9.81;
        if (val === undefined && v.campo === 'time') return 1;
        if (val === undefined && v.campo === 'effectPower') return 1;
        return val;
      };
      scope.setVar = function (v, value) {
        if (!scope.work || scope.busy()) return;
        setPath(scope.work, v.campo, value);
        scope.changed = v.nome;
        if (scope.scene.phase === 'preview' || scope.scene.phase === 'done' || scope.scene.phase === 'ready') {
          call(SCN, 'clear'); scope.scene = {phase: 'idle'};
        }
      };
      scope.optionLabel = function (v, o) {
        if (typeof o === 'string') { var it = scope.catalogIndex[o]; return it ? it.name : o; }
        var txt = String(o).replace('.', ',');
        return txt + (v.unidade ? ' ' + v.unidade : '');
      };
      scope.prepareExp = function (mode) {
        var e = scope.exp;
        if (!e || !e.cena || scope.busy()) return;
        if (!(e.modos && e.modos[mode])) return;
        var spec = clone(scope.work);
        spec.id = e.id; spec.name = e.nome; spec.mode = mode;
        scope.pendingMode = mode;
        scope.scene = {phase: 'asking'};
        call(SCN, 'prepare', spec);
      };
      scope.toggleTeach = function () { scope.teach = !scope.teach; };
      scope.build = function (confirmed) { call(SCN, 'build', confirmed === true); };
      scope.launch = function () { call(SCN, 'launch'); };
      scope.replay = function () { scope.changed = null; call(SCN, 'replay'); };
      scope.cancelScene = function () { call(SCN, 'cancel'); };
      scope.clearScene = function () { call(SCN, 'clear'); };
      scope.$on('PlaygroundGeorgScene', function (_, d) {
        scope.$evalAsync(function () {
          d = d || {phase: 'idle'};
          // Uma cena de outra experiência não deve aparecer no cartão aberto.
          var known = d.id && scope.library.list.some(function (x) { return x.id === d.id; });
          if (d.id && !known && d.id.indexOf('caos') !== 0 && scope.view === 'exp') return;
          var prev = scope.scene || {};
          scope.scene = d;
          if (d.phase === 'preview' && !d.needsConfirm && scope.autoBuild && !d.heavy) { scope.autoBuild = false; scope.build(false); }
          // Cena iniciada fora do cartão (outra aba ou outra sessão do painel): abre a ficha certa, nunca uma tela vazia.
          var match = d.id && scope.library.list.filter(function (x) { return x.id === d.id; })[0];
          if (match && (!scope.exp || scope.exp.id !== match.id) && d.phase !== 'idle') { scope.exp = match; scope.work = match.cena ? clone(match.cena) : null; }
          if (d.phase === 'running' && match && scope.view !== 'exp') scope.view = 'exp';
          if (d.phase === 'done') {
            scope.sceneTrace = (d.samples || []).length ? (function () {
              var ceil = Math.max.apply(null, d.samples.concat([1]));
              return d.samples.map(function (s) { return Math.max(3, Math.round(100 * s / ceil)); });
            })() : [];
            var e = scope.exp;
            if (e && e.id === d.id && isFinite(d.value)) {
              var lower = e.cena && e.cena.lowerIsBetter;
              var best = scope.expRecords[d.id];
              var counts = lower || d.value > 0;
              if (counts && (best === undefined || (lower ? d.value < best : d.value > best))) {
                scope.expRecords[d.id] = d.value; save(KEYS.exp, scope.expRecords); scope.newRecord = true;
              } else { scope.newRecord = false; }
            }
          }
          if (prev.phase === 'running' && d.phase !== 'running') scope.changed = null;
        });
      });
      scope.unitOf = function () { return (scope.scene && scope.scene.unit) || (scope.work && scope.work.unit) || ''; };
      scope.previewBox = function () {
        var pts = (scope.scene && scope.scene.points) || [];
        var maxF = 10, maxS = 3;
        pts.forEach(function (p) { maxF = Math.max(maxF, p.f + 2); maxS = Math.max(maxS, Math.abs(p.s) + 2); });
        return {maxF: maxF, maxS: maxS};
      };
      scope.dotX = function (p) { var b = scope.previewBox(); return 50 + (p.s / b.maxS) * 44; };
      scope.dotY = function (p) { var b = scope.previewBox(); return 92 - (p.f / b.maxF) * 84; };
      scope.sceneHint = function () {
        var s = scope.scene || {}, e = scope.exp || {};
        if (s.phase === 'ready') return s.mode === 'prepare' ? 'Sua vez! Dirija: a medição começa quando o carro andar.' : 'Prontinho! Lançando…';
        if (s.phase === 'running') return (scope.pendingMode === 'prepare') ? 'Dirija! Encerrar fica aqui embaixo.' : 'Observe! Medindo ao vivo.';
        return '';
      };
      scope.suggestion = function () {
        var e = scope.exp;
        if (!e || !e.variaveis || !e.variaveis.length) return null;
        return e.variaveis[0];
      };

      // ---- Caixa de brinquedos (catálogo real) ------------------------------------------------------------
      scope.catalog = {items: [], counts: {}, categories: {}, total: 0};
      scope.catalogIndex = {};
      scope.toy = {category: 'destrutiveis', text: '', selected: null, note: '', limit: 40};
      scope.refreshCatalog = function () { call(CAT, 'list'); };
      scope.$on('PlaygroundGeorgCatalog', function (_, d) {
        scope.$evalAsync(function () {
          scope.catalog = d || scope.catalog;
          scope.catalogIndex = {};
          (scope.catalog.items || []).forEach(function (it) { scope.catalogIndex[it.key] = it; });
          buildCategories();
          if (scope.chaosPlan && scope.chaosPlan.fingerprint && scope.catalog.fingerprint && scope.chaosPlan.fingerprint !== scope.catalog.fingerprint) {
            scope.chaosStale = true;
          }
        });
      });
      scope.toyItems = function () {
        var q = norm(scope.toy.text);
        return (scope.catalog.items || []).filter(function (it) {
          if (!q && scope.toy.category && it.category !== scope.toy.category) return false;
          return !q || norm(it.name + ' ' + it.key + ' ' + (it.brand || '')).indexOf(q) >= 0;
        }).slice(0, scope.toy.limit);
      };
      var categoryCache = [];
      scope.categoryList = function () { return categoryCache; };
      function buildCategories() {
        categoryCache = Object.keys(scope.catalog.categories || {}).map(function (k) { return {id: k, name: scope.catalog.categories[k], n: (scope.catalog.counts || {})[k] || 0}; });
      }
      scope.pickToy = function (it) { scope.toy.selected = it; };
      scope.spawnToy = function () { if (scope.toy.selected) call(CAT, 'spawn', scope.toy.selected.key, null, 8); };
      scope.duplicateToy = function (id) { call(CAT, 'duplicate', id); };
      scope.removeToy = function (id) { call(CAT, 'remove', id); };
      scope.removeAllToys = function () { call(CAT, 'removeAll'); };
      scope.$on('PlaygroundGeorgToybox', function (_, d) { scope.$evalAsync(function () { scope.toy.note = d.note; }); });

      // ---- Poderes e universo ---------------------------------------------------------------------------------
      scope.speedReport = null;
      scope.presets = [
        {id: 'foguete', icon: '🚀', name: 'Foguete', tip: 'Empuxo para a frente por 3 s.'},
        {id: 'ovni', icon: '🛸', name: 'OVNI', tip: 'Gravidade zero e um pulinho.'},
        {id: 'heroi', icon: '🦸', name: 'Super-Herói', tip: 'Gravidade fraca e voo para a frente.'},
        {id: 'sabonete', icon: '🧼', name: 'Sabonete', tip: 'Chão escorregadio (atrito 15%).'},
        {id: 'pipoca', icon: '🍿', name: 'Pipoca', tip: 'Um pulo enorme.'},
        {id: 'meteorito', icon: '☄', name: 'Meteorito', tip: 'Gravidade extrema e pulo.'},
        {id: 'tornado', icon: '🌪', name: 'Tornado', tip: 'Sobe e gira descontrolado.'},
        {id: 'luz', icon: '💡', name: 'Vel. da Luz', tip: '1.000 km/h (modo experimental).'},
        {id: 'papel', icon: '📄', name: 'Carro de Papel', tip: 'Solta todas as peças.'},
        {id: 'caos', icon: '🎲', name: 'Caos Absoluto', tip: 'Gera e executa um caos nível 4.'}
      ];
      scope.preset = function (p) {
        if (p.id === 'caos') { scope.chaos.level = 4; scope.chaos.seed = Math.floor(Math.random() * 2147483646) + 1; scope.prepareChaos(); scope.view = 'caos'; return; }
        call(POW, 'preset', p.id);
      };
      function finiteInRange(value, min, max) {
        var n = Number(value);
        return value !== null && value !== '' && isFinite(n) && n >= min && n <= max ? n : null;
      }
      scope.push = function (dir) {
        var n = finiteInRange(scope.f.power, 1, scope.settings.maxImpulse);
        if (n === null) { scope.message = 'Força inválida: use 1 a ' + scope.settings.maxImpulse + '.'; return; }
        call(POW, 'impulse', dir, n);
      };
      scope.speedCap = function () { return scope.settings.experimental ? 5000 : 288; };
      scope.setSpeed = function (value) {
        var n = finiteInRange(value, 0, scope.speedCap());
        if (n === null) { scope.message = 'Velocidade inválida: use 0 a ' + scope.speedCap() + ' km/h.'; return; }
        scope.f.targetSpeed = n; scope.speedReport = {requested: n};
        call(POW, 'setSpeed', n);
      };
      scope.powerCall = function (fn, arg) { if (arg === undefined) call(POW, fn); else call(POW, fn, arg); };
      scope.applyGravity = function (value) {
        var n = finiteInRange(value, -30, 10);
        if (n === null) { scope.message = 'Gravidade inválida: use valores entre -30 e 10.'; return; }
        scope.f.gravity = n; call(POW, 'gravity', n);
      };
      scope.applyRate = function (value) {
        var n = finiteInRange(value, 0.01, 1);
        if (n === null) { scope.message = 'Tempo inválido: use valores entre 0,01 e 1.'; return; }
        scope.f.rate = n; call(POW, 'time', n);
      };
      scope.physicsPause = function (on) { call(POW, 'pause', on === true); };
      scope.reset = function () { call(POW, 'earth'); scope.f.gravity = -9.81; scope.f.rate = 1; };
      scope.$on('PlaygroundGeorgPower', function (_, d) {
        scope.$evalAsync(function () {
          if (d.note) scope.message = d.note;
          if (d.kind === 'speed') scope.speedReport = d;
        });
      });

      // ---- IA --------------------------------------------------------------------------------------------------
      scope.aiState = {list: [], picked: {}, target: null, mode: 'chase', note: ''};
      scope.refreshVehicles = function () { call(CAT, 'vehicles'); };
      scope.$on('PlaygroundGeorgVehicles', function (_, d) {
        scope.$evalAsync(function () {
          scope.aiState.list = (d.list || []).filter(function (v) { return v.drivable; });
          if (!scope.aiState.target) scope.aiState.target = d.player;
        });
      });
      scope.aiModes = [{id: 'chase', name: 'Perseguir'}, {id: 'flee', name: 'Fugir'}, {id: 'follow', name: 'Seguir'}, {id: 'random', name: 'Passear*'}, {id: 'stop', name: 'Parar'}];
      scope.aiGo = function (mode) {
        var ids = Object.keys(scope.aiState.picked).filter(function (k) { return scope.aiState.picked[k]; }).map(Number);
        call(AI, 'command', ids, mode, Number(scope.aiState.target) || null);
      };
      scope.aiRelease = function () { call(AI, 'release'); };
      scope.playerAI = function (mode) { call(AI, 'playerAI', mode); };
      scope.$on('PlaygroundGeorgAI', function (_, d) { scope.$evalAsync(function () { scope.aiState.note = d.note; scope.message = d.note; }); });

      // ---- Gerador de caos (determinístico: seed + versão + catálogo) ------------------------------------------
      var CHAOS_VERSION = 'caos-1.0';
      var LEVELS = ['', 'Tranquilo', 'Bagunça', 'Loucura', 'Apocalipse', 'Experimental'];
      scope.levels = [1, 2, 3, 4, 5].map(function (n) { return {n: n, name: LEVELS[n]}; });
      var saved = load(KEYS.chaos, null);
      scope.chaos = {seed: saved ? saved.seed : 12345, level: saved ? saved.level : 2};
      scope.chaosPlan = saved && saved.version === CHAOS_VERSION ? saved.plan : null;
      var PROPS = ['barrels', 'ball', 'cardboard_box', 'cones', 'dino', 'fridge', 'haybale', 'metal_box', 'piano', 'tirestacks', 'trafficbarrel', 'woodcrate'];
      var CARS = ['autobello', 'covet'];
      var NAMES = {barrels: 'barris', ball: 'bolas gigantes', cardboard_box: 'caixas de papelão', cones: 'cones', dino: 'dinossauros', fridge: 'geladeiras',
        haybale: 'fardos de feno', metal_box: 'caixas de metal', piano: 'pianos', tirestacks: 'pilhas de pneus', trafficbarrel: 'barris de trânsito',
        woodcrate: 'caixotes', autobello: 'carrinhos Autobello', covet: 'carros Covet'};
      var PATTERN_TXT = {rain: 'caem do céu como chuva', scatter: 'espalhados pelo chão', ring: 'em roda', triangle: 'em triângulo de boliche', grid: 'empilhados num muro', line: 'em fila'};
      var EFFECT_TXT = {tornado: 'um tornado gira tudo', vortex: 'um vórtice puxa tudo para o centro', shockwave: 'uma onda de choque explode do seu carro', repel: 'um campo empurra tudo para fora', catapult: 'tudo é catapultado'};
      function rng(seed) {
        var state = Math.max(1, Math.min(2147483646, Math.floor(seed)));
        return function () { state = (state * 48271) % 2147483647; return state / 2147483647; };
      }
      function pick(r, arr) { return arr[Math.floor(r() * arr.length) % arr.length]; }
      scope.chaosInputsChanged = function () {
        var p = scope.chaosPlan;
        return p && (Number(scope.chaos.seed) !== p.seed || Number(scope.chaos.level) !== p.level);
      };
      scope.prepareChaos = function () {
        var seed = finiteInRange(scope.chaos.seed, 1, 2147483646);
        var level = finiteInRange(scope.chaos.level, 1, 5);
        if (seed === null || level === null || Math.floor(seed) !== seed || Math.floor(level) !== level) {
          scope.chaosError = 'A seed deve ser um número inteiro entre 1 e 2147483646.'; return;
        }
        scope.chaosError = null;
        var avail = function (k) { return !scope.catalog.total || !!scope.catalogIndex[k]; };
        var props = PROPS.filter(avail), cars = CARS.filter(avail);
        if (!props.length) { scope.chaosError = 'Nenhum objeto conhecido instalado.'; return; }
        var r = rng(seed * 7 + level);
        var gravities = [[-9.81, -1.62], [-9.81, -1.62, 0], [-1.62, 0, -15, 3], [0, -25, 3, -15], [0, 5, -30]][level - 1];
        var rates = [[1], [1, 0.5], [0.5, 0.25, 1], [0.25, 0.1], [0.1, 0.05]][level - 1];
        var effects = [[null], [null, 'shockwave'], ['tornado', 'vortex', 'shockwave', 'repel'], ['tornado', 'vortex', 'shockwave', 'catapult'], ['tornado', 'catapult']][level - 1];
        var pool = level >= 4 && cars.length ? props.concat(cars) : props;
        var material = pick(r, pool);
        var isCar = CARS.indexOf(material) >= 0;
        var pattern = pick(r, ['rain', 'scatter', 'ring', 'triangle', 'grid', 'line']);
        var count = [3, 5, 8, 10, 12][level - 1] + Math.floor(r() * [3, 4, 5, 7, 9][level - 1]);
        if (isCar) count = Math.min(count, 6);
        count = Math.min(count, scope.settings.maxObjects);
        var speed = [30, 40, 60, 100, 150][level - 1] + Math.floor(r() * [20, 30, 60, 100, 138][level - 1]);
        speed = Math.min(speed, scope.speedCap());
        var plan = {
          seed: seed, level: level, version: CHAOS_VERSION, fingerprint: scope.catalog.fingerprint || null,
          gravity: pick(r, gravities), time: pick(r, rates), effect: pick(r, effects), material: material, pattern: pattern,
          count: count, speed: speed, cars: isCar ? count : 0
        };
        plan.buildSeconds = Math.round((isCar ? count * 1.3 : count * 0.16) + 0.4);
        plan.frameCost = Math.round((isCar ? count * 0.5 : count * 0.05) * 10) / 10;
        plan.heavy = isCar && count > 3 || count > scope.settings.heavyThreshold + 4;
        plan.lines = [
          count + ' ' + (NAMES[material] || material) + ' ' + PATTERN_TXT[pattern] + ';',
          'gravidade ' + String(plan.gravity).replace('.', ',') + ' m/s²' + (plan.gravity > 0 ? ' (para cima!)' : plan.gravity === 0 ? ' (flutuando)' : '') + ';',
          'tempo ' + Math.round(plan.time * 100) + '% da velocidade normal;',
          plan.effect ? EFFECT_TXT[plan.effect] + ';' : 'sem efeito extra;',
          'e o seu carro dispara a ' + speed + ' km/h!'
        ];
        plan.title = LEVELS[level] + ' · seed ' + seed;
        scope.chaosPlan = plan; scope.chaosStale = false;
        save(KEYS.chaos, {seed: seed, level: level, version: CHAOS_VERSION, plan: plan});
      };
      scope.chaosSpec = function (p) {
        var spec = {id: 'caos-' + p.seed + '-' + p.level, name: 'Caos ' + p.title, pattern: p.pattern, material: p.material,
          count: p.count, distance: 18, radius: 8, height: 18, cols: 4, spacing: 0.4, seed: p.seed, gravity: p.gravity, time: p.time,
          effect: p.effect || undefined, launch: {speed: p.speed}, measure: 'moved', duration: 10, mode: 'execute', unit: 'm'};
        if (p.effect === 'catapult') spec.launch = {speed: p.speed, up: 10, target: 'objects'};
        return spec;
      };
      scope.runChaos = function (confirmed) {
        var p = scope.chaosPlan;
        if (!p) { scope.chaosError = 'Prepare o caos antes de executar.'; return; }
        if (scope.chaosInputsChanged()) { scope.chaosError = 'Você mudou a seed ou a intensidade. Toque em PREPARAR CAOS para ver o novo plano.'; return; }
        if (p.heavy && !confirmed) { scope.chaosConfirm = true; return; }
        scope.chaosConfirm = false;
        scope.autoBuild = !p.heavy;
        scope.exp = null;
        call(SCN, 'prepare', scope.chaosSpec(p));
        if (p.heavy) setTimeout(function () { scope.build(true); }, 400);
      };
      scope.cancelChaosConfirm = function () { scope.chaosConfirm = false; };
      scope.newSeed = function () { scope.chaos.seed = Math.floor(Math.random() * 2147483646) + 1; scope.prepareChaos(); };

      // ---- Manual pesquisável -------------------------------------------------------------------------------
      scope.manual = {list: [], text: '', keys: {}};
      // Idioma inicial: o salvo pelo jogador ou, na primeira vez, o idioma do jogo (pt_BR, es_ES, en_US...).
      if (scope.lang) applyLang(scope.lang);
      else {
        // Começa em português (a biblioteca já fica pronta) e troca se o jogo estiver em outro idioma.
        applyLang('pt');
        var pick = function (code) {
          code = String(code || '').toLowerCase();
          var l = code.indexOf('pt') === 0 ? 'pt' : code.indexOf('es') === 0 ? 'es' : code ? 'en' : 'pt';
          if (l !== scope.lang && !load(LANG_KEY, null)) scope.$evalAsync(function () { applyLang(l); });
        };
        try { bngApi.engineLua('Lua:getSelectedLanguage()', pick); } catch (_) {}
      }
      scope.$on('PlaygroundGeorgKeys', function (_, d) { scope.$evalAsync(function () { scope.manual.keys = d || {}; }); });
      scope.keyName = function (action) {
        var k = scope.manual.keys[action];
        if (!k) return '(sem atalho)';
        return k.split(' ').map(function (p) { return p.length === 1 ? p.toUpperCase() : p.charAt(0).toUpperCase() + p.slice(1); }).join('+');
      };
      scope.manualText = function (a) { return a.texto.replace(/\{([A-Za-z_]+)\}/g, function (_, act) { return '[' + scope.keyName(act) + ']'; }); };
      scope.manualFiltered = function () {
        var q = norm(scope.manual.text);
        return scope.manual.list.filter(function (a) { return !q || norm(a.titulo + ' ' + a.categoria + ' ' + scope.manualText(a)).indexOf(q) >= 0; });
      };

      // ---- Painel: mover, redimensionar, minimizar (o jogo hospeda o app num overlay-item) ------------------
      scope.layout = angular.extend({min: false}, load(KEYS.layout, {}));
      function host() { var el = element[0]; return el.closest ? el.closest('.overlay-item') : null; }
      function sizeChain(w, h) {
        var item = host(); if (!item) return;
        var n = element[0].parentElement;
        while (n && n !== item) { n.style.width = w + 'px'; n.style.height = h + 'px'; n = n.parentElement; }
        item.style.width = w + 'px'; item.style.height = h + 'px';
      }
      function applyLayout() {
        var item = host(); if (!item) return;
        // Os apps do jogo (minimapa incluso) usam z-index 1; o painel fica à frente deles.
        item.style.zIndex = '30';
        var L = scope.layout;
        if (isFinite(L.left) && isFinite(L.top)) { item.style.left = L.left + 'px'; item.style.top = L.top + 'px'; }
        if (L.min) sizeChain(Math.max(300, L.width || element[0].offsetWidth), 58);
        else if (isFinite(L.width) && isFinite(L.height)) sizeChain(L.width, L.height);
        else {
          // Primeira abertura da 1.0: painel maior que o da 0.4, sem passar da tela.
          var r = item.getBoundingClientRect();
          sizeChain(Math.max(300, Math.min(520, window.innerWidth - r.left - 10)), Math.max(300, Math.min(760, window.innerHeight - r.top - 10)));
        }
      }
      // O minimapa do jogo é desenhado numa camada acima da interface; o painel desvia dele em vez de ficar por baixo.
      function avoidHudApps() {
        var item = host(); if (!item || scope.layout.min) return;
        var mini = document.querySelector('.minimap-container-wrapper');
        var miniItem = mini && mini.closest ? mini.closest('.overlay-item') : null;
        if (!miniItem || miniItem === item) return;
        var m = miniItem.getBoundingClientRect(), p = item.getBoundingClientRect();
        if (!m.width || !m.height) return;
        var overlapX = p.left < m.right && p.right > m.left, overlapY = p.top < m.bottom && p.bottom > m.top;
        if (!(overlapX && overlapY)) return;
        var room = m.top - 8 - p.top;
        if (room >= 300) { sizeChain(p.width, room); return; }
        // Pouco espaço acima do minimapa: o painel passa para a direita dele.
        var left = Math.min(window.innerWidth - p.width - 4, m.right + 8);
        item.style.left = Math.max(0, left) + 'px';
      }
      scope.avoidHudApps = avoidHudApps;
      function clampToScreen(v, size, max) { return Math.max(0, Math.min(max - Math.min(size, 80), v)); }
      scope.startDrag = function (ev, mode) {
        var item = host(); if (!item || ev.button !== 0) return;
        ev.preventDefault();
        item.style.zIndex = '30';
        var r = item.getBoundingClientRect(), sx = ev.clientX, sy = ev.clientY;
        function move(e) {
          if (mode === 'move') {
            scope.layout.left = clampToScreen(r.left + e.clientX - sx, r.width, window.innerWidth);
            scope.layout.top = clampToScreen(r.top + e.clientY - sy, r.height, window.innerHeight);
            item.style.left = scope.layout.left + 'px'; item.style.top = scope.layout.top + 'px';
          } else {
            scope.layout.width = Math.max(300, Math.min(window.innerWidth - r.left, r.width + e.clientX - sx));
            scope.layout.height = Math.max(300, Math.min(window.innerHeight - r.top, r.height + e.clientY - sy));
            sizeChain(scope.layout.width, scope.layout.height);
          }
        }
        function up() { document.removeEventListener('mousemove', move); document.removeEventListener('mouseup', up); save(KEYS.layout, scope.layout); avoidHudApps(); scope.$evalAsync(measure); }
        document.addEventListener('mousemove', move); document.addEventListener('mouseup', up);
      };
      scope.toggleMin = function () {
        var item = host();
        if (!scope.layout.min) {
          if (item) { scope.layout.width = item.offsetWidth; scope.layout.height = item.offsetHeight; }
          scope.layout.min = true;
        } else { scope.layout.min = false; }
        save(KEYS.layout, scope.layout);
        applyLayout();
      };
      scope.resetLayout = function () {
        var item = host();
        scope.layout = {min: false}; save(KEYS.layout, scope.layout);
        if (item) { item.style.left = ''; item.style.top = ''; sizeChain(520, 760); }
      };
      scope.wide = false; scope.tall = true;
      function measure() { var el = element[0]; scope.wide = el.offsetWidth >= 600; scope.compact = el.offsetWidth < 380 || el.offsetHeight < 420; }
      var sizer = $interval(measure, 800);
      setTimeout(function () { applyLayout(); avoidHudApps(); scope.$evalAsync(measure); }, 50);
      // O jogo pode montar o minimapa depois do painel (ex.: ao trocar de mapa).
      setTimeout(avoidHudApps, 2500);

      // ---- Conexão --------------------------------------------------------------------------------------------
      scope.connectLab = function () {
        lua('extensions.load("playgroundGeorgLab")');
        call(LAB, 'status');
        call(SES, 'configure', scope.settings);
        call(SCN, 'status');
        call(CAT, 'list');
        call(CAT, 'vehicles');
      };
      scope.connectLab();
      scope.$on('$destroy', function () {
        call(LAB, 'cancel');
        $interval.cancel(sizer);
      });
    }
  };
}]);
