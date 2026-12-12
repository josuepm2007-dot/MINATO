import React, { useEffect, useRef, useState } from 'react';
import {
  AudioWaveform,
  BarChart3,
  Bluetooth,
  Clock,
  Disc3,
  ExternalLink,
  Heart,
  ListMusic,
  MicVocal,
  Monitor,
  Music,
  Pause,
  Play,
  Repeat,
  Repeat1,
  Shuffle,
  SkipBack,
  SkipForward,
  Sliders,
  Speaker,
  Volume2,
} from 'lucide-react';
import {
  AudioSinkId,
  EqPresetId,
  MprisPlayerId,
  MusicTrack,
  VisualizerMode,
} from '../../types/minato';
import { audioEngine } from '../../utils/audioEngine';

interface MusicTabProps {
  tracks: MusicTrack[];
  currentTrack: MusicTrack;
  isPlaying: boolean;
  position: number;
  volume: number;
  appVolume: number;
  mprisPlayer: MprisPlayerId;
  audioSink: AudioSinkId;
  connectedBtName: string | null;
  eqPreset: EqPresetId;
  eqBands: number[];
  likedTrackIds: string[];
  sleepTimerSec: number | null;
  visualizerMode: VisualizerMode;
  lyricsOnCover: boolean;
  shuffleOn: boolean;
  loopMode: 'None' | 'Playlist' | 'Track';
  onSelectTrack: (trackId: string) => void;
  onPlayPause: () => void;
  onPrev: () => void;
  onNext: () => void;
  onSeek: (sec: number) => void;
  onVolumeChange: (val: number) => void;
  onAppVolumeChange: (val: number) => void;
  onSetMprisPlayer: (p: MprisPlayerId) => void;
  onSetAudioSink: (s: AudioSinkId) => void;
  onSetEqPreset: (p: EqPresetId) => void;
  onSetEqBand: (idx: number, gain: number) => void;
  onToggleLike: (id: string) => void;
  onSetSleepTimer: (minutes: number | null) => void;
  onSetVisualizerMode: (mode: VisualizerMode) => void;
  onToggleLyricsOnCover: () => void;
  onToggleShuffle: () => void;
  onCycleLoop: () => void;
  onSetLoopMode: (mode: 'None' | 'Playlist' | 'Track') => void;
  onOpenSpotifyApp: () => void;
}

const EQ_LABELS = ['60Hz', '230Hz', '910Hz', '3.6k', '14k'];

const MPRIS_PLAYERS: { id: MprisPlayerId; label: string; dot: string }[] = [
  { id: 'spotify', label: 'Spotify', dot: '#2EE66B' },
  { id: 'firefox', label: 'Firefox', dot: '#FF8A3D' },
  { id: 'elisa', label: 'Elisa', dot: '#00E5FF' },
];

const EQ_PRESET_BUTTONS: { id: Exclude<EqPresetId, 'custom'>; label: string }[] = [
  { id: 'flat', label: 'Plano' },
  { id: 'bass', label: 'Graves+' },
  { id: 'vocal', label: 'Vocal' },
  { id: 'night', label: 'Nocturno' },
];

function fmt(s: number): string {
  const t = Math.max(0, Math.floor(s));
  return `${String(Math.floor(t / 60)).padStart(2, '0')}:${String(t % 60).padStart(2, '0')}`;
}

