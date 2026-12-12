import React from 'react';
import {
  Check,
  Coffee,
  Cpu,
  Gauge,
  Image as ImageIcon,
  Keyboard,
  Leaf,
  Monitor,
  Moon,
  MousePointerClick,
  Palette,
  PanelBottom,
  Pin,
  RefreshCw,
  Settings,
  Sun,
  Touchpad,
  Trash2,
  Zap,
} from 'lucide-react';
import {
  EnergyProfile,
  KbdBacklightLevel,
  RefreshRateHz,
  WallpaperOption,
} from '../../types/minato';

interface SettingsTabProps {
  darkMode: boolean;
  energyProfile: EnergyProfile;
  refreshRate: RefreshRateHz;
  storageFreeGb: number;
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
}

const ToggleSwitch: React.FC<{ checked: boolean; onClick: () => void; disabled?: boolean }> = ({
  checked,
  onClick,
  disabled,
}) => (
  <button
    type="button"
    disabled={disabled}
    onClick={onClick}
    className={`relative w-[42px] h-[22px] rounded-full border transition-colors shrink-0 ${
      disabled ? 'opacity-40 cursor-not-allowed' : 'cursor-pointer'
    } ${checked ? 'bg-[#B84DFF] border-[#00E5FF]' : 'bg-[#2E2A4D] border-[#554D7A]'}`}
  >
    <span
      className={`absolute top-[1.5px] w-[17px] h-[17px] rounded-full bg-white transition-all ${
        checked ? 'left-[21px]' : 'left-[2px]'
      }`}
    />
  </button>
);

