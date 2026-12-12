import React, { useEffect } from 'react';
import {
  Bluetooth,
  Headphones,
  Home,
  Lock,
  LogOut,
  RotateCw,
  Settings,
  Sun,
  User,
  Wifi,
  X,
} from 'lucide-react';
import {
  AudioSinkId,
  BluetoothAudioProfile,
  BluetoothDevice,
  DashboardTab,
  DisplayPreset,
  DisplayTarget,
  DnsPresetId,
  EnergyProfile,
  EqPresetId,
  KbdBacklightLevel,
  MprisPlayerId,
  MusicTrack,
  RefreshRateHz,
  VisualizerMode,
  WallpaperOption,
  WifiNetwork,
} from '../types/minato';
import { OverviewTab } from './tabs/OverviewTab';
import { MusicTab } from './tabs/MusicTab';
import { BrightnessTab } from './tabs/BrightnessTab';
import { WifiTab } from './tabs/WifiTab';
import { BluetoothTab } from './tabs/BluetoothTab';
import { SettingsTab } from './tabs/SettingsTab';

interface MainDashboardProps {
  open: boolean;
  currentTab: DashboardTab;
  onSelectTab: (tab: DashboardTab) => void;
  onMouseEnter: () => void;
  onMouseLeave: () => void;
  onClose: () => void;
  // System state
  cpu: number;
  ram: number;
  temp: number;
  battery: number;
  batteryAc: boolean;
  storageUsedGb: number;
  storageFreeGb: number;
  volume: number;
  muted: boolean;
  connectedSsid: string | null;
  onVolumeChange: (val: number) => void;
  onToggleMute: () => void;
  onOpenSystemMonitor: () => void;
  onOpenStorage: () => void;
  onTakeScreenshot: () => void;
  // Music
  tracks: MusicTrack[];
  currentTrack: MusicTrack;
  isPlaying: boolean;
  position: number;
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
  onSelectTrack: (id: string) => void;
  onPlayPause: () => void;
  onPrevTrack: () => void;
  onNextTrack: () => void;
  onSeek: (sec: number) => void;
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
  // Brightness
  brightness: number;
  extBrightness: number;
  displayTarget: DisplayTarget;
  restMode: boolean;
  nightOn: boolean;
  nightSchedule: boolean;
  kelvin: number;
  extraDim: number;
  contrastPct: number;
  displayPreset: DisplayPreset;
  onSetDisplayTarget: (t: DisplayTarget) => void;
  onSetBrightness: (v: number) => void;
  onToggleRestMode: () => void;
  onToggleNight: () => void;
  onToggleNightSchedule: () => void;
  onSetKelvin: (k: number) => void;
  onSetExtraDim: (d: number) => void;
  onSetContrast: (c: number) => void;
  onApplyPreset: (p: DisplayPreset) => void;
  onResetBrightness: () => void;
  // Wifi
  wifiOn: boolean;
  airplaneOn: boolean;
  networks: WifiNetwork[];
  autoConnect: boolean;
  downKbps: number;
  upKbps: number;
  dnsPreset: DnsPresetId;
  hotspotOn: boolean;
  pingMs: number;
  onToggleWifi: () => void;
  onToggleAirplane: () => void;
  onToggleAutoConnect: () => void;
  onConnectNetwork: (ssid: string, password?: string) => boolean;
  onConnectHiddenNetwork: (ssid: string, password: string, band: '5g' | '24g') => boolean;
  onSaveWifiPassword: (ssid: string, password: string) => void;
  onForgetNetwork: (ssid: string) => void;
  onSetDnsPreset: (dns: DnsPresetId) => void;
  onToggleHotspot: () => void;
  onRunPingTest: () => void;
  onDisconnectWifi: () => void;
  onRescanWifi: () => void;
  // Bluetooth
  btOn: boolean;
  btDiscoverable: boolean;
  btDevices: BluetoothDevice[];
  onToggleBt: () => void;
  onToggleBtDiscoverable: () => void;
  onConnectBtDevice: (mac: string) => void;
  onDisconnectBtDevice: (mac: string) => void;
  onForgetBtDevice: (mac: string) => void;
  onToggleBtTrust: (mac: string) => void;
  onSetBtProfile: (mac: string, profile: BluetoothAudioProfile) => void;
  onRenameBtDevice: (mac: string, name: string) => void;
  onUseBtAudioOutput: (mac: string) => void;
  // Overview DND & Settings / Session
  dndOn: boolean;
  onToggleDnd: () => void;
  darkMode: boolean;
  energyProfile: EnergyProfile;
  refreshRate: RefreshRateHz;
  batteryLimit80: boolean;
  caffeineOn: boolean;
  kbdBacklight: KbdBacklightLevel;
  touchpadEnabled: boolean;
  touchpadTap: boolean;
  dockAutoHide: boolean;
  dashboardPinned: boolean;
  wallpaper: WallpaperOption;
  wallpapers: WallpaperOption[];
  onToggleTheme: () => void;
  onSetEnergy: (p: EnergyProfile) => void;
  onSetRefreshRate: (hz: RefreshRateHz) => void;
  onToggleBatteryLimit80: () => void;
  onToggleCaffeine: () => void;
  onSetKbdBacklight: (lvl: KbdBacklightLevel) => void;
  onToggleTouchpad: () => void;
  onToggleTouchpadTap: () => void;
  onToggleDockAutoHide: () => void;
  onToggleDashboardPinned: () => void;
  onSelectWallpaper: (wp: WallpaperOption) => void;
  onSuspendLaptop: () => void;
  onReloadShell: () => void;
  onCleanCache: () => void;
  onOpenInfoCenter: () => void;
  onOpenFullSettings: () => void;
  onSessionAction: (action: 'logout' | 'reboot' | 'lock') => void;
}

