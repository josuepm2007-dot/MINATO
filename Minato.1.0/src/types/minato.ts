export interface AppEntry {
  name: string;
  icon: string;
  command: string[];
  appKey?: string;
}

export interface WifiNetwork {
  ssid: string;
  signal: number;
  freq: number;
  secured: boolean;
  saved: boolean;
  inuse: boolean;
  password?: string;
  ip?: string;
  gateway?: string;
}

export type WifiFilterMode = 'all' | '5g' | '24g' | 'saved';

export type DnsPresetId = 'auto' | 'cloudflare' | 'google';

export type BluetoothDeviceKind =
  | 'headphones'
  | 'mouse'
  | 'gamepad'
  | 'keyboard'
  | 'phone'
  | 'computer'
  | 'speaker'
  | 'bluetooth';

export type BluetoothAudioProfile = 'a2dp' | 'hfp';

export interface BluetoothDevice {
  mac: string;
  name: string;
  kind: BluetoothDeviceKind;
  paired: boolean;
  connected: boolean;
  battery: number;
  trusted?: boolean;
  profile?: BluetoothAudioProfile;
  codec?: string;
  rssi?: number;
}

export interface LyricLine {
  timeSec: number;
  text: string;
}

export interface MusicTrack {
  id: string;
  title: string;
  artist: string;
  album: string;
  durationSec: number;
  accentColor: string;
  coverGradient: string;
  bpm: number;
  roots: number[];
  lyrics: LyricLine[];
}

export interface DesktopWindow {
  id: string;
  appKey: string;
  title: string;
  icon: string;
  desktop: number;
  minimized: boolean;
  maximized?: boolean;
  x: number;
  y: number;
  width: number;
  height: number;
}

export interface MinatoNotification {
  id: string;
  title: string;
  body: string;
  time: string;
  kind: 'info' | 'wifi' | 'bluetooth' | 'media' | 'system';
  read: boolean;
}

export interface WallpaperOption {
  id: string;
  name: string;
  src: string;
}

export type DashboardTab = 0 | 1 | 2 | 3 | 4 | 5;

export type EnergyProfile = 'performance' | 'balanced' | 'power-saver';

export type DisplayTarget = 'edp' | 'hdmi' | 'sync';

export type DisplayPreset = 'study' | 'reading' | 'cinema' | 'night' | 'custom';

export type MprisPlayerId = 'spotify' | 'firefox' | 'elisa';

export type AudioSinkId = 'speakers' | 'bluetooth' | 'hdmi';

export type EqPresetId = 'flat' | 'bass' | 'vocal' | 'night' | 'custom';

export type VisualizerMode = 'bars' | 'wave';

export type KbdBacklightLevel = 0 | 1 | 2;

export type RefreshRateHz = 60 | 48;


