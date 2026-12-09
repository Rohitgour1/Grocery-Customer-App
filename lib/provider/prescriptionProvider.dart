import 'package:project/helper/utils/generalImports.dart';

/// One prescription group: a set of product variants covered by one or more
/// prescription images. Sent to place_order as
/// `prescriptions[i][product_variant_ids]` + `prescriptions[i][images][]`.
class PrescriptionGroup {
  final List<String> variantIds;
  final List<File> images;

  PrescriptionGroup({required this.variantIds, required this.images});
}

/// Holds the prescription state built on the CART screen and consumed at
/// place_order (cart → checkout → order). Cleared on order success, module
/// switch and cart clear.
///
/// Rules (per product requirements):
/// - A group may cover multiple products; a product sits in one group at most.
/// - A group must have >= 1 image to count as coverage.
/// - A pharmacy product with `require_prescription == "1"` must be covered by
///   at least one group before checkout is allowed.
class PrescriptionProvider extends ChangeNotifier {
  /// Variants currently ticked for the next "Attach Prescription" action.
  final List<String> selectedVariantIds = [];

  final List<PrescriptionGroup> groups = [];

  bool isSelected(String variantId) => selectedVariantIds.contains(variantId);

  void toggleSelect(String variantId) {
    if (selectedVariantIds.contains(variantId)) {
      selectedVariantIds.remove(variantId);
    } else {
      if (groupIndexOf(variantId) != -1) return;
      selectedVariantIds.add(variantId);
    }
    notifyListeners();
  }

  void clearSelection() {
    selectedVariantIds.clear();
    notifyListeners();
  }

  /// Tick every variant in [variantIds] that isn't selected or grouped yet.
  void selectAll(Iterable<String> variantIds) {
    bool changed = false;
    for (final String id in variantIds) {
      if (!selectedVariantIds.contains(id) && groupIndexOf(id) == -1) {
        selectedVariantIds.add(id);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  /// Action (a): group the currently selected products with [images].
  void createGroupFromSelection(List<File> images) {
    if (selectedVariantIds.isEmpty || images.isEmpty) return;
    groups.add(
      PrescriptionGroup(
        variantIds: List<String>.from(selectedVariantIds),
        images: List<File>.from(images),
      ),
    );
    selectedVariantIds.clear();
    notifyListeners();
  }

  /// Action (b): group a single product with [images].
  void createGroupForSingle(String variantId, List<File> images) {
    if (images.isEmpty || groupIndexOf(variantId) != -1) return;
    groups.add(
      PrescriptionGroup(
        variantIds: [variantId],
        images: List<File>.from(images),
      ),
    );
    selectedVariantIds.remove(variantId);
    notifyListeners();
  }

  void addImagesToGroup(int groupIndex, List<File> images) {
    if (groupIndex < 0 || groupIndex >= groups.length || images.isEmpty) return;
    groups[groupIndex].images.addAll(images);
    notifyListeners();
  }

  /// Removes one image; drops the whole group if it becomes image-less.
  void removeImageFromGroup(int groupIndex, int imageIndex) {
    if (groupIndex < 0 || groupIndex >= groups.length) return;
    final List<File> imgs = groups[groupIndex].images;
    if (imageIndex < 0 || imageIndex >= imgs.length) return;
    imgs.removeAt(imageIndex);
    if (imgs.isEmpty) groups.removeAt(groupIndex);
    notifyListeners();
  }

  void removeGroup(int groupIndex) {
    if (groupIndex < 0 || groupIndex >= groups.length) return;
    groups.removeAt(groupIndex);
    notifyListeners();
  }

  /// Index of the group holding [variantId], or -1.
  int groupIndexOf(String variantId) =>
      groups.indexWhere((g) => g.variantIds.contains(variantId));

  /// 1-based number of the group covering [variantId], or -1 if uncovered.
  int coveringGroupNumber(String variantId) {
    final int index = groupIndexOf(variantId);
    return index != -1 && groups[index].images.isNotEmpty ? index + 1 : -1;
  }

  bool isCovered(String variantId) => coveringGroupNumber(variantId) != -1;

  int coveredCount(List<String> requiredVariantIds) =>
      requiredVariantIds.where(isCovered).length;

  bool allCovered(List<String> requiredVariantIds) =>
      requiredVariantIds.every(isCovered);

  void clear() {
    selectedVariantIds.clear();
    groups.clear();
    notifyListeners();
  }

  /// Prune state to match the current cart. Call after a cart fetch: any
  /// variant no longer in the cart is dropped from the selection and from every
  /// group; a group left with no variants is deleted (its images went with the
  /// product). Keeps multi-product groups alive for their remaining products.
  /// NOTE: never call during build — it notifies listeners.
  void reconcile(List<String> cartVariantIds) {
    bool changed = false;

    final int selBefore = selectedVariantIds.length;
    selectedVariantIds.removeWhere((v) => !cartVariantIds.contains(v));
    if (selectedVariantIds.length != selBefore) changed = true;

    for (int i = groups.length - 1; i >= 0; i--) {
      final int before = groups[i].variantIds.length;
      groups[i].variantIds.removeWhere((v) => !cartVariantIds.contains(v));
      if (groups[i].variantIds.length != before) changed = true;
      if (groups[i].variantIds.isEmpty) {
        groups.removeAt(i);
        changed = true;
      }
    }

    if (changed) notifyListeners();
  }
}