export const SettingsTab: React.FC<SettingsTabProps> = ({
  darkMode,
  energyProfile,
  refreshRate,
  storageFreeGb,
  caffeineOn,
  kbdBacklight,
  touchpadEnabled,
  touchpadTap,
  dockAutoHide,
  dashboardPinned,
  wallpaper,
  wallpapers,
  onToggleTheme,
  onSetEnergy,
  onSetRefreshRate,
  onToggleCaffeine,
  onSetKbdBacklight,
  onToggleTouchpad,
  onToggleTouchpadTap,
  onToggleDockAutoHide,
  onToggleDashboardPinned,
  onSelectWallpaper,
  onSuspendLaptop,
  onReloadShell,
  onCleanCache,
  onOpenInfoCenter,
  onOpenFullSettings,
}) => {
  const energyOptions: {
    key: EnergyProfile;
    label: string;
    hint: string;
    Icon: React.ComponentType<{ className?: string }>;
  }[] = [
    { key: 'performance', label: 'Rendimiento', hint: 'Máximo i3', Icon: Zap },
    { key: 'balanced', label: 'Equilibrado', hint: 'Uso diario', Icon: Gauge },
    { key: 'power-saver', label: 'Ahorro', hint: 'Más batería', Icon: Leaf },
  ];

  const kbdLevels: { level: KbdBacklightLevel; label: string }[] = [
    { level: 0, label: 'Apagado' },
    { level: 1, label: '50%' },
    { level: 2, label: '100%' },
  ];

  return (
    <div className="w-full h-full grid grid-cols-1 md:grid-cols-2 gap-3 overflow-y-auto md:overflow-hidden">
      {/* Left Column: XTRATECH Power, Panel BOE & Input Hardware */}
      <div className="flex flex-col gap-3 min-h-0">
        {/* Power Profile & BOE 3550 Refresh Rate */}
        <div className="rounded-[18px] bg-[#120E26]/65 border border-[#5B6A5B]/60 p-3.5 flex flex-col gap-2.5">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-[14px] font-bold text-[#F4F2FF]">
              <Zap className="w-4 h-4 text-[#00E5FF]" />
              <span>Energía y Panel BOE</span>
            </div>
            <span className="text-[11px] font-medium text-[#8F88B8]">i3-1215U · 57 Wh</span>
          </div>

          <div className="grid grid-cols-3 gap-1.5">
            {energyOptions.map((opt) => {
              const OptIcon = opt.Icon;
              const active = energyProfile === opt.key;
              return (
                <button
                  key={opt.key}
                  type="button"
                  onClick={() => onSetEnergy(opt.key)}
                  className={`h-[50px] px-1.5 rounded-[10px] border flex flex-col items-center justify-center cursor-pointer transition-colors ${
                    active
                      ? 'bg-[#B84DFF]/25 border-[#00E5FF] text-[#00E5FF]'
                      : 'bg-white/5 border-[#5B6A5B]/50 text-[#C6D2FF] hover:bg-white/10'
                  }`}
                >
                  <OptIcon className="w-3.5 h-3.5" />
                  <span className="text-[10.5px] font-bold text-[#F4F2FF] mt-0.5">{opt.label}</span>
                  <span className="text-[9px] text-[#8F88B8] leading-tight">{opt.hint}</span>
                </button>
              );
            })}
          </div>

          {/* BOE 3550 60Hz / 48Hz Switch */}
          <div className="flex items-center gap-2.5 pt-1 border-t border-white/10">
            <div className="w-[30px] h-[30px] rounded-[8px] bg-[#00E5FF]/15 border border-[#00E5FF]/50 flex items-center justify-center shrink-0">
              <Monitor className="w-4 h-4 text-[#00E5FF]" />
            </div>
            <div className="flex-1 min-w-0">
              <div className="text-[12px] font-bold text-[#F4F2FF]">Frecuencia 1080p</div>
              <div className="text-[10px] text-[#8F88B8] truncate">
                {refreshRate === 60 ? '60 Hz · Fluidez estándar' : '48 Hz · Ahorro de batería'}
              </div>
            </div>
            <div className="flex items-center gap-1 shrink-0">
              {([60, 48] as RefreshRateHz[]).map((hz) => (
                <button
                  key={hz}
                  type="button"
                  onClick={() => onSetRefreshRate(hz)}
                  className={`h-[26px] px-2.5 rounded-[8px] border text-[11px] font-mono-tabular font-bold cursor-pointer transition-colors ${
                    refreshRate === hz
                      ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-[#EAF3FF]'
                      : 'bg-white/5 border-[#5B6A5B]/50 text-[#8F88B8] hover:text-[#F4F2FF]'
                  }`}
                >
                  {hz} Hz
                </button>
              ))}
            </div>
          </div>
        </div>

        {/* Laptop Input & Ergonomics */}
        <div className="flex-1 min-h-0 rounded-[18px] bg-[#120E26]/65 border border-[#5B6A5B]/60 p-3.5 flex flex-col justify-between gap-2">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-[14px] font-bold text-[#F4F2FF]">
              <Keyboard className="w-4 h-4 text-[#B84DFF]" />
              <span>Hardware XTRATECH</span>
            </div>
            <span className="text-[11px] font-medium text-[#8F88B8]">Teclado · Touchpad</span>
          </div>

          {/* Keyboard Backlight */}
          <div className="space-y-1">
            <div className="flex items-center justify-between text-[11.5px]">
              <span className="font-semibold text-[#C6D2FF]">Luz de teclado</span>
              <span className="font-mono-tabular text-[#00E5FF] font-bold">
                {kbdBacklight === 0 ? 'Off' : kbdBacklight === 1 ? '50%' : '100%'}
              </span>
            </div>
            <div className="grid grid-cols-3 gap-1.5">
              {kbdLevels.map((item) => {
                const active = kbdBacklight === item.level;
                return (
                  <button
                    key={item.level}
                    type="button"
                    onClick={() => onSetKbdBacklight(item.level)}
                    className={`h-[30px] rounded-[9px] border text-[11px] font-bold cursor-pointer transition-colors ${
                      active
                        ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-[#EAF3FF]'
                        : 'bg-white/5 border-[#5B6A5B]/50 text-[#9BA8C7] hover:bg-white/10'
                    }`}
                  >
                    {item.label}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Touchpad & Tap-to-click */}
          <div className="flex items-center gap-2.5 pt-1 border-t border-white/10">
            <div
              className={`w-[30px] h-[30px] rounded-[8px] bg-[#5FB8FF]/15 border flex items-center justify-center shrink-0 ${
                touchpadEnabled ? 'border-[#5FB8FF]' : 'border-transparent'
              }`}
            >
              <Touchpad className="w-4 h-4 text-[#5FB8FF]" />
            </div>
            <div className="flex-1 min-w-0">
              <div className="text-[12px] font-bold text-[#F4F2FF]">Touchpad integrado</div>
              <div className="text-[10px] text-[#8F88B8]">
                {touchpadEnabled ? 'Activo en KWin Wayland' : 'Bloqueado (útil con ratón)'}
              </div>
            </div>
            <ToggleSwitch checked={touchpadEnabled} onClick={onToggleTouchpad} />
          </div>

          <div className="flex items-center gap-2.5">
            <div
              className={`w-[30px] h-[30px] rounded-[8px] bg-[#B84DFF]/15 border flex items-center justify-center shrink-0 ${
                touchpadEnabled && touchpadTap ? 'border-[#B84DFF]' : 'border-transparent'
              }`}
            >
              <MousePointerClick className="w-4 h-4 text-[#B84DFF]" />
            </div>
            <div className="flex-1 min-w-0">
              <div className="text-[12px] font-bold text-[#F4F2FF]">Tocar para hacer clic</div>
              <div className="text-[10px] text-[#8F88B8]">Tap-to-Click rápido</div>
            </div>
            <ToggleSwitch
              checked={touchpadEnabled && touchpadTap}
              disabled={!touchpadEnabled}
              onClick={onToggleTouchpadTap}
            />
          </div>

          {/* Caffeine Mode */}
          <div className="flex items-center gap-2.5 pt-1 border-t border-white/10">
            <div
              className={`w-[30px] h-[30px] rounded-[8px] bg-[#FFD166]/15 border flex items-center justify-center shrink-0 ${
                caffeineOn ? 'border-[#FFD166]' : 'border-transparent'
              }`}
            >
              <Coffee className="w-4 h-4 text-[#FFD166]" />
            </div>
            <div className="flex-1 min-w-0">
              <div className="text-[12px] font-bold text-[#F4F2FF]">Modo Cafeína</div>
              <div className="text-[10px] text-[#8F88B8] truncate">
                {caffeineOn ? 'Evitando suspensión y bloqueo' : 'Suspensión automática normal'}
              </div>
            </div>
            <ToggleSwitch checked={caffeineOn} onClick={onToggleCaffeine} />
          </div>
        </div>
      </div>

      {/* Right Column: MINATO Appearance, Shell & Kubuntu Maintenance */}
      <div className="flex flex-col gap-3 min-h-0">
        {/* Appearance, Wallpaper & Shell Behavior */}
        <div className="flex-1 min-h-0 rounded-[18px] bg-[#120E26]/65 border border-[#5B6A5B]/60 p-3.5 flex flex-col justify-between gap-2">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-[14px] font-bold text-[#F4F2FF]">
              <Palette className="w-4 h-4 text-[#E94FC9]" />
              <span>Personalización MINATO</span>
            </div>
            <button
              type="button"
              onClick={onToggleTheme}
              className={`h-[28px] px-2.5 rounded-[8px] border text-[11px] font-bold flex items-center gap-1.5 cursor-pointer transition-colors ${
                darkMode
                  ? 'bg-[#B84DFF]/20 border-[#B84DFF] text-[#F4F2FF]'
                  : 'bg-[#FFD166]/20 border-[#FFD166] text-[#F4F2FF]'
              }`}
            >
              {darkMode ? <Moon className="w-3.5 h-3.5 text-[#B84DFF]" /> : <Sun className="w-3.5 h-3.5 text-[#FFD166]" />}
              <span>{darkMode ? 'Oscuro' : 'Claro'}</span>
            </button>
          </div>

          {/* Quick Wallpaper Picker */}
          <div className="space-y-1.5">
            <div className="flex items-center justify-between text-[11.5px]">
              <span className="font-semibold text-[#C6D2FF] flex items-center gap-1.5">
                <ImageIcon className="w-3.5 h-3.5 text-[#00E5FF]" />
                <span>Fondo de pantalla</span>
              </span>
              <span className="text-[10.5px] text-[#8F88B8] truncate max-w-[150px]">{wallpaper.name}</span>
            </div>

            <div className="grid grid-cols-3 gap-1.5">
              {wallpapers.slice(0, 6).map((wp) => {
                const selected = wp.id === wallpaper.id;
                return (
                  <button
                    key={wp.id}
                    type="button"
                    onClick={() => onSelectWallpaper(wp)}
                    className={`relative h-[42px] rounded-[9px] overflow-hidden border cursor-pointer transition-all group ${
                      selected
                        ? 'border-[#00E5FF] ring-1 ring-[#00E5FF]/60'
                        : 'border-white/15 hover:border-white/40'
                    }`}
                  >
                    <img
                      src={wp.src}
                      alt={wp.name}
                      className="w-full h-full object-cover group-hover:scale-105 transition-transform"
                    />
                    <div className="absolute inset-0 bg-gradient-to-t from-black/75 via-black/15 to-transparent" />
                    <span className="absolute bottom-1 left-1.5 right-4 text-left text-[9.5px] font-semibold text-white truncate">
                      {wp.name}
                    </span>
                    {selected && (
                      <span className="absolute top-1 right-1 w-3.5 h-3.5 rounded-full bg-[#00E5FF] text-[#080514] flex items-center justify-center">
                        <Check className="w-2.5 h-2.5 stroke-[3]" />
                      </span>
                    )}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Dock & Panel Behavior */}
          <div className="space-y-1.5 pt-1 border-t border-white/10">
            <div className="flex items-center gap-2.5">
              <div
                className={`w-[28px] h-[28px] rounded-[8px] bg-[#00E5FF]/15 border flex items-center justify-center shrink-0 ${
                  dockAutoHide ? 'border-[#00E5FF]' : 'border-transparent'
                }`}
              >
                <PanelBottom className="w-3.5 h-3.5 text-[#00E5FF]" />
              </div>
              <div className="flex-1 min-w-0">
                <div className="text-[12px] font-bold text-[#F4F2FF]">Auto-ocultar Dock</div>
                <div className="text-[10px] text-[#8F88B8]">Aparece al acercar el puntero abajo</div>
              </div>
              <ToggleSwitch checked={dockAutoHide} onClick={onToggleDockAutoHide} />
            </div>

            <div className="flex items-center gap-2.5">
              <div
                className={`w-[28px] h-[28px] rounded-[8px] bg-[#E94FC9]/15 border flex items-center justify-center shrink-0 ${
                  dashboardPinned ? 'border-[#E94FC9]' : 'border-transparent'
                }`}
              >
                <Pin className="w-3.5 h-3.5 text-[#E94FC9]" />
              </div>
              <div className="flex-1 min-w-0">
                <div className="text-[12px] font-bold text-[#F4F2FF]">Mantener panel fijo</div>
                <div className="text-[10px] text-[#8F88B8]">No cerrar al sacar el puntero</div>
              </div>
              <ToggleSwitch checked={dashboardPinned} onClick={onToggleDashboardPinned} />
            </div>
          </div>
        </div>

        {/* Maintenance & Kubuntu System Actions */}
        <div className="rounded-[18px] bg-[#120E26]/65 border border-[#5B6A5B]/60 p-3.5 flex flex-col gap-2.5">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-[14px] font-bold text-[#F4F2FF]">
              <Settings className="w-4 h-4 text-[#00E5FF]" />
              <span>Mantenimiento Kubuntu</span>
            </div>
            <span className="font-mono-tabular text-[11px] font-semibold text-[#39FF9C]">
              {storageFreeGb} GB libres
            </span>
          </div>

          <div className="grid grid-cols-4 gap-1.5">
            <button
              type="button"
              onClick={onSuspendLaptop}
              className="h-[40px] rounded-[10px] bg-white/8 hover:bg-[#00E5FF]/15 border border-[#5B6A5B]/50 hover:border-[#00E5FF]/70 text-[#F4F2FF] text-[10.5px] font-bold flex flex-col items-center justify-center gap-0.5 cursor-pointer transition-colors"
            >
              <Moon className="w-3.5 h-3.5 text-[#00E5FF]" />
              <span>Suspender</span>
            </button>
            <button
              type="button"
              onClick={onReloadShell}
              className="h-[40px] rounded-[10px] bg-white/8 hover:bg-[#B84DFF]/20 border border-[#5B6A5B]/50 hover:border-[#B84DFF]/70 text-[#F4F2FF] text-[10.5px] font-bold flex flex-col items-center justify-center gap-0.5 cursor-pointer transition-colors"
            >
              <RefreshCw className="w-3.5 h-3.5 text-[#B84DFF]" />
              <span>Recargar</span>
            </button>
            <button
              type="button"
              onClick={onCleanCache}
              className="h-[40px] rounded-[10px] bg-white/8 hover:bg-[#FFD166]/15 border border-[#5B6A5B]/50 hover:border-[#FFD166]/70 text-[#F4F2FF] text-[10.5px] font-bold flex flex-col items-center justify-center gap-0.5 cursor-pointer transition-colors"
            >
              <Trash2 className="w-3.5 h-3.5 text-[#FFD166]" />
              <span>Limpiar</span>
            </button>
            <button
              type="button"
              onClick={onOpenInfoCenter}
              className="h-[40px] rounded-[10px] bg-white/8 hover:bg-[#39FF9C]/15 border border-[#5B6A5B]/50 hover:border-[#39FF9C]/70 text-[#F4F2FF] text-[10.5px] font-bold flex flex-col items-center justify-center gap-0.5 cursor-pointer transition-colors"
            >
              <Cpu className="w-3.5 h-3.5 text-[#39FF9C]" />
              <span>Info PC</span>
            </button>
          </div>

          <button
            type="button"
            onClick={onOpenFullSettings}
            style={{ background: 'linear-gradient(90deg, #B84DFF 0%, #00E5FF 100%)' }}
            className="h-[36px] rounded-[10px] text-white text-[12px] font-bold flex items-center justify-center gap-2 cursor-pointer hover:brightness-110"
          >
            <Settings className="w-4 h-4" />
            <span>Configuración completa de KDE</span>
          </button>
        </div>
      </div>
    </div>
  );
};
