import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../utils/formatters.dart';

enum _CourtFlowPhase { sirenAlert, startingTrial, judgeReview }

/// Full-screen courtroom flow showing a siren alert, trial start notice,
/// and step-by-step judge review before entering the Waste Court.
class JudgeReviewScreen extends StatefulWidget {
  /// Creates a [JudgeReviewScreen] reviewing [wastedExpenses] sequentially.
  const JudgeReviewScreen({
    super.key,
    required this.wastedExpenses,
    required this.totalWastedCount,
  });

  /// Ordered list of wasted expenses to review step by step.
  final List<Expense> wastedExpenses;

  /// Cumulative number of wasted expenses recorded in the session.
  final int totalWastedCount;

  @override
  State<JudgeReviewScreen> createState() => _JudgeReviewScreenState();
}

class _JudgeReviewScreenState extends State<JudgeReviewScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  )..repeat(reverse: true);

  late final Animation<double> _pulseAnimation = Tween<double>(
    begin: 0.94,
    end: 1.06,
  ).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

  Timer? _alertTimer;
  Timer? _trialStartTimer;

  _CourtFlowPhase _phase = _CourtFlowPhase.sirenAlert;
  int _currentIndex = 0;

  bool get _isLastItem => _currentIndex >= widget.wastedExpenses.length - 1;

  @override
  void initState() {
    super.initState();
    unawaited(HapticFeedback.heavyImpact());
    _startIntroSequence();
  }

  void _startIntroSequence() {
    _alertTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() => _phase = _CourtFlowPhase.startingTrial);

      _trialStartTimer = Timer(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        _pulseController.stop();
        setState(() => _phase = _CourtFlowPhase.judgeReview);
      });
    });
  }

  @override
  void dispose() {
    _alertTimer?.cancel();
    _trialStartTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  String _judgeLine() {
    if (_currentIndex == 0) {
      return '낭비 지출 ${widget.totalWastedCount}건 도달! '
          '피고의 낭비 내역을 한 건씩 심문하겠습니다.';
    }
    if (_isLastItem) {
      return '마지막 내역까지 확인했습니다. 이제 낭비 지출 재판소로 이동합니다!';
    }
    return '${_currentIndex + 1}번째 낭비 내역입니다. 과연 꼭 필요한 소비였나요?';
  }

  void _handleNext() {
    if (_isLastItem) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => _currentIndex++);
  }

  @override
  Widget build(BuildContext context) {
    final isIntro = _phase != _CourtFlowPhase.judgeReview;

    return PopScope<void>(
      canPop: false,
      child: Scaffold(
        backgroundColor: isIntro
            ? const Color(0xFFFFF8F8)
            : const Color(0xFFF5F6FA),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: isIntro
                ? _SirenIntroView(
                    key: const ValueKey<String>('siren_intro'),
                    phase: _phase,
                    pulseAnimation: _pulseAnimation,
                    totalWastedCount: widget.totalWastedCount,
                  )
                : _JudgeReviewBody(
                    key: const ValueKey<String>('judge_review'),
                    expenses: widget.wastedExpenses,
                    currentIndex: _currentIndex,
                    isLastItem: _isLastItem,
                    judgeLine: _judgeLine(),
                    onNext: _handleNext,
                  ),
          ),
        ),
      ),
    );
  }
}

class _SirenIntroView extends StatelessWidget {
  const _SirenIntroView({
    super.key,
    required this.phase,
    required this.pulseAnimation,
    required this.totalWastedCount,
  });

  final _CourtFlowPhase phase;
  final Animation<double> pulseAnimation;
  final int totalWastedCount;

