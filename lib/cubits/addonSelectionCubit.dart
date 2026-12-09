import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/models/addon.dart';
class AddonSelectionState {
  final Map<String, Set<String>> picked;
  const AddonSelectionState({this.picked = const {}});
  Set<String> pickedIn(String groupId) => picked[groupId] ?? const {};
  bool isPicked(String groupId, String optionId) =>
      pickedIn(groupId).contains(optionId);
  List<String> get selectedIds =>
      picked.values.expand((Set<String> ids) => ids).toList();
  bool get isEmpty => selectedIds.isEmpty;
}
class AddonSelectionCubit extends Cubit<AddonSelectionState> {
  final List<AddonGroup> groups;
  AddonSelectionCubit({this.groups = const []})
    : super(const AddonSelectionState());
  AddonGroup? _groupById(String groupId) {
    for (final AddonGroup g in groups) {
      if (g.id == groupId) return g;
    }
    return null;
  }
  bool toggle(String groupId, String optionId) {
    final AddonGroup? group = _groupById(groupId);
    if (group == null) return false;
    final Map<String, Set<String>> next = {
      for (final MapEntry<String, Set<String>> e in state.picked.entries)
        e.key: Set<String>.from(e.value),
    };
    final Set<String> current = next.putIfAbsent(groupId, () => <String>{});
    final bool isPicked = current.contains(optionId);
    if (group.isSingleSelect) {
      current.clear();
      if (!isPicked) current.add(optionId);
      emit(AddonSelectionState(picked: next));
      return true;
    }
    if (isPicked) {
      current.remove(optionId);
      emit(AddonSelectionState(picked: next));
      return true;
    }
    if (current.length >= group.effectiveMax) return false;
    current.add(optionId);
    emit(AddonSelectionState(picked: next));
    return true;
  }
  void clearGroup(String groupId) {
    if (state.pickedIn(groupId).isEmpty) return;
    final Map<String, Set<String>> next = {
      for (final MapEntry<String, Set<String>> e in state.picked.entries)
        e.key: Set<String>.from(e.value),
    };
    next.remove(groupId);
    emit(AddonSelectionState(picked: next));
  }
  double get addonTotal {
    double total = 0;
    for (final AddonGroup group in groups) {
      final Set<String> ids = state.pickedIn(group.id);
      for (final AddonOption option in group.options) {
        if (ids.contains(option.id)) total += option.effectivePrice;
      }
    }
    return total;
  }
  List<AddonOption> get selectedOptions => [
    for (final AddonGroup group in groups)
      for (final AddonOption option in group.options)
        if (state.isPicked(group.id, option.id)) option,
  ];
}