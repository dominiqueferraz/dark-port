/// Saved symbol preferences retained for later Machine theme adaptations.
enum PartSymbols {
  drafting('drafting'),
  schematic('schematic'),
  pictogram('pictogram'),
  glass('glass'),
  survey('survey-parts'),
  harborWorkshop('harbor-workshop'),
  brass('brass');

  const PartSymbols(this.id);
  final String id;
  static const all = values;
  static const standard = [drafting, schematic, pictogram];
  static const fallback = drafting;
  static PartSymbols standardById(String? id) =>
      standard.firstWhere((p) => p.id == id, orElse: () => fallback);
}
