/// Five-state machine bridging Wishlist and Memory Library.
enum ShopStatus {
  wishlist('wishlist', '想去', '想去'),
  mustRevisit('mustRevisit', '心头好', '心头好'),
  casual('casual', '可再去', '可再去'),
  triedOnce('triedOnce', '止于一刷', '止于一刷'),
  avoided('avoided', '不再去', '不再去');

  const ShopStatus(this.storageKey, this.label, this.compactLabel);

  final String storageKey;
  final String label;
  final String compactLabel;

  bool get isCheckedIn => this != ShopStatus.wishlist;

  /// Whether this shop participates in proactive recommendations.
  bool get isRecommendable =>
      this != ShopStatus.triedOnce && this != ShopStatus.avoided;

  bool get showsDecayBar =>
      this == ShopStatus.mustRevisit || this == ShopStatus.casual;

  static ShopStatus fromStorageKey(String key) {
    return ShopStatus.values.firstWhere(
      (ShopStatus s) => s.storageKey == key,
      orElse: () => ShopStatus.mustRevisit,
    );
  }
}
