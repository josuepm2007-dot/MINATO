import React, { useEffect, useState } from 'react';
import {
  Battery,
  BatteryCharging,
  Bell,
  BellOff,
  Search,
  Volume2,
  VolumeX,
  Wifi,
  WifiOff,
} from 'lucide-react';
import { BAR_LAUNCHERS, DESKTOP_COLORS } from '../data/catalog';
import { AppEntry } from '../types/minato';
import { AppIcon } from './AppIcon';

interface BarProps {
  currentDesktop: number;
  desktopCount: number;
  openAppKeys: string[];
  activeAppKey: string | null;
  onSwitchDesktop: (index: number) => void;
  onLaunchApp: (app: AppEntry) => void;
  dashboardOpen: boolean;
  onDashboardToggle: () => void;
  onDashboardEnter: () => void;
  onDashboardLeave: () => void;
  onToggleKickoff: () => void;
  onToggleCalendar: () => void;
  onToggleNotifications: () => void;
  onOpenSettingsTab: () => void;
  onOpenWifiTab: () => void;
  wifiConnected: boolean;
  wifiSsid: string;
  airplaneOn: boolean;
  volume: number;
  muted: boolean;
  battery: number;
  batteryCharging: boolean;
  dndOn: boolean;
  unreadNotifications: number;
}

