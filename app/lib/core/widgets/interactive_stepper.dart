import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

class StepMeta {
  final String label;
  final IconData icon;

  const StepMeta({required this.label, required this.icon});
}

/// شريط خطوات تفاعلي فاخر قابل للطي تلقائياً لإعطاء أكبر مساحة للكتابة في الخطوات 2..6
class InteractiveLuxuryStepper extends StatefulWidget {
  final int currentStep;
  final List<StepMeta> steps;
  final ValueChanged<int>? onStepTapped;

  const InteractiveLuxuryStepper({
    super.key,
    required this.currentStep,
    required this.steps,
    this.onStepTapped,
  });

  @override
  State<InteractiveLuxuryStepper> createState() => _InteractiveLuxuryStepperState();
}

class _InteractiveLuxuryStepperState extends State<InteractiveLuxuryStepper> {
  bool _manualExpand = false;

  @override
  void didUpdateWidget(covariant InteractiveLuxuryStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentStep != widget.currentStep && widget.currentStep > 0) {
      _manualExpand = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentStep = widget.currentStep;
    final steps = widget.steps;
    final total = steps.length;
    final progress = total > 0 ? ((currentStep + 1) / total).clamp(0.0, 1.0) : 0.0;
    final activeMeta = steps[currentStep.clamp(0, total - 1)];
    final isExpanded = currentStep == 0 || _manualExpand;

    return GestureDetector(
      onTap: currentStep > 0
          ? () {
              HapticFeedback.selectionClick();
              setState(() => _manualExpand = !_manualExpand);
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        margin: EdgeInsets.fromLTRB(16, 4, 16, isExpanded ? 8 : 4),
        padding: EdgeInsets.fromLTRB(14, isExpanded ? 12 : 8, 14, isExpanded ? 12 : 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(isExpanded ? 20 : 14),
          border: Border.all(color: AppColors.borderLight, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Compact single-row header (always visible)
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isExpanded ? 6 : 5),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(activeMeta.icon, color: AppColors.accent, size: isExpanded ? 17 : 15),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          activeMeta.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isExpanded ? 13.5 : 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${currentStep + 1}/$total',
                        style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.accent.withOpacity(0.26),
                        const Color(0xFFFFB347).withOpacity(0.16),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.accent.withOpacity(0.45)),
                  ),
                  child: Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (currentStep > 0) ...[
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    duration: const Duration(milliseconds: 220),
                    turns: _manualExpand ? 0.5 : 0.0,
                    child: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54, size: 19),
                  ),
                ],
              ],
            ),
            SizedBox(height: isExpanded ? 10 : 6),

            // Smooth animated linear progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  Container(
                    height: isExpanded ? 5 : 4,
                    color: const Color(0xFF252A36),
                  ),
                  TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(begin: 0, end: progress),
                    builder: (context, value, _) {
                      return FractionallySizedBox(
                        widthFactor: value,
                        child: Container(
                          height: isExpanded ? 5 : 4,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.accent, Color(0xFFFFB347)],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Collapsible interactive step pills (expanded on step 1 or when tapped)
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: isExpanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        children: List.generate(total, (index) {
                          final isCompleted = index < currentStep;
                          final isActive = index == currentStep;
                          final canTap = widget.onStepTapped != null && index <= currentStep;
                          final meta = steps[index];

                          return Expanded(
                            child: GestureDetector(
                              onTap: canTap
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _manualExpand = false);
                                      widget.onStepTapped!(index);
                                    }
                                  : null,
                              behavior: HitTestBehavior.opaque,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    curve: Curves.easeOutBack,
                                    width: isActive ? 36 : 28,
                                    height: isActive ? 36 : 28,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: isActive
                                          ? const LinearGradient(
                                              colors: [Color(0xFFFF7A30), Color(0xFFFFB347)],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            )
                                          : null,
                                      color: isActive
                                          ? null
                                          : (isCompleted
                                              ? AppColors.accent.withOpacity(0.24)
                                              : const Color(0xFF232834)),
                                      border: Border.all(
                                        color: isActive
                                            ? Colors.white.withOpacity(0.65)
                                            : (isCompleted
                                                ? AppColors.accent
                                                : Colors.white12),
                                        width: isActive ? 1.8 : 1.0,
                                      ),
                                      boxShadow: isActive
                                          ? [
                                              BoxShadow(
                                                color: AppColors.accent.withOpacity(0.42),
                                                blurRadius: 10,
                                                spreadRadius: 1,
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: isCompleted
                                          ? const Icon(Icons.check_rounded, color: AppColors.accent, size: 15)
                                          : Icon(
                                              meta.icon,
                                              color: isActive ? Colors.white : Colors.white38,
                                              size: isActive ? 17 : 13,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    meta.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isActive
                                          ? Colors.white
                                          : (isCompleted ? AppColors.accent : Colors.white38),
                                      fontSize: 9.5,
                                      fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// مفتاح تبديل علوي منزلق بنعومة (Animated Sliding Pill)
class LuxurySlidingModeToggle extends StatelessWidget {
  final int selectedIndex;
  final String firstLabel;
  final IconData firstIcon;
  final String secondLabel;
  final IconData secondIcon;
  final ValueChanged<int> onChanged;

  const LuxurySlidingModeToggle({
    super.key,
    required this.selectedIndex,
    required this.firstLabel,
    required this.firstIcon,
    required this.secondLabel,
    required this.secondIcon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(4),
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFF141822),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.09)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: selectedIndex == 0 ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: halfWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B2B), Color(0xFFFF9A3E)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withOpacity(0.36),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _segmentItem(
                      label: firstLabel,
                      icon: firstIcon,
                      isActive: selectedIndex == 0,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onChanged(0);
                      },
                    ),
                  ),
                  Expanded(
                    child: _segmentItem(
                      label: secondLabel,
                      icon: secondIcon,
                      isActive: selectedIndex == 1,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onChanged(1);
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _segmentItem({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: isActive ? Colors.white : Colors.white54),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.white60,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// كارت اختيار فاخر ثلاثي الطبقات مع وصف فرعي وحركة استجابة عند اللمس
class LuxurySelectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const LuxurySelectionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 190),
        scale: isSelected ? 1.015 : 1.0,
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [
                      AppColors.accent.withOpacity(0.24),
                      const Color(0xFF1F2430),
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  )
                : const LinearGradient(
                    colors: [Color(0xFF1B2230), Color(0xFF151923)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppColors.accent : Colors.white.withOpacity(0.08),
              width: isSelected ? 1.6 : 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFFFF6B2B), Color(0xFFFFB347)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isSelected ? null : Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.white70,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white.withOpacity(0.92),
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: isSelected ? Colors.white70 : Colors.white54,
                        fontSize: 11.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFFFF6B2B), Color(0xFFFFB347)],
                        )
                      : null,
                  border: Border.all(
                    color: isSelected ? Colors.transparent : Colors.white24,
                    width: 1.5,
                  ),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: isSelected
                      ? const Icon(Icons.check_rounded, key: ValueKey('on'), color: Colors.white, size: 15)
                      : const SizedBox.shrink(key: ValueKey('off')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط أزرار سفلي عائم بتدرج برتقالي-ذهبي وحركة ارتداد ناعمة عند اللمس
class LuxuryWizardActionBar extends StatelessWidget {
  final bool showBack;
  final bool isLastStep;
  final bool isLoading;
  final bool isNextDisabled;
  final String finishLabel;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const LuxuryWizardActionBar({
    super.key,
    required this.showBack,
    required this.isLastStep,
    required this.isLoading,
    required this.isNextDisabled,
    this.finishLabel = 'نشر الإعلان الآن',
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    // إخفاء شريط الأزرار السفلي مؤقتاً عند فتح الكيبورد ليرى المستخدم الحقل بالكامل
    if (MediaQuery.viewInsetsOf(context).bottom > 100) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFF141822),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          if (showBack) ...[
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          onBack();
                        },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.white.withOpacity(0.16)),
                    backgroundColor: Colors.white.withOpacity(0.04),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white70),
                  label: const Text(
                    'السابق',
                    style: TextStyle(fontSize: 13.5, color: Colors.white70, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            flex: 4,
            child: GestureDetector(
              onTap: (isNextDisabled || isLoading)
                  ? null
                  : () {
                      HapticFeedback.mediumImpact();
                      onNext();
                    },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                height: 50,
                decoration: BoxDecoration(
                  gradient: isNextDisabled
                      ? const LinearGradient(colors: [Color(0xFF2B313F), Color(0xFF252A36)])
                      : LinearGradient(
                          colors: isLastStep
                              ? const [Color(0xFF22C55E), Color(0xFF16A34A)]
                              : const [Color(0xFFFF6B2B), Color(0xFFFF9A3E)],
                        ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: isNextDisabled
                      ? null
                      : [
                          BoxShadow(
                            color: (isLastStep ? const Color(0xFF22C55E) : AppColors.accent).withOpacity(0.38),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.3),
                        )
                      : AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Row(
                            key: ValueKey<bool>(isLastStep),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isLastStep ? finishLabel : 'التالي',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isLastStep ? Icons.rocket_launch_rounded : Icons.arrow_back_ios_new_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
