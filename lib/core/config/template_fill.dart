extension TemplateFill on String {
  // "{n} new trades".fill({'n': 3})
  String fill(Map<String, Object?> args) {
    var out = this;
    args.forEach((name, value) => out = out.replaceAll('{$name}', '$value'));
    return out;
  }
}
