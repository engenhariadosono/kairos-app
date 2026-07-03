import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const KairosApp());

class Sessao {
  final String categoria;
  final int duracaoSegundos;
  final DateTime inicio;
  Sessao({required this.categoria, required this.duracaoSegundos, required this.inicio});
  Map<String, dynamic> toJson() => {'categoria': categoria, 'duracaoSegundos': duracaoSegundos, 'inicio': inicio.toIso8601String()};
  factory Sessao.fromJson(Map<String, dynamic> json) => Sessao(categoria: json['categoria'] as String, duracaoSegundos: json['duracaoSegundos'] as int, inicio: DateTime.parse(json['inicio'] as String));
}

const Map<String, List<String>> _frases = {
  'Cuida com Deus': [
    '"Buscai primeiro o reino de Deus, e tudo mais vos sera acrescentado." - Mt 6:33',
    '"Orai sem cessar." - 1 Ts 5:17',
    '"Ensina-nos a contar os nossos dias." - Sl 90:12',
    '"O Senhor e o meu pastor e nada me faltara." - Sl 23:1',
    '"A oracao do justo e poderosa e eficaz." - Tg 5:16',
  ],
  'Esporte / Saude': [
    '"Nao sabeis que o vosso corpo e templo do Espirito Santo?" - 1 Co 6:19',
    '"A disciplina do corpo liberta a mente." - Epicteto',
    '"O homem que cuida da sua saude cuida da sua missao." - Seneca',
    '"Cada treino e uma vitoria silenciosa."',
    '"Eu castigo o meu corpo e o reduzo a servidao." - 1 Co 9:27',
  ],
  'Agencia / Negocios': [
    '"Ves um homem habil no seu trabalho? Ele estara diante de reis." - Pv 22:29',
    '"Nao sao as coisas que nos perturbam, mas a opiniao sobre elas." - Epicteto',
    '"Apressa-te a viver bem." - Seneca',
    '"Faca tudo como para o Senhor." - Cl 3:23',
    '"O trabalho excelente e uma forma de oracao." - Sao Columbano',
  ],
  'Organizacao da Casa': [
    '"A ordem externa reflete a ordem interior da alma." - Thomas de Kempis',
    '"A cada tarefa feita com amor, corresponde uma grande graca." - Santa Teresinha',
    '"Nao desprezeis os pequenos comecos." - Zc 4:10',
    '"O ambiente que organizas e o palco onde tua familia floresce."',
  ],
  'Desenvolvimento Pessoal': [
    '"Cada repeticao neural constroi quem voce sera amanha."',
    '"Tornai-vos transformados pela renovacao do entendimento." - Rm 12:2',
    '"Nao podes controlar o vento, mas podes ajustar as velas." - Epicteto',
    '"A mente que se governa e o verdadeiro refugio." - Marco Aurelio',
  ],
  'Lazer Verdadeiro': [
    '"Venham a mim todos os cansados e eu vos darei descanso." - Mt 11:28',
    '"A mente que nao descansa se torna sua propria inimiga." - Seneca',
    '"Ha um tempo para tudo debaixo do sol." - Ec 3:1',
    '"O ocio bem usado e o exercicio da alma." - Santo Agostinho',
  ],
};

const List<String> _frasesNeuro = [
  'Pequenas repeticoes criam grandes automatismos.',
  'Seu cerebro associou esforco a uma recompensa virtuosa.',
  'A atencao e um musculo - voce acabou de treina-lo.',
  'Gatilho, rotina, recompensa: voce esta programando sua melhor versao.',
  'Cada vez que resiste a distracao, fortalece o cortex pre-frontal.',
  'A pausa nao e perda - e consolidacao do aprendizado.',
];

class KairosApp extends StatelessWidget {
  const KairosApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Kairos', debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB8860B)), fontFamily: 'Georgia', useMaterial3: true),
    home: const TelaPrincipal(),
  );
}

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});
  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  int _tab = 0;
  List<Sessao> _historico = [];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('kairos_hist');
    if (raw != null) setState(() => _historico = (jsonDecode(raw) as List).map((e) => Sessao.fromJson(e as Map<String, dynamic>)).toList());
  }
  Future<void> _save(Sessao s) async {
    _historico.insert(0, s);
    if (_historico.length > 200) _historico = _historico.sublist(0, 200);
    setState(() {});
    final p = await SharedPreferences.getInstance();
    await p.setString('kairos_hist', jsonEncode(_historico.map((e) => e.toJson()).toList()));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _tab, children: [TelaCronometro(onDone: _save), TelaHistorico(historico: _historico)]),
    bottomNavigationBar: NavigationBar(selectedIndex: _tab, onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'Kairos'),
        NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Historia'),
      ]),
  );
}

class TelaCronometro extends StatefulWidget {
  final Future<void> Function(Sessao) onDone;
  const TelaCronometro({super.key, required this.onDone});
  @override
  State<TelaCronometro> createState() => _TelaCronometroState();
}

