import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../dialer/presentation/widgets/fraud_gauge_widget.dart';
import '../bloc/demo_fraud_bloc.dart';
import '../widgets/analyzing_indicator.dart';
import '../widgets/demo_record_button.dart';
import '../widgets/demo_transcript_card.dart';
import '../widgets/demo_warning_chip_list.dart';
import '../widgets/live_recording_hero.dart';

/// Demo fraud detection page. Single page that flips between three logical
/// states: idle, live, and summary — driven by [DemoFraudBloc].
class DemoFraudPage extends StatelessWidget {
  const DemoFraudPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DemoFraudBloc, DemoFraudState>(
      builder: (context, state) {
        final isLive = state is DemoLiveState;
        return PopScope(
          canPop: !isLive,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            // Block the back gesture while the demo is live; dispatch Stop
            // so the user lands on the summary view (consistent with the
            // explicit Stop button) instead of leaking the page state.
            final shouldStop = await _confirmStop(context);
            if (shouldStop == true && context.mounted) {
              context.read<DemoFraudBloc>().add(const StopDemoEvent());
              // Do NOT pop — let the user see the summary they just stopped.
            }
          },
          child: Scaffold(
            backgroundColor: const Color(0xFF0F1720),
            appBar: _buildAppBar(context, state),
            body: SafeArea(
              child: _buildBody(context, state),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, DemoFraudState state) {
    if (state is DemoLiveState) {
      return AppBar(
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () async {
            final shouldStop = await _confirmStop(context);
            if (shouldStop == true && context.mounted) {
              context.read<DemoFraudBloc>().add(const StopDemoEvent());
            }
          },
        ),
        title: _LiveAppBarTitle(duration: state.duration),
        centerTitle: false,
      );
    }
    if (state is DemoSummaryState) {
      return AppBar(
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
        title: const Text('Yakuniy hisobot',
            style: TextStyle(color: Colors.white, fontSize: 18)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined, color: Colors.white),
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ],
      );
    }
    if (state is DemoStartingState) {
      return AppBar(
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
        title: const Text('Yuklanmoqda',
            style: TextStyle(color: Colors.white, fontSize: 18)),
        centerTitle: true,
      );
    }
    return AppBar(
      backgroundColor: const Color(0xFF0F1720),
      elevation: 0,
      title: const Text('Demo rejimi',
          style: TextStyle(color: Colors.white, fontSize: 18)),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.info_outline, color: Colors.white),
          onPressed: () => _showHowItWorks(context),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, DemoFraudState state) {
    if (state is DemoIdleState) return _IdleView(state: state);
    if (state is DemoStartingState) return _StartingView(state: state);
    if (state is DemoLiveState) return _LiveView(state: state);
    if (state is DemoSummaryState) return _SummaryView(state: state);
    return const SizedBox.shrink();
  }

  Future<bool?> _confirmStop(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF131d2b),
        title: const Text('Demoni to\'xtatish?',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'Joriy yozuv to\'xtatiladi va hisobot ko\'rsatiladi.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Bekor qilish'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text("To'xtatish",
                style: TextStyle(color: Color(0xFFD32F2F))),
          ),
        ],
      ),
    );
  }

  void _showHowItWorks(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF131d2b),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Demo qanday ishlaydi?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const _BulletLine(
                icon: Icons.mic,
                text:
                    'Mikrofondan ovoz yoziladi (haqiqiy qo\'ng\'iroqdek)'),
            const SizedBox(height: 10),
            const _BulletLine(
                icon: Icons.psychology,
                text:
                    'Lokal AI va server tahlili parallel ishlaydi (xuddi haqiqiy qo\'ng\'iroqdagidek)'),
            const SizedBox(height: 10),
            const _BulletLine(
                icon: Icons.analytics_outlined,
                text: 'Yakunda hisobot va batafsil tahlil ko\'rsatiladi'),
            const SizedBox(height: 16),
            const Text(
              'Bu demo haqiqiy qo\'ng\'iroqlarda ishlatiladigan aynan o\'sha pipeline\'dan foydalanadi — soxta natijalar yo\'q.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                child: const Text('Yopish'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// IDLE
// ---------------------------------------------------------------------------

class _IdleView extends StatelessWidget {
  final DemoIdleState state;
  const _IdleView({required this.state});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          // Hero icon
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF6B46C1), Color(0xFF3B82F6)],
                ),
              ),
              child: const Icon(Icons.shield_outlined,
                  color: Colors.white, size: 40),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Firibgarlik aniqlash demosi',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Mikrofonni yoqing va shubhali so'zlarni ayting — tizim haqiqiy qo'ng'iroqdagi kabi xavfni baholaydi.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 24),
          if (state.permissionDenied) _PermissionDeniedBanner(),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 8),
            _InlineError(message: state.errorMessage!),
          ],
          const SizedBox(height: 24),
          Center(
            child: DemoRecordButton(
              enabled: !state.permissionDenied,
              onPressed: () =>
                  context.read<DemoFraudBloc>().add(const StartDemoEvent()),
            ),
          ),
          const SizedBox(height: 36),
          // Load sample — disabled in v1
          Center(
            child: Column(
              children: [
                Text(
                  "Yoki tayyor namuna yuklang",
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: null, // intentionally disabled
                  icon: const Icon(Icons.audio_file_outlined, size: 18),
                  label: const Text('Tez orada'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionDeniedBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFD32F2F).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: const Color(0xFFD32F2F).withValues(alpha: 0.5), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.mic_off, color: Color(0xFFD32F2F), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mikrofon ruxsati kerak',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Sozlamalardan ruxsat bering va keyin qaytadan boshlang.",
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () async {
                    await openAppSettings();
                  },
                  child: const Text('Sozlamalarni ochish'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  const _InlineError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
      ),
      child: Text(message,
          style: const TextStyle(color: Colors.white, fontSize: 13)),
    );
  }
}

// ---------------------------------------------------------------------------
// STARTING (transient — visible for ~1-3 seconds while mic warms up)
// ---------------------------------------------------------------------------

class _StartingView extends StatelessWidget {
  final DemoStartingState state;
  const _StartingView({required this.state});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF6B46C1), Color(0xFF3B82F6)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.35),
                    blurRadius: 24,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Center(
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "${state.step}...",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Bir necha soniya kuting",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// LIVE
// ---------------------------------------------------------------------------

class _LiveView extends StatefulWidget {
  final DemoLiveState state;
  const _LiveView({required this.state});

  @override
  State<_LiveView> createState() => _LiveViewState();
}

class _LiveViewState extends State<_LiveView> {
  bool _hapticFiredForHighRisk = false;

  @override
  void didUpdateWidget(covariant _LiveView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // One-shot haptic when we first cross into high-risk territory.
    final newCross = widget.state.hasCrossedHighRisk;
    if (newCross && !_hapticFiredForHighRisk) {
      _hapticFiredForHighRisk = true;
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final score = s.fraudResult?.score ?? 0;
    final accent = riskColor(score.toDouble());
    final reasonText = s.fraudResult?.warningMessage;

    // Tinted page background: the higher the score, the warmer the wash.
    final tintAlpha = 0.04 + (score / 100) * 0.16;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.55),
          radius: 1.1,
          colors: [
            accent.withValues(alpha: tintAlpha),
            const Color(0xFF0F1720),
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            // Live recording hero — pulsing rings, score-coloured central
            // STOP button, amplitude-driven halo.
            Center(
              child: LiveRecordingHero(
                score: score.toDouble(),
                onStop: () =>
                    context.read<DemoFraudBloc>().add(const StopDemoEvent()),
              ),
            ),
            const SizedBox(height: 10),
            // Tap-to-stop hint so the user knows the central disc is
            // interactive.
            Center(
              child: Text(
                "Markazga bosib to'xtatish",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 11,
                  letterSpacing: 0.4,
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Live reason text — either the model's warning message or an
            // animated "analyzing…" indicator.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _LiveReasonBlock(
                reason: reasonText,
                accent: accent,
                score: score.toDouble(),
              ),
            ),
            const SizedBox(height: 20),
            if (!s.isSpeechAvailable) _SpeechUnavailableBanner(),
            if (!s.isSpeechAvailable) const SizedBox(height: 12),
            // Pipeline status pills — show which engines are live.
            _PipelineStatusRow(state: s),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Colors.white60, size: 14),
                const SizedBox(width: 6),
                const Text(
                  'Server ogohlantirishlari',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DemoWarningChipList(
              warnings: s.serverWarnings,
              maxVisible: 5,
            ),
            const SizedBox(height: 18),
            DemoTranscriptCard(
              transcript: s.transcript,
              isSpeechActive: s.isSpeechActive,
              height: 200,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Wraps the "we are analyzing" / "here is the reason" swap so the live view
/// has one source of truth for what the model is currently saying.
class _LiveReasonBlock extends StatelessWidget {
  final String? reason;
  final Color accent;
  final double score;

  const _LiveReasonBlock({
    required this.reason,
    required this.accent,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final hasReason = reason != null && reason!.trim().isNotEmpty;
    final isHigh = score >= 70;
    final isMed = score >= 30;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: hasReason
          ? Column(
              key: const ValueKey('reason'),
              children: [
                Text(
                  isHigh
                      ? "Yuqori xavf aniqlandi"
                      : isMed
                          ? "Shubhali belgilar"
                          : "Tahlil natijasi",
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isHigh
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.86),
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: isHigh ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            )
          : Padding(
              key: const ValueKey('analyzing'),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: AnalyzingIndicator(
                label: "Tahlil qilinmoqda",
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
    );
  }
}

class _LiveAppBarTitle extends StatefulWidget {
  final Duration duration;
  const _LiveAppBarTitle({required this.duration});

  @override
  State<_LiveAppBarTitle> createState() => _LiveAppBarTitleState();
}

class _LiveAppBarTitleState extends State<_LiveAppBarTitle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blinkController;

  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _blinkController.dispose();
    super.dispose();
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: _blinkController.drive(Tween(begin: 0.3, end: 1.0)),
          child: Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
                color: Color(0xFFD32F2F), shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 8),
        const Text('REC',
            style: TextStyle(
                color: Color(0xFFD32F2F),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1)),
        const SizedBox(width: 12),
        Text(_format(widget.duration),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
                fontFeatures: [FontFeature.tabularFigures()])),
      ],
    );
  }
}

class _PipelineStatusRow extends StatelessWidget {
  final DemoLiveState state;
  const _PipelineStatusRow({required this.state});

  @override
  Widget build(BuildContext context) {
    final mlActive = state.isSpeechAvailable && state.isSpeechActive;
    final mlColor = !state.isSpeechAvailable
        ? Colors.white38
        : (mlActive ? const Color(0xFF2ECC71) : const Color(0xFFFFC107));
    final mlLabel = !state.isSpeechAvailable
        ? "Lokal ML: o'chirilgan"
        : (mlActive ? 'Lokal ML: faol' : 'Lokal ML: kutmoqda');

    final serverActive = state.serverWarnings.isNotEmpty;
    final serverColor =
        serverActive ? const Color(0xFF2ECC71) : Colors.white38;
    final serverLabel =
        serverActive ? 'Server WS: faol' : 'Server WS: kutmoqda';

    return Row(
      children: [
        Expanded(child: _statusPill(mlColor, mlLabel)),
        const SizedBox(width: 12),
        Expanded(child: _statusPill(serverColor, serverLabel)),
      ],
    );
  }

  Widget _statusPill(Color dotColor, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF131d2b),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeechUnavailableBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFC107).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFFC107).withValues(alpha: 0.4)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: Color(0xFFFFC107), size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              "Ovoz tanish vositasi mavjud emas — faqat server tahlili ishlaydi.",
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUMMARY
// ---------------------------------------------------------------------------

class _SummaryView extends StatelessWidget {
  final DemoSummaryState state;
  const _SummaryView({required this.state});

  @override
  Widget build(BuildContext context) {
    final result = state.finalResult;
    final score = result?.score ?? 0;
    final transcriptShort = state.transcript.trim().split(RegExp(r'\s+')).length;
    final isTooShort =
        state.duration.inSeconds < 2 || transcriptShort < 2 && score == 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Center(
            child: FraudGaugeWidget(
              fraudResult: result,
              size: 200,
            ),
          ),
          const SizedBox(height: 12),
          if (result != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                result.warningMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _colorForScore(score),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 20),
          if (isTooShort)
            _ShortRecordingCard()
          else ...[
            _VerdictBanner(score: score),
            const SizedBox(height: 16),
            if (result != null && result.keywordsFound.isNotEmpty) ...[
              const _SectionHeader(title: 'Aniqlangan toifalar'),
              const SizedBox(height: 8),
              _KeywordCategoriesCard(keywords: result.keywordsFound),
              const SizedBox(height: 16),
            ],
            const _SectionHeader(title: 'Manbalar'),
            const SizedBox(height: 8),
            _SourcesCard(serverAvailable: state.serverEverDelivered),
            const SizedBox(height: 16),
            if (state.audioFilePath != null) ...[
              const _SectionHeader(title: 'Audio yozuv'),
              const SizedBox(height: 8),
              _AudioPlayerCard(audioPath: state.audioFilePath!),
              const SizedBox(height: 16),
            ],
            if (state.transcript.isNotEmpty) ...[
              const _SectionHeader(title: 'Transkript'),
              const SizedBox(height: 8),
              DemoTranscriptCard(
                transcript: state.transcript,
                isSpeechActive: false,
                height: 180,
              ),
              const SizedBox(height: 16),
            ],
            if (state.serverWarnings.isNotEmpty) ...[
              const _SectionHeader(title: 'Server ogohlantirishlari'),
              const SizedBox(height: 8),
              DemoWarningChipList(warnings: state.serverWarnings),
              const SizedBox(height: 16),
            ],
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                  ),
                  child: const Text('Yopish'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => context
                      .read<DemoFraudBloc>()
                      .add(const ResetDemoEvent()),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: const Color(0xFF3B82F6),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Yangi demo'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Color _colorForScore(double score) {
    if (score >= 70) return const Color(0xFFD32F2F);
    if (score >= 30) return const Color(0xFFFFC107);
    return const Color(0xFF2ECC71);
  }
}

class _ShortRecordingCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF131d2b),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.mic_none, color: Colors.white54, size: 20),
              SizedBox(width: 8),
              Text(
                'Audio juda qisqa edi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            "Demoga to'liq baho berish uchun bir necha jumla gapiring. Qaytadan urinib ko'ring.",
            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _VerdictBanner extends StatelessWidget {
  final double score;
  const _VerdictBanner({required this.score});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    final String title;
    final String subtitle;

    if (score >= 80) {
      color = const Color(0xFFD32F2F);
      icon = Icons.block;
      title = "Qo'ng'iroq bloklanardi";
      subtitle =
          "Yuqori xavf darajasi (≥80%) sababli tizim qo'ng'iroqni avtomatik bloklaydi.";
    } else if (score >= 50) {
      color = const Color(0xFFFFC107);
      icon = Icons.warning_amber_rounded;
      title = "Ogohlantirish ko'rsatilardi";
      subtitle =
          "O'rta xavf darajasi (≥50%) — foydalanuvchiga ogohlantirish chiqariladi.";
    } else if (score >= 30) {
      color = const Color(0xFFFFC107);
      icon = Icons.info_outline;
      title = "Diqqat bilan kuzatildi";
      subtitle =
          "Past xavf darajasi (≥30%) — qo'ng'iroq fonida kuzatiladi.";
    } else {
      color = const Color(0xFF2ECC71);
      icon = Icons.check_circle_outline;
      title = "Davom ettirilardi";
      subtitle = 'Xavf aniqlanmadi — qo\'ng\'iroq oddiy holatda davom etadi.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tizim qaror qildi:',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
                      letterSpacing: 1),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KeywordCategoriesCard extends StatelessWidget {
  final Map<String, List<String>> keywords;
  const _KeywordCategoriesCard({required this.keywords});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131d2b),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in keywords.entries) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 84,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      _categoryLabel(entry.key),
                      style: const TextStyle(
                        color: Color(0xFFFFC107),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final w in entry.value)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E2D3D),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              w,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _categoryLabel(String key) {
    switch (key) {
      case 'high_risk':
        return 'Yuqori xavf';
      case 'urgency':
        return 'Shoshilinch';
      case 'threat':
        return 'Tahdid';
      case 'prize':
        return 'Sovrin';
      case 'secrecy':
        return 'Sir';
      default:
        return key;
    }
  }
}

