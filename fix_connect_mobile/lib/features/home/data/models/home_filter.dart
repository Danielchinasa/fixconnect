class HomeFilter {
  final String? category;
  final double minRating;
  final bool verifiedOnly;
  final String? area;

  const HomeFilter({
    this.category,
    this.minRating = 0,
    this.verifiedOnly = false,
    this.area,
  });

  static const empty = HomeFilter();

  bool get isActive =>
      category != null ||
      minRating > 0 ||
      verifiedOnly ||
      (area != null && area!.trim().isNotEmpty);

  HomeFilter reset() => const HomeFilter();
}
