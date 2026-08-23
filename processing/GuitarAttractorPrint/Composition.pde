class Composition {
  final int MAX_EVENTS = 58;
  final float MAX_INK_BUDGET = 72.0;

  PApplet parent;
  PGraphics pg;
  PaletteManager paletteManager;
  ArtPalette palette;
  ArrayList<AttractorPath> paths = new ArrayList<AttractorPath>();
  float[] pathProgress;
  int seed;
  int eventCount = 0;
  float inkBudget = 0;
  int lastDrawAt = -1000;
  boolean finished = false;

  Composition(PApplet parent, PGraphics pg) {
    this.parent = parent;
    this.pg = pg;
    paletteManager = new PaletteManager(parent);
  }

  void reset(int newSeed) {
    seed = newSeed;
    randomSeed(seed);
    noiseSeed(seed);
    eventCount = 0;
    inkBudget = 0;
    lastDrawAt = -1000;
    finished = false;
    palette = paletteManager.choose(seed);

    paths.clear();
    int pathCount = 3 + (seed % 2);
    for (int i = 0; i < pathCount; i++) {
      paths.add(makePath(i, pathCount));
    }
    pathProgress = new float[pathCount];
    for (int i = 0; i < pathCount; i++) {
      pathProgress[i] = random(0.04, 0.20);
    }

    drawFoundation();
  }

  void update(AudioFeatures f, EffectParameters effects, int elapsed) {
    if (finished || !f.event || millis() - lastDrawAt < 145) {
      return;
    }
    if (eventCount >= MAX_EVENTS || inkBudget >= MAX_INK_BUDGET) {
      return;
    }

    int pathIndex = constrain((int)(f.centroid * paths.size()), 0, paths.size() - 1);
    if (f.phraseStart) {
      pathIndex = (eventCount / 7) % paths.size();
    }

    AttractorPath path = paths.get(pathIndex);
    float t = pathProgress[pathIndex];
    float timeZone = constrain(elapsed / (float)SESSION_DURATION_MS, 0, 1);
    t = constrain(0.68 * t + 0.32 * timeZone + random(-0.035, 0.035), 0.04, 0.96);

    float chordWeight = constrain((f.low + f.mid) * 0.65 - f.high * 0.20, 0, 1);
    if (f.phraseStart || chordWeight > 0.47) {
      drawStructuralBlock(path, t, f, effects);
      inkBudget += 1.25 + chordWeight;
    }
    drawMarkCluster(path, t, f, effects);

    pathProgress[pathIndex] += 0.035 + f.complexity * 0.045 + random(0.005, 0.024);
    if (pathProgress[pathIndex] > 0.96) {
      pathProgress[pathIndex] = random(0.05, 0.18);
    }
    inkBudget += 0.7 + f.complexity * 0.8 + effects.feedback * 0.35;
    eventCount++;
    lastDrawAt = millis();
  }

  void finish() {
    if (finished) {
      return;
    }
    finished = true;
    drawRegistrationMarks();
  }

  AttractorPath makePath(int index, int count) {
    float margin = min(width, height) * 0.07;
    float y0 = map(index, 0, max(1, count - 1), margin, height - margin);
    float y3 = map((index * 2 + 1) % count, 0, max(1, count - 1), margin, height - margin);

    PVector start;
    PVector end;
    if (index % 2 == 0) {
      start = new PVector(-margin, y0 + random(-140, 140));
      end = new PVector(width + margin, y3 + random(-140, 140));
    } else {
      start = new PVector(random(margin, width - margin), -margin);
      end = new PVector(random(margin, width - margin), height + margin);
    }

    PVector attractor = new PVector(
      width * random(0.28, 0.72),
      height * random(0.25, 0.75)
    );
    PVector controlA = PVector.lerp(start, attractor, random(0.64, 0.90));
    PVector controlB = PVector.lerp(end, attractor, random(0.62, 0.88));
    controlA.add(random(-120, 120), random(-120, 120));
    controlB.add(random(-120, 120), random(-120, 120));
    return new AttractorPath(start, controlA, controlB, end);
  }

  void drawFoundation() {
    pg.beginDraw();
    pg.background(palette.paper);
    pg.noStroke();

    // A few large, flat fields give the result the weight of a print rather
    // than the look of a particle visualizer.
    int fieldCount = 2 + seed % 2;
    for (int i = 0; i < fieldCount; i++) {
      AttractorPath path = paths.get(i % paths.size());
      float from = random(0.05, 0.38);
      float to = min(0.95, from + random(0.20, 0.46));
      float widthValue = random(46, 128);
      int ink = palette.ink((i + 1) % palette.inkCount());
      drawRibbon(path, from, to, widthValue, ink);
    }

    pg.stroke(red(palette.paper) * 0.75, green(palette.paper) * 0.75, blue(palette.paper) * 0.75, 18);
    pg.strokeWeight(1);
    for (int i = 0; i < 2600; i++) {
      pg.point(random(width), random(height));
    }
    pg.endDraw();
  }

  void drawRibbon(AttractorPath path, float from, float to, float ribbonWidth, int ink) {
    pg.fill(ink);
    pg.noStroke();
    pg.beginShape(QUAD_STRIP);
    int steps = 38;
    for (int i = 0; i <= steps; i++) {
      float t = lerp(from, to, i / (float)steps);
      PVector point = path.point(t);
      PVector tangent = path.tangent(t);
      PVector normal = new PVector(-tangent.y, tangent.x);
      normal.normalize();
      float modulation = 0.72 + 0.28 * noise(seed * 0.01 + t * 5.0);
      normal.mult(ribbonWidth * 0.5 * modulation);
      pg.vertex(point.x + normal.x, point.y + normal.y);
      pg.vertex(point.x - normal.x, point.y - normal.y);
    }
    pg.endShape();
  }

  void drawStructuralBlock(AttractorPath path, float t, AudioFeatures f, EffectParameters effects) {
    PVector point = path.point(t);
    PVector tangent = path.tangent(t);
    float angle = atan2(tangent.y, tangent.x);
    float chordWeight = constrain((f.low + f.mid) * 0.58, 0, 1);
    float blockWidth = lerp(38, 150, chordWeight);
    float blockHeight = lerp(18, 72, f.complexity);

    pg.beginDraw();
    pg.pushMatrix();
    pg.translate(point.x, point.y);
    pg.rotate(angle + random(-0.18, 0.18));
    pg.rectMode(CENTER);
    pg.noStroke();
    int ink = palette.ink(1 + eventCount % max(1, palette.inkCount() - 1));
    pg.fill(ink);
    pg.rect(random(-24, 24), random(-18, 18), blockWidth, blockHeight);

    if (effects.wetMix > 0.40) {
      pg.fill(palette.ink((eventCount + 2) % palette.inkCount()), 210);
      pg.rect(
        random(-15, 15),
        random(-10, 10),
        blockWidth * random(0.25, 0.58),
        blockHeight * random(0.35, 0.82)
      );
    }
    pg.popMatrix();
    pg.endDraw();
  }

  void drawMarkCluster(AttractorPath path, float t, AudioFeatures f, EffectParameters effects) {
    PVector point = path.point(t);
    PVector tangent = path.tangent(t);
    float angle = atan2(tangent.y, tangent.x);
    int count = constrain(4 + (int)(f.complexity * 8) + (int)(effects.gain * 4), 4, 16);
    int repeats = 1 + (int)(effects.feedback * 2.9);
    float spacing = lerp(4, 18, effects.delayTime);
    float jitter = lerp(1.5, 14, effects.drive);
    float markLength = lerp(10, 58, constrain(f.mid + 0.35 * f.low, 0, 1));
    float markThickness = lerp(3, 15, f.amplitude);

    pg.beginDraw();
    pg.rectMode(CENTER);
    pg.noStroke();
    for (int echo = 0; echo < repeats; echo++) {
      float echoOffset = echo * spacing;
      for (int i = 0; i < count; i++) {
        float localT = constrain(t + (i - count * 0.5) * 0.0045, 0, 1);
        PVector p = path.point(localT);
        PVector tan = path.tangent(localT);
        float localAngle = atan2(tan.y, tan.x);
        PVector normal = new PVector(-tan.y, tan.x);
        normal.normalize();

        float side = (i - count * 0.5) * (markThickness * 0.86);
        p.add(normal.x * (side + echoOffset), normal.y * (side + echoOffset));
        p.add(random(-jitter, jitter), random(-jitter, jitter));

        pg.pushMatrix();
        pg.translate(p.x, p.y);
        pg.rotate(localAngle + random(-0.12, 0.12) * effects.drive);
        int colorIndex = (eventCount + i / 3 + echo) % palette.inkCount();
        int ink = palette.ink(colorIndex);
        pg.fill(ink, echo == 0 ? 245 : 190);

        float lengthVariation = markLength * random(0.48, 1.25);
        float thicknessVariation = markThickness * random(0.55, 1.30);
        if ((i + eventCount) % 5 == 0) {
          lengthVariation *= 1.8;
        }
        pg.rect(0, 0, lengthVariation, thicknessVariation);

        if (effects.drive > 0.46 && random(1) < effects.drive * 0.42) {
          pg.fill(palette.paper);
          pg.rect(
            random(-lengthVariation * 0.22, lengthVariation * 0.22),
            0,
            lengthVariation * random(0.08, 0.26),
            thicknessVariation * 1.25
          );
        }
        pg.popMatrix();
      }
    }

    if (f.centroid > 0.48 || f.high > 0.44) {
      pg.pushMatrix();
      pg.translate(point.x, point.y);
      pg.rotate(angle + HALF_PI + random(-0.24, 0.24));
      pg.fill(palette.ink((eventCount + 1) % palette.inkCount()));
      pg.rect(0, 0, random(42, 145), random(2, 6));
      pg.popMatrix();
    }
    pg.endDraw();
  }

  void drawRegistrationMarks() {
    pg.beginDraw();
    pg.noStroke();
    for (int i = 0; i < 9; i++) {
      pg.fill(palette.ink(i % palette.inkCount()), 185);
      pg.rect(random(34, width - 34), random(34, height - 34), random(2, 7), random(2, 7));
    }
    pg.endDraw();
  }
}

class AttractorPath {
  PVector p0;
  PVector p1;
  PVector p2;
  PVector p3;

  AttractorPath(PVector p0, PVector p1, PVector p2, PVector p3) {
    this.p0 = p0;
    this.p1 = p1;
    this.p2 = p2;
    this.p3 = p3;
  }

  PVector point(float t) {
    return new PVector(
      bezierPoint(p0.x, p1.x, p2.x, p3.x, t),
      bezierPoint(p0.y, p1.y, p2.y, p3.y, t)
    );
  }

  PVector tangent(float t) {
    PVector result = new PVector(
      bezierTangent(p0.x, p1.x, p2.x, p3.x, t),
      bezierTangent(p0.y, p1.y, p2.y, p3.y, t)
    );
    if (result.magSq() < 0.0001) {
      result.set(1, 0);
    }
    result.normalize();
    return result;
  }
}