function formatBarClock(d: Date): string {
  const days = ['dom', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb'];
  const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
  const day = days[d.getDay()];
  const mon = months[d.getMonth()];
  const date = d.getDate();
  const hours24 = d.getHours();
  const ap = hours24 >= 12 ? 'PM' : 'AM';
  const h12 = String(hours24 % 12 || 12).padStart(2, '0');
  const min = String(d.getMinutes()).padStart(2, '0');
  return `${day} ${mon} ${date}  ${h12}:${min} ${ap}`;
}

export const Bar: React.FC<BarProps> = ({
  currentDesktop,
  desktopCount,
  openAppKeys,
  activeAppKey,
  onSwitchDesktop,
  onLaunchApp,
  dashboardOpen,
  onDashboardToggle,
  onDashboardEnter,
  onDashboardLeave,
  onToggleKickoff,
  onToggleCalendar,
  onToggleNotifications,
  onOpenSettingsTab,
  onOpenWifiTab,
  wifiConnected,
  wifiSsid,
  airplaneOn,
  volume,
  muted,
  battery,
  batteryCharging,
  dndOn,
  unreadNotifications,
}) => {
  const [clockText, setClockText] = useState(() => formatBarClock(new Date()));

  useEffect(() => {
    const id = setInterval(() => setClockText(formatBarClock(new Date())), 1000);
    return () => clearInterval(id);
  }, []);

  return (
    <header className="relative z-40 w-full px-3 sm:px-4 pt-2 select-none">
      <div className="relative h-[50px] rounded-[16px] bg-white/80 dark:bg-[#0B0D19]/84 backdrop-blur-xl border border-slate-300/70 dark:border-[#4C8DCA]/35 shadow-[0_8px_28px_rgba(0,0,0,0.22)] dark:shadow-[0_8px_28px_rgba(0,0,0,0.55)] flex items-center justify-between px-3 sm:px-3.5 overflow-hidden transition-colors">
        <div className="pointer-events-none absolute top-0 left-0 right-0 h-[1px] bg-white/50 dark:bg-white/20" />

        {/* Left: Launchers + Virtual Desktops */}
        <div className="flex items-center gap-1.5 sm:gap-2 min-w-0">
          <div className="hidden sm:flex items-center gap-1">
            {BAR_LAUNCHERS.map((app) => {
              const key = app.appKey ?? app.name;
              const isOpen = openAppKeys.includes(key);
              const isFocused = activeAppKey === key;
              return (
                <button
                  key={app.name}
                  type="button"
                  title={app.name}
                  onClick={() => onLaunchApp(app)}
                  className={`relative w-[34px] h-[36px] rounded-[10px] flex items-center justify-center transition-colors duration-150 cursor-pointer border ${
                    isFocused
                      ? 'bg-[#00E5FF]/15 border-[#00E5FF]/55'
                      : 'border-transparent hover:bg-slate-900/10 dark:hover:bg-[#3D5C85]/35 hover:border-[#68CFFF]/50'
                  }`}
                >
                  <AppIcon icon={app.icon} size={23} />
                  {isOpen && (
                    <span
                      className={`absolute bottom-[2px] h-[2px] rounded-full ${
                        isFocused ? 'w-3.5 bg-[#00E5FF]' : 'w-1.5 bg-[#B84DFF]'
                      }`}
                    />
                  )}
                </button>
              );
            })}
          </div>

          <div className="hidden sm:block w-[1px] h-[25px] bg-slate-400/35 dark:bg-[#7C82A0]/35 mx-1 shrink-0" />

          {/* Virtual Desktop Switcher */}
          <div
            className="flex items-center gap-1"
            onWheel={(e) => {
              if (e.deltaY < 0 && currentDesktop > 1) {
                onSwitchDesktop(currentDesktop - 1);
              } else if (e.deltaY > 0 && currentDesktop < desktopCount) {
                onSwitchDesktop(currentDesktop + 1);
              }
            }}
            title="Escritorios virtuales (clic, rueda o Ctrl+1/2/3)"
          >
            {Array.from({ length: desktopCount }).map((_, idx) => {
              const num = idx + 1;
              const active = currentDesktop === num;
              const color = DESKTOP_COLORS[idx] ?? '#00E5FF';
              return (
                <button
                  key={num}
                  type="button"
                  onClick={() => onSwitchDesktop(num)}
                  style={{
                    color: active ? color : undefined,
                    borderColor: active ? color : 'transparent',
                    backgroundColor: active ? 'rgba(32, 42, 64, 0.55)' : undefined,
                  }}
                  className={`w-[28px] h-[28px] rounded-[8px] font-mono-tabular text-[12px] flex items-center justify-center transition-all duration-150 cursor-pointer border ${
                    active
                      ? 'font-bold border-[1.5px]'
                      : 'text-slate-700 dark:text-[#C6D2FF] hover:bg-slate-900/10 dark:hover:bg-[#3D5C85]/25'
                  }`}
                >
                  {num}
                </button>
              );
            })}
          </div>
        </div>

        {/* Center: MINATO Control Center Trigger */}
        <div className="sm:absolute sm:left-1/2 sm:-translate-x-1/2">
          <button
            type="button"
            onClick={onDashboardToggle}
            onMouseEnter={onDashboardEnter}
            onMouseLeave={onDashboardLeave}
            className={`font-display w-[104px] h-[30px] rounded-[10px] text-[11px] font-bold tracking-[2.2px] border transition-all duration-150 cursor-pointer flex items-center justify-center whitespace-nowrap shrink-0 ${
              dashboardOpen
                ? 'bg-gradient-to-b from-[#5B91D8]/65 to-[#3C70A8]/50 border-[#00E5FF] text-white shadow-[0_0_16px_rgba(0,229,255,0.28)]'
                : 'bg-slate-900/10 dark:bg-gradient-to-b dark:from-[#3B527F]/35 dark:to-[#2B3657]/25 border-slate-400/50 dark:border-[#7FAEDB]/45 text-slate-900 dark:text-[#D8ECFF] hover:border-[#00E5FF]/65'
            }`}
          >
            MINATO
          </button>
        </div>

        {/* Right: System Tray Indicators & Clock */}
        <div className="flex items-center gap-1.5 sm:gap-2.5 text-[12px] text-slate-800 dark:text-[#E8F1FF]">
          <button
            type="button"
            onClick={onToggleKickoff}
            title="Buscar aplicaciones (Alt+Espacio)"
            className="p-1.5 rounded-lg hover:bg-slate-900/10 dark:hover:bg-white/10 text-slate-700 dark:text-[#C6D2FF] hover:text-[#00E5FF] transition-colors cursor-pointer"
          >
            <Search className="w-4 h-4" />
          </button>

          <button
            type="button"
            onClick={onOpenWifiTab}
            title={airplaneOn ? 'Modo avión' : wifiConnected ? `Wi-Fi: ${wifiSsid}` : 'Wi-Fi desconectado'}
            className="flex items-center gap-1.5 px-1.5 sm:px-2 py-1 rounded-lg hover:bg-slate-900/10 dark:hover:bg-white/10 transition-colors cursor-pointer"
          >
            {wifiConnected && !airplaneOn ? (
              <Wifi className="w-4 h-4 text-[#00A8C6] dark:text-[#00E5FF]" />
            ) : (
              <WifiOff className="w-4 h-4 text-slate-500 dark:text-[#8F88B8]" />
            )}
            <span className="hidden xl:inline text-[11px] text-slate-700 dark:text-[#C6D2FF] max-w-[110px] truncate">
              {airplaneOn ? 'Avión' : wifiConnected ? wifiSsid : 'Sin red'}
            </span>
          </button>

          <button
            type="button"
            onClick={onOpenSettingsTab}
            title="Audio y Volumen"
            className="hidden md:flex items-center gap-1 px-2 py-1 rounded-lg hover:bg-slate-900/10 dark:hover:bg-white/10 transition-colors cursor-pointer text-[11px] font-mono-tabular"
          >
            {muted || volume === 0 ? (
              <VolumeX className="w-4 h-4 text-[#E94FC9]" />
            ) : (
              <Volume2 className="w-4 h-4 text-[#00A8C6] dark:text-[#00E5FF]" />
            )}
            <span>{muted ? 'Mudo' : `${volume}%`}</span>
          </button>

          <div
            title={`Batería: ${battery}%`}
            className="hidden lg:flex items-center gap-1 px-1.5 py-1 text-[11px] font-mono-tabular"
          >
            {batteryCharging ? (
              <BatteryCharging className="w-4 h-4 text-[#16A34A] dark:text-[#39FF9C]" />
            ) : (
              <Battery className="w-4 h-4 text-[#B84DFF]" />
            )}
            <span>{battery}%</span>
          </div>

          <button
            type="button"
            onClick={onToggleNotifications}
            title={dndOn ? 'No molestar activado' : 'Notificaciones'}
            className="relative p-1.5 rounded-lg hover:bg-slate-900/10 dark:hover:bg-white/10 text-slate-700 dark:text-[#C6D2FF] hover:text-[#00E5FF] transition-colors cursor-pointer"
          >
            {dndOn ? <BellOff className="w-4 h-4 text-[#E94FC9]" /> : <Bell className="w-4 h-4" />}
            {unreadNotifications > 0 && !dndOn && (
              <span className="absolute top-1 right-1 w-2 h-2 rounded-full bg-[#00E5FF]" />
            )}
          </button>

          <button
            type="button"
            onClick={onToggleCalendar}
            title="Abrir calendario"
            className="px-2 py-1 rounded-lg hover:bg-slate-900/10 dark:hover:bg-white/10 text-slate-900 dark:text-white font-mono-tabular font-medium text-[11.5px] tracking-tight transition-colors cursor-pointer whitespace-nowrap shrink-0"
          >
            {clockText}
          </button>
        </div>
      </div>
    </header>
  );
};
