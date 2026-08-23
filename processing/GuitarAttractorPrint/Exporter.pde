class ArtworkExporter {
  PApplet parent;

  ArtworkExporter(PApplet parent) {
    this.parent = parent;
  }

  String saveArtwork(PGraphics artwork, int seed) {
    String directory = parent.sketchPath("exports");
    File outputDirectory = new File(directory);
    if (!outputDirectory.exists()) {
      outputDirectory.mkdirs();
    }

    String timestamp = new SimpleDateFormat("yyyyMMdd-HHmmss").format(new Date());
    String filename = "guitar-attractor-" + timestamp + "-" + seed + ".png";
    String path = new File(outputDirectory, filename).getAbsolutePath();
    artwork.save(path);
    println("Artwork saved: " + path);
    return path;
  }
}