class _TelaCronometroState extends State<TelaCronometro> with TickerProviderStateMixin {
  static const _cats = [
    {'nome': 'Cuida com Deus', 'icone': Icons.menu_book, 'cor': Color(0xFFB8860B)},
    {'nome': 'Esporte / Saude', 'icone': Icons.fitness_center, 'cor': Color(0xFF2E7D32)},
    {'nome': 'Agencia / Negocios', 'icone': Icons.business_center, 'cor': Color(0xFF1565C0)},
    {'nome': 'Organizacao da Casa', 'icone': Icons.home, 'cor': Color(0xFFE65100)},
    {'nome': 'Desenvolvimento Pessoal', 'icone': Icons.lightbulb, 'cor': Color(0xFF6A1B9A)},
    {'nome': 'Lazer Verdadeiro', 'icone': Icons.self_improvement, 'cor': Color(0xFF00695C)},
  ];
  static const _foco = 50 * 60;
  String? _cat; bool _run = false, _pausa = false; int _seg = 0, _ciclos = 0;
  Timer? _timer; String _frase = '';
  late AnimationController _pulse;
  @override
  void initState() { super.initState(); _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true); }
  @override
  void dispose() { _timer?.cancel(); _pulse.dispose(); super.dispose(); }

  void _start(String nome) {
    if (_run) return;
    setState(() { _cat = nome; _run = true; _pausa = false; _seg = 0; _ciclos = 0; _frase = ''; });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _seg++);
      if (!_pausa && _seg > 0 && _seg % _foco == 0) {
        setState(() { _pausa = true; _ciclos++; });
        showDialog(context: context, builder: (_) => AlertDialog(
          title: const Text('Pausa Merecida'),
          content: const Text('"A mente que nao descansa torna-se sua propria inimiga." - Seneca\n\n10 minutos de restauracao.'),
          actions: [TextButton(onPressed: () { Navigator.pop(context); setState(() => _pausa = false); }, child: const Text('Ok, vou respirar'))],
        ));
      }
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    final rng = Random(_seg);
    final lista = rng.nextDouble() < 0.7 && _frases.containsKey(_cat) ? _frases[_cat]! : _frasesNeuro;
    final frase = lista[rng.nextInt(lista.length)];
    await widget.onDone(Sessao(categoria: _cat ?? '', duracaoSegundos: _seg, inicio: DateTime.now()));
    setState(() { _run = false; _pausa = false; _seg = 0; _cat = null; _frase = frase; });
  }

  String _fmt(int s) => '${(s~/3600).toString().padLeft(2,"0")}:${((s%3600)~/60).toString().padLeft(2,"0")}:${(s%60).toString().padLeft(2,"0")}';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cor = _run && _cat != null ? (_cats.firstWhere((c) => c['nome'] == _cat)['cor'] as Color) : Colors.grey;
    return Scaffold(
      appBar: AppBar(title: const Text('Kairos', style: TextStyle(fontStyle: FontStyle.italic, letterSpacing: 2)), centerTitle: true, backgroundColor: Colors.transparent),
      body: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16,0,16,32), child: Column(children: [
        AnimatedBuilder(animation: _pulse, builder: (_, child) => Transform.scale(scale: _run ? 1.0 + _pulse.value*0.008 : 1.0, child: child),
          child: Container(width: double.infinity, padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: cs.surfaceVariant, borderRadius: BorderRadius.circular(28), border: Border.all(color: _run ? cor.withOpacity(0.6) : Colors.transparent, width: 2)),
            child: Column(children: [
              Text(_run ? _cat! : 'Escolha uma habilidade', style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: _run ? cor : cs.onSurfaceVariant)),
              const SizedBox(height: 12),
              Text(_fmt(_seg), style: const TextStyle(fontSize: 52, fontFamily: 'monospace', letterSpacing: 3)),
              if (_run) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(value: (_seg % _foco) / _foco, color: cor, backgroundColor: cor.withOpacity(0.15), borderRadius: BorderRadius.circular(8), minHeight: 6),
                const SizedBox(height: 6),
                Text(_pausa ? 'Pausa regeneradora' : 'Ciclo ${_ciclos+1} · ${((_foco-_seg%_foco)~/60)}min', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                const SizedBox(height: 14),
                FilledButton.icon(onPressed: _stop, icon: const Icon(Icons.stop_rounded), label: const Text('Registrar e Parar'), style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700)),
              ],
            ]),
          ),
        ),
        if (_frase.isNotEmpty) ...[
          const SizedBox(height: 20),
          Container(width: double.infinity, padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: const Color(0xFFB8860B).withOpacity(0.08), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFB8860B).withOpacity(0.3))),
            child: Column(children: [
              const Text('✦', style: TextStyle(color: Color(0xFFB8860B), fontSize: 18)),
              const SizedBox(height: 8),
              Text(_frase, textAlign: TextAlign.center, style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 14, color: Color(0xFF5D4037), height: 1.6)),
            ]),
          ),
        ],
        const SizedBox(height: 24),
        GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.05, crossAxisSpacing: 12, mainAxisSpacing: 12),
          itemCount: _cats.length,
          itemBuilder: (_, i) {
            final cat = _cats[i]; final bool ativo = _cat == cat['nome'] && _run; final Color c = cat['cor'] as Color;
            return GestureDetector(onTap: () => !_run ? _start(cat['nome'] as String) : null,
              child: AnimatedContainer(duration: const Duration(milliseconds: 250),
                decoration: BoxDecoration(color: ativo ? c.withOpacity(0.18) : c.withOpacity(0.07), borderRadius: BorderRadius.circular(20), border: Border.all(color: ativo ? c : c.withOpacity(0.25), width: ativo ? 2.5 : 1)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(cat['icone'] as IconData, size: 36, color: c),
                  const SizedBox(height: 8),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(cat['nome'] as String, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: ativo ? c : null))),
                ]),
              ),
            );
          },
        ),
      ])),
    );
  }
}

