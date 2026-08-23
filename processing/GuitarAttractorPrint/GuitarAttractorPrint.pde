import processing.sound.*;
import java.io.File;
import java.text.SimpleDateFormat;
import java.util.Date;

final int ART_WIDTH = 900;
final int ART_HEIGHT = 1125;
final int SESSION_DURATION_MS = 30 * 1000;
final int AUDIO_DEVICE_INDEX = 0;

final int STATE_READY = 0;
final int STATE_RECORDING = 1;
final int STATE_FINISHED = 2;

PGraphics artwork;
AudioAnalyzer audioAnalyzer;
DemoSignal demoSignal;
Composition composition;
EffectParameters effectParameters;
ArtworkExporter artworkExporter;

int sessionState = STATE_READY;
int sessionStartedAt = 0;
int artworkSeed = 1;
boolean demoMode = false;
boolean showHud = true;
String lastExportPath = "";

void settings() {
  size(ART_WIDTH, ART_HEIGHT, P2D);
  pixelDensity(1);
}

void setup() {
  frameRate(60);
  surface.setTitle("Guitar Attractor Print");

  artwork = createGraphics(ART_WIDTH, ART_HEIGHT, P2D);
  audioAnalyzer = new AudioAnalyzer(this, AUDIO_DEVICE_INDEX);
  demoSignal = new DemoSignal();
  effectParameters = new EffectParameters();
  composition = new Composition(this, artwork);
  artworkExporter = new ArtworkExporter(this);

  audioAnalyzer.start();
  if (!audioAnalyzer.isAvailable()) {
    demoMode = true;
  }
  prepareNewArtwork();
}

void draw() {
  audioAnalyzer.update();

  if (sessionState == STATE_RECORDING) {
    int elapsed = millis() - sessionStartedAt;
    AudioFeatures features = demoMode
      ? demoSignal.featuresFor(elapsed)
      : audioAnalyzer.getFeatures();

    effectParameters.updateFromAudio(features);
    composition.update(features, effectParameters, elapsed);

    if (elapsed >= SESSION_DURATION_MS) {
      finishSession();
    }
  }

  background(20);
  image(artwork, 0, 0, width, height);
  if (showHud) {
    drawHud();
  }
}

void prepareNewArtwork() {
  sessionState = STATE_READY;
  artworkSeed = max(1, (int)random(1, 999999999));
  effectParameters.reset();
  composition.reset(artworkSeed);
  audioAnalyzer.resetEvents();
  lastExportPath = "";
}

void startSession() {
  if (sessionState == STATE_RECORDING) {
    return;
  }
  artworkSeed = max(1, (int)random(1, 999999999));
  effectParameters.reset();
  composition.reset(artworkSeed);
  audioAnalyzer.resetEvents();
  demoSignal.reset();
  sessionStartedAt = millis();
  sessionState = STATE_RECORDING;
  lastExportPath = "";
}

void finishSession() {
  if (sessionState != STATE_RECORDING) {
    return;
  }
  sessionState = STATE_FINISHED;
  composition.finish();
  lastExportPath = artworkExporter.saveArtwork(artwork, artworkSeed);
}

void drawHud() {
  pushStyle();
  noStroke();
  fill(0, 185);
  rect(18, 18, 330, 112, 8);
  fill(255);
  textSize(14);

  String modeText = demoMode ? "DEMO SIGNAL" : "LIVE AUDIO";
  String stateText = "READY";
  float secondsLeft = SESSION_DURATION_MS / 1000.0;
  if (sessionState == STATE_RECORDING) {
    stateText = "RECORDING";
    secondsLeft = max(0, SESSION_DURATION_MS - (millis() - sessionStartedAt)) / 1000.0;
  } else if (sessionState == STATE_FINISHED) {
    stateText = "FINISHED";
    secondsLeft = 0;
  }

  text("GUITAR ATTRACTOR PRINT  /  " + modeText, 32, 44);
  text(stateText + "   " + nf(secondsLeft, 0, 1) + " s", 32, 69);
  text("SPACE start  ·  R reset  ·  S save", 32, 94);
  text("D demo/live  ·  H hide guide", 32, 116);
  popStyle();
}

void keyPressed() {
  if (key == ' ') {
    startSession();
  } else if (key == 'r' || key == 'R') {
    prepareNewArtwork();
  } else if (key == 's' || key == 'S') {
    lastExportPath = artworkExporter.saveArtwork(artwork, artworkSeed);
  } else if ((key == 'd' || key == 'D') && sessionState != STATE_RECORDING) {
    demoMode = !demoMode;
  } else if (key == 'h' || key == 'H') {
    showHud = !showHud;
  }
}

void stop() {
  audioAnalyzer.stop();
  super.stop();
}
