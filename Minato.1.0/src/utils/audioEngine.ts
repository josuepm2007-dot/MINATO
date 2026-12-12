import { EqPresetId, MusicTrack } from '../types/minato';

export const EQ_PRESETS: Record<Exclude<EqPresetId, 'custom'>, number[]> = {
  flat: [0, 0, 0, 0, 0],
  bass: [5, 3, 0, -1, 1],
  vocal: [-2, 1, 4, 3, 1],
  night: [-3, -1, 1, -2, -4],
};

class MinatoAudioEngine {
  private ctx: AudioContext | null = null;
  private masterGain: GainNode | null = null;
  private appGain: GainNode | null = null;
  private lowShelf: BiquadFilterNode | null = null;
  private midPeak: BiquadFilterNode | null = null;
  private highShelf: BiquadFilterNode | null = null;
  private analyser: AnalyserNode | null = null;
  private filter: BiquadFilterNode | null = null;
  private stepTimer: number | null = null;
  private step = 0;
  private active = false;
  private currentTrack: MusicTrack | null = null;
  private freqBins = new Uint8Array(64);
  private waveBins = new Uint8Array(128);

  private ensureContext(): boolean {
    if (typeof window === 'undefined') return false;
    if (!this.ctx) {
      const AudioCtx =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      if (!AudioCtx) return false;
      this.ctx = new AudioCtx();

      this.filter = this.ctx.createBiquadFilter();
      this.filter.type = 'lowpass';
      this.filter.frequency.value = 1800;
      this.filter.Q.value = 1.8;

      this.lowShelf = this.ctx.createBiquadFilter();
      this.lowShelf.type = 'lowshelf';
      this.lowShelf.frequency.value = 140;

      this.midPeak = this.ctx.createBiquadFilter();
      this.midPeak.type = 'peaking';
      this.midPeak.frequency.value = 1000;
      this.midPeak.Q.value = 1.1;

      this.highShelf = this.ctx.createBiquadFilter();
      this.highShelf.type = 'highshelf';
      this.highShelf.frequency.value = 3800;

      this.appGain = this.ctx.createGain();
      this.appGain.gain.value = 0.85;

      this.masterGain = this.ctx.createGain();
      this.masterGain.gain.value = 0.14;

      this.analyser = this.ctx.createAnalyser();
      this.analyser.fftSize = 128;
      this.analyser.smoothingTimeConstant = 0.45;
      this.freqBins = new Uint8Array(this.analyser.frequencyBinCount);
      this.waveBins = new Uint8Array(this.analyser.fftSize);

      this.filter.connect(this.lowShelf);
      this.lowShelf.connect(this.midPeak);
      this.midPeak.connect(this.highShelf);
      this.highShelf.connect(this.appGain);
      this.appGain.connect(this.masterGain);
      this.masterGain.connect(this.analyser);
      this.analyser.connect(this.ctx.destination);
    }
    return true;
  }

