import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

class StepMeta {
  final String label;
  final IconData icon;

  const StepMeta({required this.label, required this.icon});
}

/// شريط خطوات تفاعلي فاخر مع شريط تقدم متحرك وإمكانية الضغط للرجوع لأي خطوة
class InteractiveLuxuryStepper extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final total = steps.length;
    final progress = total > 0 ? ((currentStep + 1) / total).clamp(0.0, 1.0) : 0.0;
    final activeMeta = steps[currentStep.clamp(0, total - 1)];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Active step title + progress percentage
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(activeMeta.icon, color: AppColors.accent, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeMeta.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'الخطوة ${currentStep + 1} من $total',
                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Smooth animated linear progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(
                  height: 5,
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
                        height: 5,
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
          const SizedBox(height: 12),

          // Interactive step pills
          Row(
            children: List.generate(total, (index) {
              final isCompleted = index < currentStep;
              final isActive = index == currentStep;
              final canTap = onStepTapped != null && index <= currentStep;
              final meta = steps[index];

              return Expanded(
                child: GestureDetector(
                  onTap: canTap
                      ? () {
                          HapticFeedback.selectionClick();
                          onStepTapped!(index);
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
        ],
      ),
    );
  }
}