class _SourcesCard extends StatelessWidget {
  final bool serverAvailable;
  const _SourcesCard({required this.serverAvailable});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131d2b),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          _row(const Color(0xFF2ECC71), 'Lokal ML', 'faol'),
          const SizedBox(height: 10),
          _row(
            serverAvailable ? const Color(0xFF2ECC71) : Colors.white38,
            'Server WS',
            serverAvailable ? 'faol' : 'ulanmagan',
          ),
        ],
      ),
    );
  }

  Widget _row(Color color, String name, String state) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Text(name,
            style: const TextStyle(
                color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(state,
            style: TextStyle(
              color: color == Colors.white38 ? Colors.white54 : color,
              fontSize: 12,
              fontStyle:
                  state == 'ulanmagan' ? FontStyle.italic : FontStyle.normal,
            )),
      ],
    );
  }
}

class _AudioPlayerCard extends StatefulWidget {
  final String audioPath;
  const _AudioPlayerCard({required this.audioPath});

  @override
  State<_AudioPlayerCard> createState() => _AudioPlayerCardState();
}

class _AudioPlayerCardState extends State<_AudioPlayerCard> {
  late final AudioPlayer _player;
  PlayerState _state = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _state = s);
    });
    _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final exists = File(widget.audioPath).existsSync();
    if (!exists) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF131d2b),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: const Text(
          'Audio fayl topilmadi',
          style:
              TextStyle(color: Colors.white54, fontStyle: FontStyle.italic),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131d2b),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _state == PlayerState.playing
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_filled,
              size: 48,
              color: const Color(0xFF3B82F6),
            ),
            onPressed: () async {
              if (_state == PlayerState.playing) {
                await _player.pause();
              } else {
                await _player.play(DeviceFileSource(widget.audioPath));
              }
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Slider(
                  value: _duration.inMilliseconds > 0
                      ? _position.inMilliseconds
                          .toDouble()
                          .clamp(0, _duration.inMilliseconds.toDouble())
                      : 0,
                  max: _duration.inMilliseconds > 0
                      ? _duration.inMilliseconds.toDouble()
                      : 1,
                  activeColor: const Color(0xFF3B82F6),
                  inactiveColor:
                      const Color(0xFF3B82F6).withValues(alpha: 0.3),
                  onChanged: (v) =>
                      _player.seek(Duration(milliseconds: v.toInt())),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(_position),
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 11)),
                      Text(_fmt(_duration),
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _BulletLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF3B82F6), size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
                color: Colors.white, fontSize: 13, height: 1.4),
          ),
        ),
      ],
    );
  }
}
