import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const KairosApp());
}

class KairosApp extends StatelessWidget {
  const KairosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kairos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C3AED),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const TelaInicial(),
    );
  }
}

const _bg1 = Color(0xFF0D0D1A);
const _bg2 = Color(0xFF1A0533);
const _accent1 = Color(0xFF7C3AED);
const _accent2 = Color(0xFFC026D3);
const _gold = Color(0xFFFFD700);
const _goldLight = Color(0xFFFFE566);

const _bgGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [_bg1, Color(0xFF0F0A2E), _bg2],
);

const _accentGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [_accent1, _accent2],
);

const _goldGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [_gold, _goldLight, _gold],
);

/// Um grão de maná: a partícula que cai lentamente pela tela,
/// referência ao pão vindo do céu (Êxodo 16).
class _ManaGrain {
  final double x;
  final double size;
  final double speed;
  final double phase;
  final double drift;
  final double opacity;
  const _ManaGrain({
    required this.x,
    required this.size,
    required this.speed,
    required this.phase,
    required this.drift,
    required this.opacity,
  });
}

List<_ManaGrain> _gerarGraosDeMana(int quantidade) {
  final rnd = Random(42);
  return List.generate(quantidade, (_) {
    return _ManaGrain(
      x: rnd.nextDouble(),
      size: 1.6 + rnd.nextDouble() * 2.6,
      speed: 0.5 + rnd.nextDouble() * 0.7,
      phase: rnd.nextDouble(),
      drift: 8 + rnd.nextDouble() * 16,
      opacity: 0.18 + rnd.nextDouble() * 0.3,
    );
  });
}

class _ManaRainPainter extends CustomPainter {
  final double progress;
  final List<_ManaGrain> grains;
  _ManaRainPainter({required this.progress, required this.grains});

  @override
  void paint(Canvas canvas, Size size) {
    for (final g in grains) {
      final t = (progress * g.speed + g.phase) % 1.0;
      final y = t * (size.height + 60) - 30;
      final sway = sin(t * 2 * pi + g.phase * 10) * g.drift;
      final dx = (g.x * size.width + sway).clamp(0.0, size.width);
      final fadeIn = (t / 0.08).clamp(0.0, 1.0);
      final fadeOut = ((1 - t) / 0.15).clamp(0.0, 1.0);
      final fade = min(fadeIn, fadeOut);
      final paint = Paint()
        ..color = _goldLight.withOpacity(g.opacity * fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
      canvas.drawCircle(Offset(dx, y), g.size, paint);
    }
  }

  @override
  bool shouldRepaint(_ManaRainPainter old) => old.progress != progress;
}

class TelaInicial extends StatefulWidget {
  const TelaInicial({super.key});
  @override
  State<TelaInicial> createState() => _TelaInicialState();
}

class _TelaInicialState extends State<TelaInicial> with TickerProviderStateMixin {
  static const int _duracaoTotal = 10 * 60;
  int _segundosRestantes = _duracaoTotal;
  bool _rodando = false;
  Timer? _timer;
  late AnimationController _pulseController;
  late AnimationController _glowController;
  late AnimationController _manaController;
  late Animation<double> _pulseAnim;
  late Animation<double> _glowAnim;
  final List<_ManaGrain> _manaGrains = _gerarGraosDeMana(32);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _glowController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _manaController = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.06).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
    _glowAnim = Tween<double>(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _glowController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _glowController.dispose();
    _manaController.dispose();
    super.dispose();
  }

