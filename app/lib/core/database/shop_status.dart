/// Four-state machine bridging Wishlist and Memory Library.
enum ShopStatus {
  wishlist('wishlist', '想去', '想去'),
  mustRevisit('mustRevisit', '必二刷', '必二刷'),
  casual('casual', '顺路可吃', '顺路'),
  avoided('avoided', '已拔草', '已拔草');

  const ShopStatus(this.storageKey, this.label, this.compactLabel);

  final String storageKey;
  final String label;
  final String compactLabel;

  bool get isCheckedIn => this != ShopStatus.wishlist;

  bool get showsDecayBar =>
      this == ShopStatus.mustRevisit || this == ShopStatus.casual;

  static ShopStatus fromStorageKey(String key) {
    return ShopStatus.values.firstWhere(
      (ShopStatus s) => s.storageKey == key,
      orElse: () => ShopStatus.mustRevisit,
    );
  }
}
