/// Something you are saving up for.
class SavingsGoal {
  final String id;
  final String name;
  final double target;
  final double saved;

  const SavingsGoal({required this.id, required this.name, required this.target, this.saved = 0});

  double get progress => target <= 0 ? 0 : (saved / target).clamp(0.0, 1.0);
  double get remaining => (target - saved).clamp(0.0, double.infinity);
  bool get reached => saved >= target;

  SavingsGoal withSaved(double s) => SavingsGoal(id: id, name: name, target: target, saved: s);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'target': target, 'saved': saved};

  static SavingsGoal? tryFromJson(Object? raw) {
    try {
      final m = raw as Map<String, dynamic>;
      final target = (m['target'] as num).toDouble();
      final saved = ((m['saved'] as num?) ?? 0).toDouble();
      if (target <= 0 || target.isInfinite || saved.isNaN || saved < 0) return null;
      return SavingsGoal(id: m['id'] as String, name: m['name'] as String, target: target, saved: saved);
    } catch (_) {
      return null;
    }
  }
}