  void _iniciar() {
    if (_rodando) return;
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _DialogoConfirmacao(
        onConfirmar: () {
          Navigator.pop(context);
          setState(() { _rodando = true; _segundosRestantes = _duracaoTotal; });
          _timer = Timer.periodic(const Duration(seconds: 1), (_) {
            if (_segundosRestantes <= 0) { _concluir(); } else { setState(() => _segundosRestantes--); }
          });
        },
      ),
    );
  }

  void _pausar() { _timer?.cancel(); setState(() => _rodando = false); }

  Future<void> _concluir() async {
    _timer?.cancel();
    setState(() { _rodando = false; _segundosRestantes = _duracaoTotal; });
    final prefs = await SharedPreferences.getInstance();
    final historico = prefs.getStringList('sessoes') ?? [];
    historico.add(DateTime.now().toIso8601String());
    await prefs.setStringList('sessoes', historico);
    if (!mounted) return;
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _DialogoConcluido(onFechar: () => Navigator.pop(context)),
    );
  }

  String get _tempoFormatado {
    final min = (_segundosRestantes ~/ 60).toString().padLeft(2, '0');
    final seg = (_segundosRestantes % 60).toString().padLeft(2, '0');
    return '$min:$seg';
  }

  double get _progresso => 1 - (_segundosRestantes / _duracaoTotal);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg1,
      body: Container(
        decoration: const BoxDecoration(gradient: _bgGradient),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _manaController,
                  builder: (_, __) => CustomPaint(
                    painter: _ManaRainPainter(progress: _manaController.value, grains: _manaGrains),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildAppBar(),
                  const Spacer(),
                  _buildQuote(),
                  const SizedBox(height: 48),
                  _buildTimer(),
                  const SizedBox(height: 48),
                  _buildBotoes(),
                  const Spacer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ShaderMask(
            shaderCallback: (b) => _goldGradient.createShader(b),
            child: const Text('KAIROS', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 8, color: Colors.white)),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context, PageRouteBuilder(
              pageBuilder: (_, a, __) => const TelaHistorico(),
              transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
            )),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white.withOpacity(0.08),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              child: const Icon(Icons.history_rounded, color: Colors.white70, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuote() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        children: [
          ShaderMask(shaderCallback: (b) => _accentGradient.createShader(b), child: const Icon(Icons.format_quote_rounded, size: 32, color: Colors.white)),
          const SizedBox(height: 12),
          const Text('"A mente que nao descansa\ntorna-se sua propria inimiga."', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.white70, height: 1.6, letterSpacing: 0.3)),
          const SizedBox(height: 8),
          ShaderMask(shaderCallback: (b) => _goldGradient.createShader(b), child: const Text('- Seneca', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 2, color: Colors.white))),
        ],
      ),
    );
  }

  Widget _buildTimer() {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseAnim, _glowAnim]),
      builder: (_, __) => Transform.scale(
        scale: _rodando ? _pulseAnim.value : 1.0,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 240, height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: _accent1.withOpacity(0.3 * _glowAnim.value), blurRadius: 60, spreadRadius: 20),
                  BoxShadow(color: _accent2.withOpacity(0.2 * _glowAnim.value), blurRadius: 40, spreadRadius: 10),
                ],
              ),
            ),
            SizedBox(width: 220, height: 220, child: CustomPaint(painter: _RingPainter(progress: _progresso))),
            Container(
              width: 180, height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [const Color(0xFF1E0A3C), _bg1.withOpacity(0.9)]),
                border: Border.all(color: Colors.white.withOpacity(0.06), width: 1),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShaderMask(
                    shaderCallback: (b) => _accentGradient.createShader(b),
                    child: Text(_tempoFormatado, style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w200, letterSpacing: 4, color: Colors.white)),
                  ),
                  const SizedBox(height: 4),
                  Text(_rodando ? 'restaurando...' : 'descanso', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.4), letterSpacing: 2)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBotoes() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: !_rodando
          ? _GradientButton(label: 'Iniciar Descanso', icon: Icons.self_improvement_rounded, onTap: _iniciar)
          : Row(
              children: [
                Expanded(child: _OutlineButton(label: 'Pausar', icon: Icons.pause_rounded, onTap: _pausar)),
                const SizedBox(width: 16),
                Expanded(child: _GradientButton(label: 'Concluir', icon: Icons.check_rounded, onTap: _concluir)),
              ],
            ),
    );
  }
}

class TelaHistorico extends StatefulWidget {
  const TelaHistorico({super.key});
  @override
  State<TelaHistorico> createState() => _TelaHistoricoState();
}

class _TelaHistoricoState extends State<TelaHistorico> {
  List<String> _sessoes = [];

