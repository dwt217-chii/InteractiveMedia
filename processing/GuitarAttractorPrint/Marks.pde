// Shared visual parameters. Arduino Serial input can later call
// applyArduino() without changing the composition engine.

class EffectParameters {
  float gain;
  float drive;
  float delayTime;
  float feedback;
  float wetMix;
  boolean externalControl = false;

  void reset() {
    gain = 0.42;
    drive = 0.22;
    delayTime = 0.32;
    feedback = 0.18;
    wetMix = 0.28;
    externalControl = false;
  }

  void updateFromAudio(AudioFeatures f) {
    if (externalControl) {
      return;
    }

    // Visual stand-ins until the effect pedal sends real knob positions.
    gain = lerp(gain, constrain(f.amplitude * 1.15, 0, 1), 0.08);
    drive = lerp(drive, constrain(f.high * 0.75 + f.spectralFlux * 0.35, 0, 1), 0.06);
    delayTime = lerp(delayTime, constrain(0.20 + f.centroid * 0.62, 0, 1), 0.035);
    feedback = lerp(feedback, constrain(f.low * 0.35 + f.mid * 0.38, 0, 1), 0.035);
    wetMix = lerp(wetMix, constrain(f.complexity * 0.85, 0, 1), 0.045);
  }

  void applyArduino(float gainValue, float driveValue, float delayValue, float feedbackValue, float wetValue) {
    externalControl = true;
    gain = constrain(gainValue, 0, 1);
    drive = constrain(driveValue, 0, 1);
    delayTime = constrain(delayValue, 0, 1);
    feedback = constrain(feedbackValue, 0, 1);
    wetMix = constrain(wetValue, 0, 1);
  }

  void releaseArduinoControl() {
    externalControl = false;
  }
}
