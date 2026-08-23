class AudioFeatures {
  float amplitude;
  float low;
  float mid;
  float high;
  float centroid;
  float spectralFlux;
  float complexity;
  boolean event;
  boolean phraseStart;
}

class AudioAnalyzer {
  final int FFT_BANDS = 512;
  final float ASSUMED_SAMPLE_RATE = 44100.0;

  PApplet parent;
  int deviceIndex;
  AudioIn input;
  Amplitude amplitudeAnalyzer;
  FFT fft;
  float[] spectrum = new float[FFT_BANDS];
  float[] previousSpectrum = new float[FFT_BANDS];
  AudioFeatures features = new AudioFeatures();

  boolean available = false;
  boolean wasActive = false;
  float smoothedAmplitude = 0;
  float previousAmplitude = 0;
  float noiseFloor = 0.004;
  float fluxAverage = 0.001;
  int lastEventAt = -1000;
  int silentSince = 0;

  AudioAnalyzer(PApplet parent, int deviceIndex) {
    this.parent = parent;
    this.deviceIndex = deviceIndex;
  }

  void start() {
    try {
      input = new AudioIn(parent, deviceIndex);
      input.start();
      amplitudeAnalyzer = new Amplitude(parent);
      amplitudeAnalyzer.input(input);
      fft = new FFT(parent, FFT_BANDS);
      fft.input(input);
      available = true;
    }
    catch (RuntimeException error) {
      available = false;
      println("Audio input unavailable. Demo mode will be used.");
      println(error.getMessage());
    }
  }

  void update() {
    features.event = false;
    features.phraseStart = false;
    if (!available) {
      return;
    }

    float rawAmplitude = amplitudeAnalyzer.analyze();
    float smoothing = rawAmplitude > smoothedAmplitude ? 0.28 : 0.075;
    smoothedAmplitude = lerp(smoothedAmplitude, rawAmplitude, smoothing);

    if (smoothedAmplitude < noiseFloor * 1.8) {
      noiseFloor = lerp(noiseFloor, smoothedAmplitude, 0.008);
    }

    fft.analyze(spectrum);
    float rawFlux = 0;
    for (int i = 1; i < FFT_BANDS; i++) {
      float difference = spectrum[i] - previousSpectrum[i];
      if (difference > 0) {
        rawFlux += difference;
      }
      previousSpectrum[i] = spectrum[i];
    }
    rawFlux /= FFT_BANDS;
    fluxAverage = lerp(fluxAverage, rawFlux, 0.035);

    features.amplitude = constrain((smoothedAmplitude - noiseFloor) * 16.0, 0, 1);
    features.low = normalizedBand(60, 260, 45.0);
    features.mid = normalizedBand(260, 2100, 72.0);
    features.high = normalizedBand(2100, 7500, 115.0);
    features.centroid = spectralCentroid();
    features.spectralFlux = constrain(rawFlux * 150.0, 0, 1);
    features.complexity = constrain(
      0.52 * features.mid + 0.28 * features.high + 0.20 * features.low,
      0, 1
    );

    boolean active = features.amplitude > 0.025;
    int now = millis();
    int previousSilence = now - silentSince;
    boolean returningFromSilence = active && !wasActive && previousSilence > 260;
    float amplitudeRise = smoothedAmplitude - previousAmplitude;
    float adaptiveFluxThreshold = max(0.0009, fluxAverage * 2.15);
    boolean spectralChange = rawFlux > adaptiveFluxThreshold;
    boolean attack = amplitudeRise > 0.0055;

    if (active && (returningFromSilence || spectralChange || attack) && now - lastEventAt > 170) {
      features.event = true;
      features.phraseStart = returningFromSilence;
      lastEventAt = now;
    }

    if (!active && wasActive) {
      silentSince = now;
    }
    wasActive = active;
    previousAmplitude = smoothedAmplitude;
  }

  float normalizedBand(float fromHz, float toHz, float gain) {
    int from = constrain((int)(fromHz / (ASSUMED_SAMPLE_RATE * 0.5) * FFT_BANDS), 0, FFT_BANDS - 1);
    int to = constrain((int)(toHz / (ASSUMED_SAMPLE_RATE * 0.5) * FFT_BANDS), from + 1, FFT_BANDS);
    float total = 0;
    for (int i = from; i < to; i++) {
      total += spectrum[i];
    }
    return constrain((total / max(1, to - from)) * gain, 0, 1);
  }

  float spectralCentroid() {
    float weighted = 0;
    float total = 0;
    int usefulBands = min(FFT_BANDS, 190);
    for (int i = 1; i < usefulBands; i++) {
      weighted += i * spectrum[i];
      total += spectrum[i];
    }
    if (total < 0.000001) {
      return 0.35;
    }
    return constrain((weighted / total) / usefulBands, 0, 1);
  }

  AudioFeatures getFeatures() {
    return features;
  }

  boolean isAvailable() {
    return available;
  }

  void resetEvents() {
    wasActive = false;
    lastEventAt = millis() - 1000;
    silentSince = millis() - 1000;
    previousAmplitude = smoothedAmplitude;
    arrayCopy(spectrum, previousSpectrum);
  }

  void stop() {
    if (input != null) {
      input.stop();
    }
  }
}

class DemoSignal {
  int previousStep = -1;

  void reset() {
    previousStep = -1;
  }

  AudioFeatures featuresFor(int elapsed) {
    AudioFeatures f = new AudioFeatures();
    int step = elapsed / 430;
    float phase = elapsed * 0.001;

    f.amplitude = 0.30 + 0.30 * abs(sin(phase * 1.7));
    f.low = 0.25 + 0.25 * abs(sin(phase * 0.58));
    f.mid = 0.35 + 0.38 * abs(sin(phase * 0.91 + 1.3));
    f.high = 0.15 + 0.32 * abs(sin(phase * 1.31 + 2.1));
    f.centroid = 0.18 + 0.68 * abs(sin(phase * 0.43));
    f.spectralFlux = 0.45;
    f.complexity = constrain(0.55 * f.mid + 0.25 * f.high + 0.20 * f.low, 0, 1);
    f.event = step != previousStep;
    f.phraseStart = f.event && step % 7 == 0;
    previousStep = step;
    return f;
  }
}
