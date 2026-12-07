import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

/// Minutes read today vs the daily goal, the reading streak and the last 7 days.
class GoalCard extends StatelessWidget {
  const GoalCard({super.key});

  static const _en = ['M', 'T', 'W', 'T', 'F', 'S', 'S']; // Mon..Sun
  static const _bn = ['সো', 'ম', 'বু', 'বৃ', 'শু', 'শ', 'র'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appGoals,
      builder: (context, _) {
        final goal = appGoals.dailyGoal;
        final today = appGoals.today;
        final value = goal == 0
            ? 0.0
            : (appGoals.todaySeconds / (goal * 60)).clamp(0.0, 1.0).toDouble();
        final reached = appGoals.goalReached;
        final now = DateTime.now();
        final days = [
          for (var i = 6; i >= 0; i--)
            DateTime(now.year, now.month, now.day - i),
        ];

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.hairline),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 54,
                    height: 54,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 54,
                          height: 54,
                          child: CircularProgressIndicator(
                            value: value,
                            strokeWidth: 5,
                            backgroundColor:
                                context.cs.onSurface.withOpacity(0.1),
                            color:
                                reached ? AppColors.success : AppColors.violet,
                          ),
                        ),
                        Icon(
                          reached ? Icons.check : Icons.menu_book,
                          size: 22,
                          color: reached ? AppColors.success : AppColors.violet,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reached
                              ? context.tr('goal_reached')
                              : '${context.digits(today)} / ${context.digits(goal)} ${context.tr('pages_today')}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('daily_goal'),
                          style: TextStyle(color: context.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Icon(
                        Icons.local_fire_department,
                        color: appGoals.streak > 0
                            ? AppColors.premiumGold
                            : context.muted,
                      ),
                      Text(
                        '${context.digits(appGoals.streak)} ${context.tr('day_streak')}',
                        style: TextStyle(color: context.muted, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final d in days)
                    _DayDot(
                      label: (context.isBn ? _bn : _en)[d.weekday - 1],
                      read: appGoals.readOn(d),
                      full: appGoals.secondsOn(d) >= goal * 60,
                      isToday: d.day == now.day && d.month == now.month,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  appGoals.streak == 0
                      ? context.tr('streak_hint')
                      : '${context.tr('best_streak')}: ${context.digits(appGoals.bestStreak)} ${context.tr('day_streak')}',
                  style: TextStyle(color: context.muted, fontSize: 11.5),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.label,
    required this.read,
    required this.full,
    required this.isToday,
  });
  final String label;
  final bool read; // at least 1 minute
  final bool full; // goal reached that day
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final color = full
        ? AppColors.success
        : read
            ? AppColors.violet
            : context.cs.onSurface.withOpacity(0.08);
    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: isToday
                ? Border.all(color: AppColors.premiumGold, width: 2)
                : null,
          ),
          child: (read || full)
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: context.muted, fontSize: 10.5)),
      ],
    );
  }
}
