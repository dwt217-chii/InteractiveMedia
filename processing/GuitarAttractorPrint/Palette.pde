class ArtPalette {
  String name;
  int paper;
  int[] inks;

  ArtPalette(String name, int paper, int[] inks) {
    this.name = name;
    this.paper = paper;
    this.inks = inks;
  }

  int ink(int index) {
    return inks[(index % inks.length + inks.length) % inks.length];
  }

  int inkCount() {
    return inks.length;
  }
}

class PaletteManager {
  PApplet parent;
  ArrayList<ArtPalette> palettes = new ArrayList<ArtPalette>();

  PaletteManager(PApplet parent) {
    this.parent = parent;
    loadPalettes();
  }

  void loadPalettes() {
    try {
      JSONObject root = parent.loadJSONObject("palettes.json");
      JSONArray list = root.getJSONArray("palettes");
      for (int i = 0; i < list.size(); i++) {
        JSONObject item = list.getJSONObject(i);
        JSONArray inkValues = item.getJSONArray("inks");
        int[] inks = new int[inkValues.size()];
        for (int j = 0; j < inkValues.size(); j++) {
          inks[j] = parseColor(inkValues.getString(j));
        }
        palettes.add(new ArtPalette(
          item.getString("name"),
          parseColor(item.getString("paper")),
          inks
        ));
      }
    }
    catch (RuntimeException error) {
      println("Could not load palettes.json; using the built-in palette.");
    }

    if (palettes.size() == 0) {
      palettes.add(new ArtPalette(
        "signal-blue",
        parent.color(242, 238, 223),
        new int[] {
          parent.color(29, 35, 42),
          parent.color(17, 127, 209),
          parent.color(240, 78, 62),
          parent.color(244, 192, 40)
        }
      ));
    }
  }

  int parseColor(String value) {
    String cleaned = value.replace("#", "");
    return parent.unhex("FF" + cleaned);
  }

  ArtPalette choose(int seed) {
    return palettes.get(abs(seed) % palettes.size());
  }
}