export const MusicTab: React.FC<MusicTabProps> = ({
  tracks,
  currentTrack,
  isPlaying,
  position,
  volume,
  appVolume,
  mprisPlayer,
  audioSink,
  connectedBtName,
  eqPreset,
  eqBands,
  likedTrackIds,
  sleepTimerSec,
  visualizerMode,
  lyricsOnCover,
  shuffleOn,
  loopMode,
  onSelectTrack,
  onPlayPause,
  onPrev,
  onNext,
  onSeek,
  onVolumeChange,
  onAppVolumeChange,
  onSetMprisPlayer,
  onSetAudioSink,
  onSetEqPreset,
  onSetEqBand,
  onToggleLike,
  onSetSleepTimer,
  onSetVisualizerMode,
  onToggleLyricsOnCover,
  onToggleShuffle,
  onCycleLoop,
  onSetLoopMode,
  onOpenSpotifyApp,
}) => {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const positionRef = useRef(position);
  positionRef.current = position;
  const smoothedBarsRef = useRef<Float32Array>(new Float32Array(36));
  const peakCapsRef = useRef<Float32Array>(new Float32Array(36));
  const smoothedWaveRef = useRef<Float32Array>(new Float32Array(44));
  const [rightPane, setRightPane] = useState<'playlist' | 'lyrics' | 'eq'>('playlist');

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let rafId = 0;

    const render = () => {
      const rect = canvas.getBoundingClientRect();
      const width = Math.max(120, Math.floor(rect.width));
      const height = Math.max(40, Math.floor(rect.height));
      const dpr = Math.min(window.devicePixelRatio || 1, 2);

      if (canvas.width !== width * dpr || canvas.height !== height * dpr) {
        canvas.width = width * dpr;
        canvas.height = height * dpr;
      }

      ctx.save();
      ctx.scale(dpr, dpr);
      ctx.clearRect(0, 0, width, height);

      if (visualizerMode === 'bars') {
        const count = 36;
        const raw = audioEngine.sampleBars(count, isPlaying, positionRef.current);
        const smoothed = smoothedBarsRef.current;
        const peaks = peakCapsRef.current;
        const gap = 3;
        const barW = Math.max(2, (width - gap * (count - 1)) / count);

        const grad = ctx.createLinearGradient(0, height, 0, 2);
        grad.addColorStop(0, '#5B2BD9');
        grad.addColorStop(0.55, '#B84DFF');
        grad.addColorStop(1, '#00E5FF');

        for (let i = 0; i < count; i++) {
          const target = raw[i] ?? 0.06;
          // Fast attack, snappy decay
          smoothed[i] =
            target > smoothed[i]
              ? smoothed[i] + (target - smoothed[i]) * 0.58
              : smoothed[i] + (target - smoothed[i]) * 0.24;

          if (smoothed[i] >= peaks[i]) {
            peaks[i] = smoothed[i];
          } else {
            peaks[i] = Math.max(smoothed[i], peaks[i] - 0.016);
          }

          const barH = Math.max(3, smoothed[i] * (height - 7));
          const x = i * (barW + gap);
          const y = height - barH;
          const r = Math.min(barW / 2, 3);

          ctx.fillStyle = grad;
          ctx.beginPath();
          ctx.roundRect(x, y, barW, barH, r);
          ctx.fill();

          // Crisp floating peak cap
          const capY = Math.max(1, height - peaks[i] * (height - 7) - 3);
          ctx.fillStyle = isPlaying ? '#9CF6FF' : 'rgba(156, 246, 255, 0.35)';
          ctx.fillRect(x, capY, barW, 2);
        }
      } else {
        const count = 44;
        const raw = audioEngine.sampleWave(count, isPlaying, positionRef.current);
        const smoothed = smoothedWaveRef.current;
        const midY = height / 2;
        const amp = height * 0.42;

        for (let i = 0; i < count; i++) {
          const target = raw[i] ?? 0;
          smoothed[i] = smoothed[i] + (target - smoothed[i]) * 0.45;
        }

        // Subtle baseline
        ctx.strokeStyle = 'rgba(255, 255, 255, 0.1)';
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(0, midY);
        ctx.lineTo(width, midY);
        ctx.stroke();

        // Secondary echo ribbon (violet)
        const stepX = width / (count - 1);
        ctx.beginPath();
        ctx.moveTo(0, midY);
        for (let i = 0; i < count - 1; i++) {
          const x0 = i * stepX;
          const y0 = midY - smoothed[i] * amp * 0.62;
          const x1 = (i + 1) * stepX;
          const y1 = midY - smoothed[i + 1] * amp * 0.62;
          const cx = (x0 + x1) / 2;
          const cy = (y0 + y1) / 2;
          ctx.quadraticCurveTo(x0, y0, cx, cy);
        }
        ctx.lineTo(width, midY);
        ctx.strokeStyle = 'rgba(184, 77, 255, 0.55)';
        ctx.lineWidth = 2;
        ctx.stroke();

        // Primary high-speed Bezier wave (cyan-violet gradient + translucent fill)
        const waveGrad = ctx.createLinearGradient(0, 0, width, 0);
        waveGrad.addColorStop(0, '#00E5FF');
        waveGrad.addColorStop(0.5, '#C07DFF');
        waveGrad.addColorStop(1, '#00E5FF');

        ctx.beginPath();
        ctx.moveTo(0, midY);
        for (let i = 0; i < count - 1; i++) {
          const x0 = i * stepX;
          const y0 = midY + smoothed[i] * amp;
          const x1 = (i + 1) * stepX;
          const y1 = midY + smoothed[i + 1] * amp;
          const cx = (x0 + x1) / 2;
          const cy = (y0 + y1) / 2;
          ctx.quadraticCurveTo(x0, y0, cx, cy);
        }
        ctx.lineTo(width, midY);
        ctx.strokeStyle = waveGrad;
        ctx.lineWidth = 2.4;
        ctx.lineCap = 'round';
        ctx.stroke();

        ctx.lineTo(width, midY);
        ctx.lineTo(0, midY);
        ctx.closePath();
        ctx.fillStyle = 'rgba(0, 229, 255, 0.12)';
        ctx.fill();
      }

      ctx.restore();
      rafId = window.requestAnimationFrame(render);
    };

    rafId = window.requestAnimationFrame(render);
    return () => window.cancelAnimationFrame(rafId);
  }, [isPlaying, visualizerMode]);

  const progress = currentTrack.durationSec > 0 ? Math.min(1, position / currentTrack.durationSec) : 0;
  const activeLyricIdx = currentTrack.lyrics.reduce((best, line, idx) => {
    return position >= line.timeSec ? idx : best;
  }, 0);

  const isLiked = likedTrackIds.includes(currentTrack.id);
  const activePlayerMeta = MPRIS_PLAYERS.find((p) => p.id === mprisPlayer) ?? MPRIS_PLAYERS[0];

  return (
    <div className="relative w-full h-full rounded-[16px] overflow-y-auto md:overflow-hidden border border-[#00E5FF]/80 bg-[#0E0820] flex flex-col p-2.5 gap-2">
      <img src="/assets/musica.png" alt="" className="absolute inset-0 w-full h-full object-cover" />
      <div
        className="absolute inset-0 opacity-45"
        style={{
          background:
            'linear-gradient(180deg, rgba(0,229,255,0.34) 0%, rgba(18,8,38,0.42) 50%, rgba(184,77,255,0.5) 100%)',
        }}
      />

      {/* Compact Top Control Strip: MPRIS Source + Visualizer Switch + Sleep Timer */}
      <div className="relative z-10 flex flex-wrap items-center justify-between gap-2 px-2 py-1 rounded-[12px] bg-[#140A29]/80 backdrop-blur-md border border-[#5C91C5]/40 shrink-0">
        {/* MPRIS Source Switcher */}
        <div className="flex items-center gap-1">
          <span className="text-[10px] uppercase tracking-wider text-[#A79DD1] font-semibold mr-1 hidden sm:inline">
            Fuente
          </span>
          {MPRIS_PLAYERS.map((player) => {
            const active = mprisPlayer === player.id;
            return (
              <button
                key={player.id}
                type="button"
                onClick={() => onSetMprisPlayer(player.id)}
                className={`h-6 px-2 rounded-lg border text-[11px] font-semibold flex items-center gap-1.5 cursor-pointer transition-colors whitespace-nowrap shrink-0 ${
                  active
                    ? 'bg-[#2A1B52] border-[#00E5FF] text-white'
                    : 'bg-[#120926]/60 border-transparent text-[#A79DD1] hover:text-white hover:bg-white/5'
                }`}
              >
                <span className="w-2 h-2 rounded-full shrink-0" style={{ backgroundColor: player.dot }} />
                <span>{player.label}</span>
              </button>
            );
          })}
        </div>

        {/* Visualizer Toggle + Sleep Timer */}
        <div className="flex items-center gap-2">
          <div className="flex items-center p-0.5 rounded-lg bg-[#0C061C]/85 border border-white/10">
            <button
              type="button"
              onClick={() => onSetVisualizerMode('bars')}
              className={`h-5 px-2 rounded-md text-[10.5px] font-semibold flex items-center gap-1 cursor-pointer whitespace-nowrap shrink-0 transition-colors ${
                visualizerMode === 'bars'
                  ? 'bg-[#2A1B52] text-[#00E5FF]'
                  : 'text-[#A79DD1] hover:text-white'
              }`}
            >
              <BarChart3 className="w-3 h-3" />
              <span>Barras</span>
            </button>
            <button
              type="button"
              onClick={() => onSetVisualizerMode('wave')}
              className={`h-5 px-2 rounded-md text-[10.5px] font-semibold flex items-center gap-1 cursor-pointer whitespace-nowrap shrink-0 transition-colors ${
                visualizerMode === 'wave'
                  ? 'bg-[#2A1B52] text-[#00E5FF]'
                  : 'text-[#A79DD1] hover:text-white'
              }`}
            >
              <AudioWaveform className="w-3 h-3" />
              <span>Onda</span>
            </button>
          </div>

          {/* Sleep Timer */}
          <div className="flex items-center gap-1 pl-1.5 border-l border-white/15">
            <Clock className={`w-3.5 h-3.5 shrink-0 ${sleepTimerSec !== null ? 'text-[#00E5FF]' : 'text-[#A79DD1]'}`} />
            {sleepTimerSec !== null ? (
              <button
                type="button"
                onClick={() => onSetSleepTimer(null)}
                title="Cancelar temporizador"
                className="h-6 px-2 rounded-lg bg-[#00E5FF]/15 border border-[#00E5FF]/70 text-[#00E5FF] font-mono-tabular text-[11px] font-bold cursor-pointer whitespace-nowrap shrink-0 hover:bg-[#00E5FF]/25"
              >
                {fmt(sleepTimerSec)} ×
              </button>
            ) : (
              <div className="flex items-center gap-0.5">
                {[15, 30, 60].map((min) => (
                  <button
                    key={min}
                    type="button"
                    onClick={() => onSetSleepTimer(min)}
                    className="h-6 px-1.5 rounded-md bg-white/5 hover:bg-[#2A1B52] border border-white/10 text-[10.5px] font-mono-tabular text-[#C4BAEB] hover:text-white cursor-pointer whitespace-nowrap shrink-0 transition-colors"
                  >
                    {min}m
                  </button>
                ))}
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Main Middle Row: Cover + Center Player + Right Pane */}
      <div className="relative z-10 flex-1 min-h-0 flex flex-col md:flex-row gap-3">
        {/* Album Art / Expanded Karaoke Cover */}
        <div
          style={{ background: currentTrack.coverGradient }}
          className="w-full md:w-[196px] h-[150px] md:h-full rounded-[20px] border-[1.5px] border-[#00E5FF] shadow-[0_12px_35px_rgba(0,0,0,0.6)] flex flex-col items-center justify-center p-3.5 shrink-0 relative overflow-hidden"
        >
          <div className={`absolute inset-0 transition-colors ${lyricsOnCover ? 'bg-[#090414]/80 backdrop-blur-sm' : 'bg-black/25'}`} />

          {/* Cover Top Action Buttons */}
          <div className="absolute top-2.5 inset-x-2.5 z-20 flex items-center justify-between">
            <button
              type="button"
              onClick={onToggleLyricsOnCover}
              title={lyricsOnCover ? 'Ver carátula' : 'Modo karaoke en carátula'}
              className={`h-7 px-2 rounded-lg border text-[10px] font-semibold flex items-center gap-1 cursor-pointer transition-colors ${
                lyricsOnCover
                  ? 'bg-[#00E5FF]/25 border-[#00E5FF] text-white'
                  : 'bg-black/40 border-white/20 text-white/85 hover:bg-black/60'
              }`}
            >
              <MicVocal className="w-3 h-3" />
              <span>Karaoke</span>
            </button>

            <button
              type="button"
              onClick={() => onToggleLike(currentTrack.id)}
              title={isLiked ? 'Quitar de favoritos' : 'Añadir a favoritos'}
              className={`w-7 h-7 rounded-lg border flex items-center justify-center cursor-pointer transition-colors ${
                isLiked
                  ? 'bg-[#FF4D8D]/25 border-[#FF4D8D] text-[#FF6DA6]'
                  : 'bg-black/40 border-white/20 text-white/80 hover:text-white'
              }`}
            >
              <Heart className={`w-3.5 h-3.5 ${isLiked ? 'fill-current' : ''}`} />
            </button>
          </div>

          {lyricsOnCover ? (
            <div className="relative z-10 w-full flex flex-col items-center justify-center text-center gap-2 pt-5">
              {currentTrack.lyrics[activeLyricIdx - 1] && (
                <p className="text-[10.5px] text-white/45 line-clamp-1">
                  {currentTrack.lyrics[activeLyricIdx - 1].text}
                </p>
              )}
              <p className="text-[13px] font-bold text-white leading-snug drop-shadow-[0_0_10px_rgba(0,229,255,0.6)]">
                {currentTrack.lyrics[activeLyricIdx]?.text ?? currentTrack.title}
              </p>
              {currentTrack.lyrics[activeLyricIdx + 1] && (
                <p className="text-[10.5px] text-[#00E5FF]/75 line-clamp-1">
                  {currentTrack.lyrics[activeLyricIdx + 1].text}
                </p>
              )}
            </div>
          ) : (
            <div className="relative z-10 flex flex-col items-center justify-center pt-3">
              <Disc3
                className={`w-14 h-14 text-white mb-2 ${
                  isPlaying ? 'animate-[spin_7s_linear_infinite]' : ''
                }`}
              />
              <span className="text-[10.5px] uppercase tracking-[2px] text-white/90 font-semibold text-center line-clamp-1">
                {currentTrack.album}
              </span>
              <span className="mt-1 font-mono-tabular text-[10px] text-white/75">
                {currentTrack.bpm} BPM
              </span>
            </div>
          )}
        </div>

        {/* Center Info, Visualizer & Transport */}
        <div className="flex-1 min-w-0 flex flex-col justify-between py-0.5">
          <div>
            <div className="flex items-center justify-between gap-2 mb-0.5">
              <div className="flex items-center gap-2 min-w-0">
                <span
                  className="w-[18px] h-[18px] rounded-full text-[#0A0A0A] flex items-center justify-center shrink-0"
                  style={{ backgroundColor: activePlayerMeta.dot }}
                >
                  <Music className="w-3 h-3" />
                </span>
                <span className="text-[11.5px] text-[#00E5FF] font-medium truncate">
                  {activePlayerMeta.label} · {isPlaying ? 'Reproduciendo audio synth' : 'En pausa'}
                </span>
              </div>
              {eqPreset !== 'flat' && (
                <span className="px-1.5 py-0.5 rounded-md bg-[#B84DFF]/25 border border-[#B84DFF]/55 text-[10px] font-semibold text-[#E8C8FF] shrink-0">
                  EQ {EQ_PRESET_BUTTONS.find((p) => p.id === eqPreset)?.label ?? 'Manual'}
                </span>
              )}
            </div>
            <h2 className="font-display text-[20px] font-bold text-white truncate leading-tight">
              {currentTrack.title}
            </h2>
            <p className="text-[13px] text-[#C4BAEB] truncate">{currentTrack.artist}</p>
          </div>

          {/* High-Speed 60fps Canvas Visualizer (Peak-Hold Bars or Dual Bezier Wave) */}
          <div className="h-[46px] my-0.5 rounded-xl bg-[#0D061C]/65 border border-[#00E5FF]/25 px-2 py-1 flex items-center">
            <canvas ref={canvasRef} className="w-full h-full block" />
          </div>

          {/* Seek Bar */}
          <div>
            <div
              onClick={(e) => {
                const rect = e.currentTarget.getBoundingClientRect();
                const pct = Math.max(0, Math.min(1, (e.clientX - rect.left) / rect.width));
                onSeek(pct * currentTrack.durationSec);
              }}
              className="relative h-4 flex items-center cursor-pointer"
            >
              <div className="w-full h-[5px] rounded-full bg-[#2E204A]">
                <div
                  className="h-full rounded-full"
                  style={{
                    width: `${progress * 100}%`,
                    background: 'linear-gradient(90deg, #00E5FF 0%, #B84DFF 100%)',
                  }}
                />
              </div>
              <div
                style={{ left: `calc(${progress * 100}% - 6.5px)` }}
                className="pointer-events-none absolute w-[13px] h-[13px] rounded-full bg-white border-2 border-[#00E5FF]"
              />
            </div>
            <div className="flex justify-between font-mono-tabular text-[11px] text-[#C4BAEB]">
              <span>{fmt(position)}</span>
              <span>{fmt(currentTrack.durationSec)}</span>
            </div>
          </div>

          {/* Transport Buttons */}
          <div className="flex items-center justify-center gap-3 mt-0.5">
            <button
              type="button"
              onClick={onToggleShuffle}
              title="Aleatorio"
              className={`w-8 h-8 flex items-center justify-center cursor-pointer transition-colors ${
                shuffleOn ? 'text-[#00E5FF]' : 'text-[#C4BAEB] hover:text-white'
              }`}
            >
              <Shuffle className="w-4 h-4" />
            </button>
            <button
              type="button"
              onClick={onPrev}
              className="w-[36px] h-[36px] rounded-full bg-[#1A1130] hover:bg-[#2A1D4A] border border-[#00E5FF] text-white flex items-center justify-center cursor-pointer"
            >
              <SkipBack className="w-4 h-4" />
            </button>
            <button
              type="button"
              onClick={onPlayPause}
              className="w-[48px] h-[48px] rounded-full bg-[#1D1240] hover:bg-[#2A1D5A] border-[3px] border-[#B84DFF] text-white flex items-center justify-center cursor-pointer shadow-[0_0_20px_rgba(184,77,255,0.35)]"
            >
              {isPlaying ? <Pause className="w-5 h-5" /> : <Play className="w-5 h-5 ml-0.5" />}
            </button>
            <button
              type="button"
              onClick={onNext}
              className="w-[36px] h-[36px] rounded-full bg-[#1A1130] hover:bg-[#2A1D4A] border border-[#00E5FF] text-white flex items-center justify-center cursor-pointer"
            >
              <SkipForward className="w-4 h-4" />
            </button>
            <button
              type="button"
              onClick={onCycleLoop}
              title={`Repetir (${loopMode})`}
              className={`w-8 h-8 flex items-center justify-center cursor-pointer transition-colors ${
                loopMode !== 'None' ? 'text-[#00E5FF]' : 'text-[#C4BAEB] hover:text-white'
              }`}
            >
              {loopMode === 'Track' ? <Repeat1 className="w-4 h-4" /> : <Repeat className="w-4 h-4" />}
            </button>
          </div>
        </div>

        {/* Right Card: Playlist / Lyrics / 5-Band EQ */}
        <div className="w-full md:w-[264px] min-h-[180px] rounded-[16px] bg-[#140A29]/80 backdrop-blur-md border-[1.4px] border-[#B84DFF] p-2.5 flex flex-col shrink-0">
          <div className="grid grid-cols-3 gap-1 p-1 rounded-xl bg-[#0C061C]/80 mb-2 shrink-0">
            <button
              type="button"
              onClick={() => setRightPane('playlist')}
              className={`py-1 rounded-lg text-[10.5px] font-semibold flex items-center justify-center gap-1 cursor-pointer transition-colors whitespace-nowrap ${
                rightPane === 'playlist' ? 'bg-[#2A1B52] text-[#00E5FF]' : 'text-[#A79DD1] hover:text-white'
              }`}
            >
              <ListMusic className="w-3.5 h-3.5" />
              <span>Lista</span>
            </button>
            <button
              type="button"
              onClick={() => setRightPane('lyrics')}
              className={`py-1 rounded-lg text-[10.5px] font-semibold flex items-center justify-center gap-1 cursor-pointer transition-colors whitespace-nowrap ${
                rightPane === 'lyrics' ? 'bg-[#2A1B52] text-[#00E5FF]' : 'text-[#A79DD1] hover:text-white'
              }`}
            >
              <MicVocal className="w-3.5 h-3.5" />
              <span>Letras</span>
            </button>
            <button
              type="button"
              onClick={() => setRightPane('eq')}
              className={`py-1 rounded-lg text-[10.5px] font-semibold flex items-center justify-center gap-1 cursor-pointer transition-colors whitespace-nowrap ${
                rightPane === 'eq' ? 'bg-[#2A1B52] text-[#00E5FF]' : 'text-[#A79DD1] hover:text-white'
              }`}
            >
              <Sliders className="w-3.5 h-3.5" />
              <span>EQ</span>
            </button>
          </div>

          {rightPane === 'playlist' && (
            <div className="flex-1 overflow-y-auto space-y-1 pr-0.5">
              {tracks.map((tr) => {
                const active = tr.id === currentTrack.id;
                const liked = likedTrackIds.includes(tr.id);
                return (
                  <div
                    key={tr.id}
                    className={`w-full h-[46px] px-2 rounded-[8px] flex items-center gap-2 transition-colors border ${
                      active
                        ? 'bg-[#2A1B52]/80 border-[#00E5FF]'
                        : 'bg-transparent border-transparent hover:bg-[#22163F]/60'
                    }`}
                  >
                    <button
                      type="button"
                      onClick={() => onSelectTrack(tr.id)}
                      className="flex-1 min-w-0 flex items-center gap-2 text-left cursor-pointer"
                    >
                      <div
                        style={{ background: tr.coverGradient }}
                        className={`w-8 h-8 rounded-full border flex items-center justify-center shrink-0 ${
                          active ? 'border-[#00E5FF]' : 'border-[#6A48B8]'
                        }`}
                      >
                        <Music className="w-3.5 h-3.5 text-white" />
                      </div>
                      <div className="flex-1 min-w-0">
                        <div className="text-[12px] font-bold text-white truncate">{tr.title}</div>
                        <div className="text-[10px] text-[#C4BAEB] truncate">{tr.artist}</div>
                      </div>
                    </button>
                    <button
                      type="button"
                      onClick={() => onToggleLike(tr.id)}
                      className={`p-1 cursor-pointer shrink-0 transition-colors ${
                        liked ? 'text-[#FF6DA6]' : 'text-[#7166A3] hover:text-white'
                      }`}
                    >
                      <Heart className={`w-3.5 h-3.5 ${liked ? 'fill-current' : ''}`} />
                    </button>
                  </div>
                );
              })}
            </div>
          )}

          {rightPane === 'lyrics' && (
            <div className="flex-1 overflow-y-auto space-y-1.5 pr-0.5">
              {currentTrack.lyrics.map((line, idx) => {
                const active = idx === activeLyricIdx;
                return (
                  <button
                    key={line.timeSec}
                    type="button"
                    onClick={() => onSeek(line.timeSec)}
                    className={`w-full text-left px-2.5 py-1.5 rounded-lg text-[11.5px] leading-snug transition-colors cursor-pointer ${
                      active
                        ? 'bg-[#00E5FF]/15 text-white font-semibold border border-[#00E5FF]/50'
                        : 'text-[#A79DD1] hover:text-white hover:bg-white/5'
                    }`}
                  >
                    <span className="font-mono-tabular text-[9.5px] text-[#00E5FF]/80 mr-1.5">
                      {fmt(line.timeSec)}
                    </span>
                    {line.text}
                  </button>
                );
              })}
            </div>
          )}

          {rightPane === 'eq' && (
            <div className="flex-1 flex flex-col justify-between gap-2 min-h-0">
              <div className="grid grid-cols-4 gap-1 shrink-0">
                {EQ_PRESET_BUTTONS.map((p) => {
                  const active = eqPreset === p.id;
                  return (
                    <button
                      key={p.id}
                      type="button"
                      onClick={() => onSetEqPreset(p.id)}
                      className={`py-1 rounded-lg border text-[10px] font-semibold cursor-pointer transition-colors whitespace-nowrap ${
                        active
                          ? 'bg-[#6A3BFF] border-[#00E5FF] text-white'
                          : 'bg-[#22163F]/80 border-[#6A48B8]/60 text-[#C4BAEB] hover:text-white'
                      }`}
                    >
                      {p.label}
                    </button>
                  );
                })}
              </div>

              {/* 5-Band EQ Sliders */}
              <div className="flex-1 grid grid-cols-5 gap-1.5 pt-1 items-end">
                {eqBands.map((gain, idx) => {
                  const pct = ((gain + 6) / 12) * 100;
                  return (
                    <div key={EQ_LABELS[idx]} className="h-full flex flex-col items-center justify-between gap-1">
                      <span className="font-mono-tabular text-[9.5px] text-[#00E5FF] font-semibold">
                        {gain > 0 ? `+${gain}` : gain}
                      </span>
                      <div className="relative flex-1 w-5 flex items-center justify-center">
                        <div className="w-1.5 h-full rounded-full bg-[#2E204A] relative overflow-hidden">
                          <div
                            className="absolute bottom-0 inset-x-0 rounded-full"
                            style={{
                              height: `${pct}%`,
                              background: 'linear-gradient(180deg, #00E5FF 0%, #B84DFF 100%)',
                            }}
                          />
                        </div>
                        <input
                          type="range"
                          min={-6}
                          max={6}
                          step={1}
                          value={gain}
                          onChange={(e) => onSetEqBand(idx, Number(e.target.value))}
                          aria-label={`EQ ${EQ_LABELS[idx]}`}
                          className="absolute w-24 h-5 -rotate-90 opacity-0 cursor-pointer"
                        />
                      </div>
                      <span className="font-mono-tabular text-[9px] text-[#A79DD1]">{EQ_LABELS[idx]}</span>
                    </div>
                  );
                })}
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Bottom Row: 3 Compact Control Cards */}
      <div className="relative z-10 md:h-[88px] grid grid-cols-1 md:grid-cols-12 gap-2.5 shrink-0">
        {/* Dual Mixer Card */}
        <div className="md:col-span-4 rounded-[14px] bg-[#140A29]/80 backdrop-blur-md border border-[#00E5FF] px-3 py-2 flex flex-col justify-between">
          <div className="flex items-center justify-between text-[11.5px] font-bold text-white">
            <span className="flex items-center gap-1.5">
              <Volume2 className="w-3.5 h-3.5 text-[#00E5FF]" />
              <span>Mezclador</span>
            </span>
            <span className="font-mono-tabular text-[10px] text-[#A79DD1]">
              Sys {volume}% · App {appVolume}%
            </span>
          </div>

          <div className="space-y-1.5">
            {/* System Volume */}
            <div className="flex items-center gap-2">
              <span className="text-[10px] text-[#C4BAEB] w-11 shrink-0">Sistema</span>
              <div className="relative flex-1 h-3 flex items-center">
                <div className="w-full h-1.5 rounded-full bg-[#2E204A] overflow-hidden">
                  <div
                    className="h-full rounded-full"
                    style={{
                      width: `${volume}%`,
                      background: 'linear-gradient(90deg, #00E5FF 0%, #B84DFF 100%)',
                    }}
                  />
                </div>
                <input
                  type="range"
                  min={0}
                  max={100}
                  value={volume}
                  onChange={(e) => onVolumeChange(Number(e.target.value))}
                  className="absolute inset-0 w-full opacity-0 cursor-pointer"
                />
                <div
                  style={{ left: `calc(${volume}% - 6px)` }}
                  className="pointer-events-none absolute w-3 h-3 rounded-full bg-white border-2 border-[#00E5FF]"
                />
              </div>
              <span className="font-mono-tabular text-[10.5px] font-bold text-[#00E5FF] w-8 text-right">
                {volume}%
              </span>
            </div>

            {/* App / Player Volume */}
            <div className="flex items-center gap-2">
              <span className="text-[10px] text-[#C4BAEB] w-11 shrink-0 truncate">{activePlayerMeta.label}</span>
              <div className="relative flex-1 h-3 flex items-center">
                <div className="w-full h-1.5 rounded-full bg-[#2E204A] overflow-hidden">
                  <div
                    className="h-full rounded-full"
                    style={{
                      width: `${appVolume}%`,
                      background: 'linear-gradient(90deg, #B84DFF 0%, #2EE66B 100%)',
                    }}
                  />
                </div>
                <input
                  type="range"
                  min={0}
                  max={100}
                  value={appVolume}
                  onChange={(e) => onAppVolumeChange(Number(e.target.value))}
                  className="absolute inset-0 w-full opacity-0 cursor-pointer"
                />
                <div
                  style={{ left: `calc(${appVolume}% - 6px)` }}
                  className="pointer-events-none absolute w-3 h-3 rounded-full bg-white border-2 border-[#B84DFF]"
                />
              </div>
              <span className="font-mono-tabular text-[10.5px] font-bold text-[#B84DFF] w-8 text-right">
                {appVolume}%
              </span>
            </div>
          </div>
        </div>

        {/* Playback Modes */}
        <div className="md:col-span-4 rounded-[14px] bg-[#140A29]/80 backdrop-blur-md border border-[#B84DFF] px-3 py-2 flex flex-col justify-between">
          <div className="flex items-center justify-between text-[11.5px] font-bold text-white">
            <span className="flex items-center gap-1.5">
              <Repeat className="w-3.5 h-3.5 text-[#B84DFF]" />
              <span>Modo de reproducción</span>
            </span>
            <span className="font-mono-tabular text-[10px] text-[#FF6DA6]">
              ♥ {likedTrackIds.length}/{tracks.length}
            </span>
          </div>
          <div className="grid grid-cols-3 gap-2 h-8">
            <button
              type="button"
              onClick={onToggleShuffle}
              className={`rounded-[9px] border text-[11px] font-bold cursor-pointer transition-colors ${
                shuffleOn
                  ? 'bg-[#6A3BFF] border-[#00E5FF] text-white'
                  : 'bg-[#22163F] border-[#6A48B8] text-white hover:bg-[#33224F]'
              }`}
            >
              Aleatorio
            </button>
            <button
              type="button"
              onClick={() => onSetLoopMode(loopMode === 'Playlist' ? 'None' : 'Playlist')}
              className={`rounded-[9px] border text-[11px] font-bold cursor-pointer transition-colors ${
                loopMode === 'Playlist'
                  ? 'bg-[#6A3BFF] border-[#00E5FF] text-white'
                  : 'bg-[#22163F] border-[#6A48B8] text-white hover:bg-[#33224F]'
              }`}
            >
              Lista
            </button>
            <button
              type="button"
              onClick={() => onSetLoopMode(loopMode === 'Track' ? 'None' : 'Track')}
              className={`rounded-[9px] border text-[11px] font-bold cursor-pointer transition-colors ${
                loopMode === 'Track'
                  ? 'bg-[#6A3BFF] border-[#00E5FF] text-white'
                  : 'bg-[#22163F] border-[#6A48B8] text-white hover:bg-[#33224F]'
              }`}
            >
              Pista
            </button>
          </div>
        </div>

        {/* Audio Sink Output Selector + App Launcher */}
        <div className="md:col-span-4 rounded-[14px] bg-[#140A29]/80 backdrop-blur-md border border-[#00E5FF] px-3 py-2 flex flex-col justify-between">
          <div className="flex items-center justify-between gap-2">
            <span className="text-[11.5px] font-bold text-white flex items-center gap-1.5 truncate">
              <Speaker className="w-3.5 h-3.5 text-[#00E5FF] shrink-0" />
              <span className="truncate">
                {audioSink === 'bluetooth'
                  ? connectedBtName ?? 'Bluetooth'
                  : audioSink === 'hdmi'
                  ? 'Salida HDMI'
                  : 'Altavoces'}
              </span>
            </span>
            <button
              type="button"
              onClick={onOpenSpotifyApp}
              className="h-5 px-2 rounded-md bg-[#2E204A] hover:bg-[#3A2A6A] border border-[#00E5FF]/60 text-white text-[10px] flex items-center gap-1 cursor-pointer shrink-0 whitespace-nowrap"
            >
              <span>Abrir</span>
              <ExternalLink className="w-2.5 h-2.5" />
            </button>
          </div>

          <div className="grid grid-cols-3 gap-1.5 h-8">
            <button
              type="button"
              onClick={() => onSetAudioSink('speakers')}
              className={`rounded-[9px] border text-[10.5px] font-semibold flex items-center justify-center gap-1 cursor-pointer transition-colors whitespace-nowrap ${
                audioSink === 'speakers'
                  ? 'bg-[#2A1B52] border-[#00E5FF] text-white'
                  : 'bg-[#22163F]/75 border-[#6A48B8]/50 text-[#C4BAEB] hover:text-white'
              }`}
            >
              <Speaker className="w-3 h-3" />
              <span>PC</span>
            </button>
            <button
              type="button"
              onClick={() => onSetAudioSink('bluetooth')}
              className={`rounded-[9px] border text-[10.5px] font-semibold flex items-center justify-center gap-1 cursor-pointer transition-colors whitespace-nowrap ${
                audioSink === 'bluetooth'
                  ? 'bg-[#2A1B52] border-[#00E5FF] text-white'
                  : 'bg-[#22163F]/75 border-[#6A48B8]/50 text-[#C4BAEB] hover:text-white'
              }`}
            >
              <Bluetooth className="w-3 h-3" />
              <span>BT</span>
            </button>
            <button
              type="button"
              onClick={() => onSetAudioSink('hdmi')}
              className={`rounded-[9px] border text-[10.5px] font-semibold flex items-center justify-center gap-1 cursor-pointer transition-colors whitespace-nowrap ${
                audioSink === 'hdmi'
                  ? 'bg-[#2A1B52] border-[#00E5FF] text-white'
                  : 'bg-[#22163F]/75 border-[#6A48B8]/50 text-[#C4BAEB] hover:text-white'
              }`}
            >
              <Monitor className="w-3 h-3" />
              <span>HDMI</span>
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};