class TelaHistorico extends StatelessWidget {
  final List<Sessao> historico;
  const TelaHistorico({super.key, required this.historico});
  String _fmt(int s) { final h = s~/3600; final m = (s%3600)~/60; return h==0 ? '${m}min' : '${h}h ${m}min'; }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final map = <String,int>{};
    for (final s in historico) map[s.categoria] = (map[s.categoria]??0) + s.duracaoSegundos;
    final hoje = DateTime.now();
    final totalHoje = historico.where((s)=>s.inicio.year==hoje.year&&s.inicio.month==hoje.month&&s.inicio.day==hoje.day).fold(0,(a,b)=>a+b.duracaoSegundos);
    final totalSemana = historico.where((s)=>s.inicio.isAfter(hoje.subtract(const Duration(days:7)))).fold(0,(a,b)=>a+b.duracaoSegundos);
    return Scaffold(
      appBar: AppBar(title: const Text('Sua Jornada', style: TextStyle(fontStyle: FontStyle.italic)), centerTitle: true, backgroundColor: Colors.transparent),
      body: historico.isEmpty ? const Center(child: Text('Nenhuma sessao ainda.\nComece agora!', textAlign: TextAlign.center, style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)))
      : ListView(padding: const EdgeInsets.fromLTRB(16,0,16,32), children: [
          Row(children: [
            Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: cs.surfaceVariant, borderRadius: BorderRadius.circular(16)), child: Column(children: [const Icon(Icons.today, color: Color(0xFFB8860B)), const SizedBox(height:6), Text(_fmt(totalHoje), style: const TextStyle(fontSize:20,fontWeight:FontWeight.bold)), Text('Hoje', style: TextStyle(fontSize:12,color:cs.onSurfaceVariant))]))),
            const SizedBox(width:12),
            Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: cs.surfaceVariant, borderRadius: BorderRadius.circular(16)), child: Column(children: [const Icon(Icons.calendar_month, color: Color(0xFFB8860B)), const SizedBox(height:6), Text(_fmt(totalSemana), style: const TextStyle(fontSize:20,fontWeight:FontWeight.bold)), Text('7 dias', style: TextStyle(fontSize:12,color:cs.onSurfaceVariant))]))),
          ]),
          const SizedBox(height:20),
          const Text('Por Categoria', style: TextStyle(fontWeight:FontWeight.bold, fontSize:16)),
          const SizedBox(height:12),
          ...map.entries.map((e){
            final max = map.values.reduce((a,b)=>a>b?a:b);
            return Padding(padding: const EdgeInsets.only(bottom:10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(e.key,style:const TextStyle(fontSize:13)), Text(_fmt(e.value),style:const TextStyle(fontSize:12,color:Colors.grey))]),
              const SizedBox(height:4),
              LinearProgressIndicator(value: max>0?e.value/max:0, color: const Color(0xFFB8860B), backgroundColor: const Color(0xFFB8860B).withOpacity(0.12), borderRadius: BorderRadius.circular(6), minHeight:8),
            ]));
          }),
          const SizedBox(height:24),
          const Text('Sessoes Recentes', style: TextStyle(fontWeight:FontWeight.bold, fontSize:16)),
          const SizedBox(height:8),
          ...historico.take(30).map((s){
            final dt=s.inicio; final hora='${dt.hour.toString().padLeft(2,"0")}:${dt.minute.toString().padLeft(2,"0")}';
            return Padding(padding: const EdgeInsets.symmetric(vertical:4), child: Row(children: [
              const Icon(Icons.check_circle_outline, size:16, color: Color(0xFFB8860B)),
              const SizedBox(width:8),
              Expanded(child: Text(s.categoria, style: const TextStyle(fontSize:13))),
              Text(_fmt(s.duracaoSegundos), style: const TextStyle(fontSize:12,color:Colors.grey)),
              const SizedBox(width:8),
              Text(hora, style: TextStyle(fontSize:11,color:cs.onSurfaceVariant)),
            ]));
          }),
        ]),
    );
  }
}