const TABS: { id: DashboardTab; name: string; Icon: React.ComponentType<{ className?: string }> }[] = [
  { id: 0, name: 'Inicio', Icon: Home },
  { id: 1, name: 'Música', Icon: Headphones },
  { id: 2, name: 'Brillo', Icon: Sun },
  { id: 3, name: 'Wi-Fi', Icon: Wifi },
  { id: 4, name: 'Bluetooth', Icon: Bluetooth },
  { id: 5, name: 'Ajustes', Icon: Settings },
];

export const MainDashboard: React.FC<MainDashboardProps> = (props) => {
  const { open, currentTab, onSelectTab, onMouseEnter, onMouseLeave, onClose, onSessionAction } = props;

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
      if (e.key === 'ArrowLeft' && currentTab > 0) onSelectTab((currentTab - 1) as DashboardTab);
      if (e.key === 'ArrowRight' && currentTab < 5) onSelectTab((currentTab + 1) as DashboardTab);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, currentTab, onClose, onSelectTab]);

  if (!open) return null;

  return (
    <div
      onMouseEnter={onMouseEnter}
      onMouseLeave={onMouseLeave}
      className="fixed top-[62px] left-1/2 -translate-x-1/2 z-50 w-[880px] max-w-[96vw] h-[615px] max-h-[calc(100vh-156px)] rounded-[22px] bg-[#0A0F1A]/94 backdrop-blur-2xl border border-[#5D8FE8]/45 shadow-[0_28px_70px_rgba(0,0,0,0.8)] p-2.5 flex flex-col gap-2.5 select-none"
    >
      {/* Top Tabs Bar */}
      <div className="h-[58px] rounded-[16px] border border-[#5C91C5]/35 px-2 py-1.5 flex items-stretch gap-1.5 shrink-0">
        <div className="flex-1 grid grid-cols-6 gap-1.5">
          {TABS.map(({ id, name, Icon }) => {
            const active = currentTab === id;
            return (
              <button
                key={id}
                type="button"
                onClick={() => onSelectTab(id)}
                className={`rounded-[10px] border flex flex-col items-center justify-center gap-0.5 cursor-pointer transition-all ${
                  active
                    ? 'bg-[#4A6EAA]/35 border-[#79AFFF]/55 text-[#EAF3FF]'
                    : 'bg-transparent border-transparent text-[#7188A8] hover:bg-white/5 hover:text-[#C6D2FF]'
                }`}
              >
                <Icon className="w-[17px] h-[17px]" />
                <span className={`text-[10px] whitespace-nowrap ${active ? 'font-bold' : 'font-medium'}`}>
                  {name}
                </span>
              </button>
            );
          })}
        </div>
        <button
          type="button"
          onClick={onClose}
          title="Cerrar panel (Esc)"
          className="w-9 rounded-[10px] border border-white/10 hover:bg-white/10 text-[#9BA8C7] hover:text-white flex items-center justify-center cursor-pointer shrink-0"
        >
          <X className="w-4 h-4" />
        </button>
      </div>

      {/* Tab Content */}
      <div className="flex-1 min-h-0">
        {currentTab === 0 && (
          <OverviewTab
            cpu={props.cpu}
            ram={props.ram}
            temp={props.temp}
            battery={props.battery}
            batteryAc={props.batteryAc}
            storageUsedGb={props.storageUsedGb}
            storageFreeGb={props.storageFreeGb}
            volume={props.volume}
            brightness={props.brightness}
            onVolumeChange={props.onVolumeChange}
            onBrightnessChange={props.onSetBrightness}
            track={props.currentTrack}
            isPlaying={props.isPlaying}
            currentTime={props.position}
            onPlayPause={props.onPlayPause}
            onPrevTrack={props.onPrevTrack}
            onNextTrack={props.onNextTrack}
            onSeek={props.onSeek}
            wifiOn={props.wifiOn}
            btOn={props.btOn}
            airplaneOn={props.airplaneOn}
            dndOn={props.dndOn}
            connectedSsid={props.connectedSsid}
            connectedBtName={props.connectedBtName}
            onToggleWifi={props.onToggleWifi}
            onToggleBt={props.onToggleBt}
            onToggleAirplane={props.onToggleAirplane}
            onToggleDnd={props.onToggleDnd}
            onOpenSystemMonitor={props.onOpenSystemMonitor}
            onOpenStorage={props.onOpenStorage}
            onTakeScreenshot={props.onTakeScreenshot}
          />
        )}
        {currentTab === 1 && (
          <MusicTab
            tracks={props.tracks}
            currentTrack={props.currentTrack}
            isPlaying={props.isPlaying}
            position={props.position}
            volume={props.volume}
            appVolume={props.appVolume}
            mprisPlayer={props.mprisPlayer}
            audioSink={props.audioSink}
            connectedBtName={props.connectedBtName}
            eqPreset={props.eqPreset}
            eqBands={props.eqBands}
            likedTrackIds={props.likedTrackIds}
            sleepTimerSec={props.sleepTimerSec}
            visualizerMode={props.visualizerMode}
            lyricsOnCover={props.lyricsOnCover}
            shuffleOn={props.shuffleOn}
            loopMode={props.loopMode}
            onSelectTrack={props.onSelectTrack}
            onPlayPause={props.onPlayPause}
            onPrev={props.onPrevTrack}
            onNext={props.onNextTrack}
            onSeek={props.onSeek}
            onVolumeChange={props.onVolumeChange}
            onAppVolumeChange={props.onAppVolumeChange}
            onSetMprisPlayer={props.onSetMprisPlayer}
            onSetAudioSink={props.onSetAudioSink}
            onSetEqPreset={props.onSetEqPreset}
            onSetEqBand={props.onSetEqBand}
            onToggleLike={props.onToggleLike}
            onSetSleepTimer={props.onSetSleepTimer}
            onSetVisualizerMode={props.onSetVisualizerMode}
            onToggleLyricsOnCover={props.onToggleLyricsOnCover}
            onToggleShuffle={props.onToggleShuffle}
            onCycleLoop={props.onCycleLoop}
            onSetLoopMode={props.onSetLoopMode}
            onOpenSpotifyApp={props.onOpenSpotifyApp}
          />
        )}
        {currentTab === 2 && (
          <BrightnessTab
            brightness={props.brightness}
            extBrightness={props.extBrightness}
            displayTarget={props.displayTarget}
            restMode={props.restMode}
            nightOn={props.nightOn}
            nightSchedule={props.nightSchedule}
            kelvin={props.kelvin}
            extraDim={props.extraDim}
            contrastPct={props.contrastPct}
            displayPreset={props.displayPreset}
            onSetDisplayTarget={props.onSetDisplayTarget}
            onSetBrightness={props.onSetBrightness}
            onToggleRestMode={props.onToggleRestMode}
            onToggleNight={props.onToggleNight}
            onToggleNightSchedule={props.onToggleNightSchedule}
            onSetKelvin={props.onSetKelvin}
            onSetExtraDim={props.onSetExtraDim}
            onSetContrast={props.onSetContrast}
            onApplyPreset={props.onApplyPreset}
            onReset={props.onResetBrightness}
          />
        )}
        {currentTab === 3 && (
          <WifiTab
            wifiOn={props.wifiOn}
            airplaneOn={props.airplaneOn}
            networks={props.networks}
            autoConnect={props.autoConnect}
            downKbps={props.downKbps}
            upKbps={props.upKbps}
            dnsPreset={props.dnsPreset}
            hotspotOn={props.hotspotOn}
            pingMs={props.pingMs}
            onToggleWifi={props.onToggleWifi}
            onToggleAirplane={props.onToggleAirplane}
            onToggleAutoConnect={props.onToggleAutoConnect}
            onConnectNetwork={props.onConnectNetwork}
            onConnectHiddenNetwork={props.onConnectHiddenNetwork}
            onSaveWifiPassword={props.onSaveWifiPassword}
            onForgetNetwork={props.onForgetNetwork}
            onSetDnsPreset={props.onSetDnsPreset}
            onToggleHotspot={props.onToggleHotspot}
            onRunPingTest={props.onRunPingTest}
            onDisconnect={props.onDisconnectWifi}
            onRescan={props.onRescanWifi}
          />
        )}
        {currentTab === 4 && (
          <BluetoothTab
            powered={props.btOn}
            discoverable={props.btDiscoverable}
            devices={props.btDevices}
            onTogglePower={props.onToggleBt}
            onToggleDiscoverable={props.onToggleBtDiscoverable}
            onConnectDevice={props.onConnectBtDevice}
            onDisconnectDevice={props.onDisconnectBtDevice}
            onForgetDevice={props.onForgetBtDevice}
            onToggleTrust={props.onToggleBtTrust}
            onSetProfile={props.onSetBtProfile}
            onRenameDevice={props.onRenameBtDevice}
            onUseAudioOutput={props.onUseBtAudioOutput}
            onOpenSettings={props.onOpenFullSettings}
          />
        )}
        {currentTab === 5 && (
          <SettingsTab
            darkMode={props.darkMode}
            energyProfile={props.energyProfile}
            refreshRate={props.refreshRate}
            storageFreeGb={props.storageFreeGb}
            batteryLimit80={props.batteryLimit80}
            caffeineOn={props.caffeineOn}
            kbdBacklight={props.kbdBacklight}
            touchpadEnabled={props.touchpadEnabled}
            touchpadTap={props.touchpadTap}
            dockAutoHide={props.dockAutoHide}
            dashboardPinned={props.dashboardPinned}
            wallpaper={props.wallpaper}
            wallpapers={props.wallpapers}
            onToggleTheme={props.onToggleTheme}
            onSetEnergy={props.onSetEnergy}
            onSetRefreshRate={props.onSetRefreshRate}
            onToggleBatteryLimit80={props.onToggleBatteryLimit80}
            onToggleCaffeine={props.onToggleCaffeine}
            onSetKbdBacklight={props.onSetKbdBacklight}
            onToggleTouchpad={props.onToggleTouchpad}
            onToggleTouchpadTap={props.onToggleTouchpadTap}
            onToggleDockAutoHide={props.onToggleDockAutoHide}
            onToggleDashboardPinned={props.onToggleDashboardPinned}
            onSelectWallpaper={props.onSelectWallpaper}
            onSuspendLaptop={props.onSuspendLaptop}
            onReloadShell={props.onReloadShell}
            onCleanCache={props.onCleanCache}
            onOpenInfoCenter={props.onOpenInfoCenter}
            onOpenFullSettings={props.onOpenFullSettings}
          />
        )}
      </div>

      {/* Bottom Session Bar */}
      <div className="h-[46px] rounded-[23px] bg-[#120E26]/65 border-[1.2px] border-[#B84DFF] px-4 sm:px-5 flex items-center gap-1.5 sm:gap-2 shrink-0 overflow-x-auto">
        <div className="flex items-center gap-2 text-[#EAF3FF] text-[13px] font-bold whitespace-nowrap shrink-0">
          <User className="w-4 h-4 text-[#00E5FF]" />
          <span>jos_prrls</span>
        </div>

        <div className="w-[1px] h-[18px] bg-[#5C91C5]/35 mx-1 shrink-0" />

        <button
          type="button"
          onClick={() => onSessionAction('logout')}
          className="h-8 px-2.5 rounded-lg hover:bg-white/15 text-[#EAF3FF] text-[12px] flex items-center gap-1.5 cursor-pointer whitespace-nowrap shrink-0"
        >
          <LogOut className="w-3.5 h-3.5 text-[#C6D2FF]" />
          <span>Cerrar sesión</span>
        </button>

        <button
          type="button"
          onClick={() => onSessionAction('reboot')}
          className="h-8 px-2.5 rounded-lg hover:bg-white/15 text-[#EAF3FF] text-[12px] flex items-center gap-1.5 cursor-pointer whitespace-nowrap shrink-0"
        >
          <RotateCw className="w-3.5 h-3.5 text-[#55BFFF]" />
          <span>Reiniciar</span>
        </button>

        <button
          type="button"
          onClick={() => onSessionAction('lock')}
          className="h-8 px-2.5 rounded-lg hover:bg-white/15 text-[#EAF3FF] text-[12px] flex items-center gap-1.5 cursor-pointer whitespace-nowrap shrink-0"
        >
          <Lock className="w-3.5 h-3.5 text-[#E94FC9]" />
          <span>Bloquear</span>
        </button>

        <span className="flex-1" />

        <span className="font-display hidden sm:inline text-[11px] font-bold tracking-[1.5px] text-[#00E5FF] whitespace-nowrap shrink-0">
          MINATO · CONTROL CENTER
        </span>
      </div>
    </div>
  );
};