  @override
  void initState() { super.initState(); _carregar(); }

  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() { _sessoes = (prefs.getStringList('sessoes') ?? []).reversed.toList(); });
  }

  String _formatar(String iso) {
    try {
      final dt = DateTime.parse(iso);
      final m = ['','jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez'];
      return '${dt.day} ${m[dt.month]} ${dt.year}  -  ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
    } catch (_) { return iso; }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg1,
      body: Container(
        decoration: const BoxDecoration(gradient: _bgGradient),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: Colors.white.withOpacity(0.08), border: Border.all(color: Colors.white.withOpacity(0.12))),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 18),
                      ),
                    ),
                    const SizedBox(width: 16),
                    ShaderMask(shaderCallback: (b) => _accentGradient.createShader(b), child: const Text('Historico', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white))),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: _accent1.withOpacity(0.3))),
                      child: Text('${_sessoes.length} sessoes', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _sessoes.isEmpty
                    ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                        ShaderMask(shaderCallback: (b) => _accentGradient.createShader(b), child: const Icon(Icons.hourglass_empty_rounded, size: 64, color: Colors.white)),
                        const SizedBox(height: 16),
                        const Text('Nenhuma sessao ainda.', style: TextStyle(color: Colors.white54, fontSize: 18, fontWeight: FontWeight.w300)),
                        const SizedBox(height: 8),
                        const Text('Comece agora!', style: TextStyle(color: Colors.white30, fontSize: 14)),
                      ]))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                        itemCount: _sessoes.length,
                        itemBuilder: (_, i) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white.withOpacity(0.07), Colors.white.withOpacity(0.03)]),
                              border: Border.all(color: Colors.white.withOpacity(0.1)),
                            ),
                            child: Row(
                              children: [
                                Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, gradient: _accentGradient), child: Center(child: Text('${_sessoes.length - i}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)))),
                                const SizedBox(width: 16),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(_formatar(_sessoes[i]), style: const TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 0.3)),
                                  const SizedBox(height: 4),
                                  const Text('10 min de restauracao', style: TextStyle(color: Colors.white30, fontSize: 12)),
                                ])),
                                ShaderMask(shaderCallback: (b) => _goldGradient.createShader(b), child: const Icon(Icons.star_rounded, size: 20, color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogoConfirmacao extends StatelessWidget {
  final VoidCallback onConfirmar;
  const _DialogoConfirmacao({required this.onConfirmar});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1E0A3C), Color(0xFF0D0D1A)]),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
          boxShadow: [BoxShadow(color: _accent1.withOpacity(0.4), blurRadius: 40, spreadRadius: -10)],
        ),
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(shaderCallback: (b) => _accentGradient.createShader(b), child: const Icon(Icons.self_improvement_rounded, size: 48, color: Colors.white)),
              const SizedBox(height: 20),
              const Text('Pronto para descansar?', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text('"A mente que nao descansa torna-se\nsua propria inimiga."\n\n10 minutos de restauracao.', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14, height: 1.6), textAlign: TextAlign.center),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(child: GestureDetector(onTap: () => Navigator.pop(context), child: Container(padding: const EdgeInsets.symmetric(vertical: 14), decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: Colors.white.withOpacity(0.08), border: Border.all(color: Colors.white.withOpacity(0.15))), child: const Text('Agora nao', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontWeight: FontWeight.w500))))),
                  const SizedBox(width: 12),
                  Expanded(child: GestureDetector(onTap: onConfirmar, child: Container(padding: const EdgeInsets.symmetric(vertical: 14), decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: _accentGradient, boxShadow: [BoxShadow(color: _accent1.withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 8))]), child: const Text('Vamos la!', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogoConcluido extends StatelessWidget {
  final VoidCallback onFechar;
  const _DialogoConcluido({required this.onFechar});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1E0A3C), Color(0xFF0D0D1A)]),
          border: Border.all(color: _gold.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: _gold.withOpacity(0.2), blurRadius: 40, spreadRadius: -10)],
        ),
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(shaderCallback: (b) => _goldGradient.createShader(b), child: const Icon(Icons.emoji_events_rounded, size: 56, color: Colors.white)),
              const SizedBox(height: 20),
              ShaderMask(shaderCallback: (b) => _goldGradient.createShader(b), child: const Text('Sessao concluida!', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800))),
              const SizedBox(height: 12),
              Text('Voce completou 10 minutos de\nrestauracao mental. Parabens!', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14, height: 1.6), textAlign: TextAlign.center),
              const SizedBox(height: 28),
              GestureDetector(onTap: onFechar, child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 16), decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: _goldGradient, boxShadow: [BoxShadow(color: _gold.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))]), child: const Text('Excelente!', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF1A0533), fontWeight: FontWeight.w800, fontSize: 16)))),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label; final IconData icon; final VoidCallback onTap;
  const _GradientButton({required this.label, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: _accentGradient,
          boxShadow: [BoxShadow(color: _accent1.withOpacity(0.5), blurRadius: 30, offset: const Offset(0, 10)), BoxShadow(color: _accent2.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 4))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: Colors.white, size: 22), const SizedBox(width: 10), Text(label, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 0.5))]),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label; final IconData icon; final VoidCallback onTap;
  const _OutlineButton({required this.label, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), color: Colors.white.withOpacity(0.06), border: Border.all(color: Colors.white.withOpacity(0.2))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: Colors.white70, size: 20), const SizedBox(width: 8), Text(label, style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600))]),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter({required this.progress});
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    const strokeWidth = 8.0;
    canvas.drawCircle(center, radius, Paint()..color = Colors.white.withOpacity(0.08)..style = PaintingStyle.stroke..strokeWidth = strokeWidth..strokeCap = StrokeCap.round);
    if (progress > 0) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(rect, -pi / 2, 2 * pi * progress, false, Paint()..shader = SweepGradient(startAngle: -pi / 2, endAngle: -pi / 2 + 2 * pi * progress, colors: const [_accent1, _accent2, _goldLight], stops: const [0.0, 0.6, 1.0]).createShader(rect)..style = PaintingStyle.stroke..strokeWidth = strokeWidth..strokeCap = StrokeCap.round);
      final angle = -pi / 2 + 2 * pi * progress;
      final dot = Offset(center.dx + radius * cos(angle), center.dy + radius * sin(angle));
      canvas.drawCircle(dot, 6, Paint()..color = Colors.white..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      canvas.drawCircle(dot, 4, Paint()..color = Colors.white);
    }
  }
  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}