  public unlockAndStart(
    track: MusicTrack,
    volume: number,
    appVolume: number,
    muted: boolean,
    eqBands?: number[]
  ) {
    if (!this.ensureContext() || !this.ctx) return;
    if (this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
    this.setVolumes(volume, appVolume, muted);
    if (eqBands) this.setEqBands(eqBands);
    this.startLoop(track);
  }

  public setVolumes(systemVolume: number, appVolume: number, muted: boolean) {
    if (!this.masterGain || !this.appGain || !this.ctx) return;
    const sysTarget = muted ? 0 : Math.max(0, Math.min(1, systemVolume / 100)) * 0.24;
    const appTarget = Math.max(0, Math.min(1, appVolume / 100));
    this.masterGain.gain.setTargetAtTime(sysTarget, this.ctx.currentTime, 0.04);
    this.appGain.gain.setTargetAtTime(appTarget, this.ctx.currentTime, 0.04);
  }

  public setEqBands(bands: number[]) {
    if (!this.ctx || !this.lowShelf || !this.midPeak || !this.highShelf) return;
    const low = ((bands[0] ?? 0) + (bands[1] ?? 0)) * 0.65;
    const mid = bands[2] ?? 0;
    const high = ((bands[3] ?? 0) + (bands[4] ?? 0)) * 0.65;
    this.lowShelf.gain.setTargetAtTime(low, this.ctx.currentTime, 0.05);
    this.midPeak.gain.setTargetAtTime(mid, this.ctx.currentTime, 0.05);
    this.highShelf.gain.setTargetAtTime(high, this.ctx.currentTime, 0.05);
  }

  public startLoop(track: MusicTrack) {
    this.currentTrack = track;
    if (!this.ensureContext() || !this.ctx || this.ctx.state !== 'running') return;
    if (this.active && this.stepTimer) return;
    this.active = true;
    const beatMs = Math.round((60 / track.bpm) * 500);

    const playStep = () => {
      if (!this.active || !this.ctx || !this.filter || !this.currentTrack) return;
      if (this.ctx.state !== 'running') return;
      const now = this.ctx.currentTime;
      const roots = this.currentTrack.roots;
      const chordIdx = Math.floor(this.step / 4) % roots.length;
      const root = roots[chordIdx];
      const intervals = [1, 1.25, 1.5, 2];
      const arpNote = root * intervals[this.step % intervals.length];

      if (this.step % 4 === 0) {
        [root * 0.5, root, root * 1.5].forEach((freq) => {
          if (!this.ctx || !this.filter) return;
          const osc = this.ctx.createOscillator();
          const gain = this.ctx.createGain();
          osc.type = 'triangle';
          osc.frequency.setValueAtTime(freq, now);
          gain.gain.setValueAtTime(0.0001, now);
          gain.gain.linearRampToValueAtTime(0.09, now + 0.12);
          gain.gain.exponentialRampToValueAtTime(0.0008, now + 1.5);
          osc.connect(gain);
          gain.connect(this.filter);
          osc.start(now);
          osc.stop(now + 1.55);
        });
      }

      const pluck = this.ctx.createOscillator();
      const pluckGain = this.ctx.createGain();
      pluck.type = 'sine';
      pluck.frequency.setValueAtTime(arpNote, now);
      pluckGain.gain.setValueAtTime(0.0001, now);
      pluckGain.gain.linearRampToValueAtTime(0.075, now + 0.02);
      pluckGain.gain.exponentialRampToValueAtTime(0.0008, now + 0.32);
      pluck.connect(pluckGain);
      pluckGain.connect(this.filter);
      pluck.start(now);
      pluck.stop(now + 0.35);

      this.step = (this.step + 1) % 16;
    };

    playStep();
    this.stepTimer = window.setInterval(playStep, beatMs);
  }

  public updateTrack(track: MusicTrack, isPlaying: boolean) {
    this.currentTrack = track;
    if (isPlaying) {
      this.stopLoop();
      this.startLoop(track);
    }
  }

  public stopLoop() {
    this.active = false;
    if (this.stepTimer !== null) {
      window.clearInterval(this.stepTimer);
      this.stepTimer = null;
    }
  }

  public sampleBars(count: number, isPlaying: boolean, _position: number): number[] {
    if (this.analyser && this.ctx && this.ctx.state === 'running' && isPlaying) {
      this.analyser.getByteFrequencyData(this.freqBins);
      const hasEnergy = this.freqBins.some((v) => v > 4);
      if (hasEnergy) {
        return Array.from({ length: count }, (_, i) => {
          const binIdx = Math.min(this.freqBins.length - 1, Math.floor((i / count) * 24));
          const raw = this.freqBins[binIdx] / 255;
          const env = 0.35 + 0.65 * Math.exp(-Math.pow((i - count / 2) / (count * 0.36), 2));
          return Math.max(0.08, Math.min(1, raw * 1.35 * env + 0.08));
        });
      }
    }
    const t = typeof performance !== 'undefined' ? performance.now() * 0.0055 : _position * 3;
    return Array.from({ length: count }, (_, i) => {
      if (!isPlaying) return 0.07;
      const env = 0.25 + 0.75 * Math.exp(-Math.pow((i - count / 2) / (count * 0.32), 2));
      const pulse = 0.52 + 0.48 * Math.sin(t + i * 0.48) * Math.cos(i * 0.22 - t * 0.7);
      return Math.max(0.08, Math.min(1, env * pulse));
    });
  }

  public sampleWave(count: number, isPlaying: boolean, _position: number): number[] {
    if (this.analyser && this.ctx && this.ctx.state === 'running' && isPlaying) {
      this.analyser.getByteTimeDomainData(this.waveBins);
      const hasSignal = this.waveBins.some((v) => Math.abs(v - 128) > 2);
      if (hasSignal) {
        return Array.from({ length: count }, (_, i) => {
          const idx = Math.min(this.waveBins.length - 1, Math.floor((i / count) * this.waveBins.length));
          return Math.max(-1, Math.min(1, ((this.waveBins[idx] - 128) / 128) * 1.45));
        });
      }
    }
    const t = typeof performance !== 'undefined' ? performance.now() * 0.007 : _position * 5;
    return Array.from({ length: count }, (_, i) => {
      if (!isPlaying) return 0;
      const env = Math.sin((i / (count - 1)) * Math.PI);
      return env * 0.78 * Math.sin(t + i * 0.5) * Math.cos(i * 0.16 - t * 0.45);
    });
  }
}

export const audioEngine = new MinatoAudioEngine();