  @override
  Widget build(BuildContext context) {
    final isStartingTrial = phase == _CourtFlowPhase.startingTrial;
    final isCompact = MediaQuery.sizeOf(context).height < 720;
    final sirenSize = isCompact ? 172.0 : 220.0;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEECEE),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF7C9CE)),
              ),
              child: Text(
                '낭비 지출 $totalWastedCount건 누적 경고',
                style: const TextStyle(
                  color: Color(0xFFD64B50),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            SizedBox(height: isCompact ? 20 : 28),
            ScaleTransition(
              scale: pulseAnimation,
              child: Container(
                width: sirenSize,
                height: sirenSize,
                padding: EdgeInsets.all(isCompact ? 16 : 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFD64B50).withValues(alpha: 0.22),
                      blurRadius: 34,
                      spreadRadius: 6,
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/siren.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            SizedBox(height: isCompact ? 24 : 36),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: isStartingTrial
                  ? const Column(
                      key: ValueKey<String>('starting_trial'),
                      children: [
                        Text(
                          '재판이 시작됩니다',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF282E42),
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          '판사님이 낭비 지출 내역을 불러오고 있어요...',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF6B7285),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )
                  : const Column(
                      key: ValueKey<String>('expense_alert'),
                      children: [
                        Text(
                          '지출발생',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFD64B50),
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          '위험! 낭비 지출 기준 횟수를 초과했습니다.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF6B7285),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JudgeReviewBody extends StatelessWidget {
  const _JudgeReviewBody({
    super.key,
    required this.expenses,
    required this.currentIndex,
    required this.isLastItem,
    required this.judgeLine,
    required this.onNext,
  });

  final List<Expense> expenses;
  final int currentIndex;
  final bool isLastItem;
  final String judgeLine;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final expense = expenses[currentIndex];
    final title = expense.memo.isEmpty ? '낭비 지출' : expense.memo;
    final plea = expense.pleaMemo.isEmpty
        ? '한 줄 변명이 작성되지 않았습니다.'
        : expense.pleaMemo;
    final isCompact = MediaQuery.sizeOf(context).height < 720;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        isCompact ? 12 : 18,
        20,
        isCompact ? 16 : 22,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFEECEE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '긴급 낭비 재판 소환',
              style: TextStyle(
                color: Color(0xFFD64B50),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(height: isCompact ? 6 : 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '판사님의 낭비 점검',
              style: TextStyle(
                fontSize: isCompact ? 21 : 24,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF282E42),
              ),
            ),
          ),
          SizedBox(height: isCompact ? 12 : 20),
          _JudgeCharacterAvatar(size: isCompact ? 86 : 112),
          SizedBox(height: isCompact ? 12 : 16),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: isCompact ? 10 : 14,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFEDEFFE),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              judgeLine,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isCompact ? 13 : 14,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF3A4374),
              ),
            ),
          ),
          SizedBox(height: isCompact ? 12 : 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < expenses.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == currentIndex ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i <= currentIndex
                        ? const Color(0xFF5267D8)
                        : const Color(0xFFD5D9E6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          SizedBox(height: isCompact ? 12 : 18),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        child: Container(
                          key: ValueKey<int>(currentIndex),
                          width: double.infinity,
                          padding: EdgeInsets.all(isCompact ? 16 : 22),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFFE4E7F4)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF5267D8)
                                    .withValues(alpha: 0.08),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF5267D8),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '심문 ${currentIndex + 1} / ${expenses.length}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    formatTime(expense.spentAt),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF858B98),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: isCompact ? 12 : 18),
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF282E42),
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '-${formatWon(expense.amount)}',
                                  style: TextStyle(
                                    fontSize: isCompact ? 24 : 28,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFFD64B50),
                                  ),
                                ),
                              ),
                              SizedBox(height: isCompact ? 10 : 16),
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(isCompact ? 12 : 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5F6FA),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  '변명: "$plea"',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF4F566B),
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: isCompact ? 12 : 16),
          SizedBox(
            width: double.infinity,
            height: isCompact ? 48 : 54,
            child: FilledButton(
              onPressed: onNext,
              style: FilledButton.styleFrom(
                backgroundColor: isLastItem
                    ? const Color(0xFFD64B50)
                    : const Color(0xFF5267D8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                isLastItem
                    ? '낭비 지출 재판소 입장하기 >'
                    : '다음 내역 (${currentIndex + 1}/${expenses.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JudgeCharacterAvatar extends StatelessWidget {
  const _JudgeCharacterAvatar({this.size = 112});

  final double size;

  @override
  Widget build(BuildContext context) {
    final badgeSize = (size * 0.32).roundToDouble();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFEDEFFE),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFD3D8F8), width: 2.5),
          ),
          child: ClipOval(
            child: CustomPaint(painter: _JudgeCharacterPainter()),
          ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: const Color(0xFFD64B50),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
            child: Icon(
              Icons.gavel_rounded,
              color: Colors.white,
              size: badgeSize * 0.52,
            ),
          ),
        ),
      ],
    );
  }
}

class _JudgeCharacterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 88, size.height / 88);

    final wigPaint = Paint()..color = const Color(0xFFFDFDFF);
    final wigStroke = Paint()
      ..color = const Color(0xFFC5CBE8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final robePaint = Paint()..color = const Color(0xFF2B314A);
    final skinPaint = Paint()..color = const Color(0xFFF9D5B5);
    final featurePaint = Paint()
      ..color = const Color(0xFF282E42)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final eyePaint = Paint()..color = const Color(0xFF282E42);

    final robePath = Path()
      ..moveTo(14, 88)
      ..quadraticBezierTo(44, 54, 74, 88)
      ..close();
    canvas.drawPath(robePath, robePaint);

    final collarPath = Path()
      ..moveTo(36, 62)
      ..lineTo(52, 62)
      ..lineTo(44, 80)
      ..close();
    canvas.drawPath(collarPath, wigPaint);

    for (final offset in const [
      Offset(25, 36),
      Offset(23, 46),
      Offset(25, 56),
      Offset(63, 36),
      Offset(65, 46),
      Offset(63, 56),
      Offset(33, 22),
      Offset(44, 19),
      Offset(55, 22),
    ]) {
      canvas.drawCircle(offset, 9, wigPaint);
      canvas.drawCircle(offset, 9, wigStroke);
    }

    canvas.drawCircle(const Offset(44, 42), 17, skinPaint);

    canvas.drawLine(const Offset(33, 35), const Offset(40, 38), featurePaint);
    canvas.drawLine(const Offset(55, 35), const Offset(48, 38), featurePaint);

    canvas.drawCircle(const Offset(37, 42), 2.1, eyePaint);
    canvas.drawCircle(const Offset(51, 42), 2.1, eyePaint);

    canvas.drawLine(const Offset(39, 50), const Offset(49, 50), featurePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
