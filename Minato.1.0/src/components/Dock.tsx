import React, { useMemo, useRef, useState } from 'react';
import { APPS_CATALOG } from '../data/catalog';
import { AppEntry } from '../types/minato';
import { AppIcon } from './AppIcon';

interface DockProps {
  apps: AppEntry[];
  openAppKeys: string[];
  activeAppKey: string | null;
  autoHide: boolean;
  onAddApp: (app: AppEntry) => void;
  onRemoveApp: (index: number) => void;
  onMoveApp: (from: number, to: number) => void;
  onLaunchApp: (app: AppEntry) => void;
  onToggleKickoff: () => void;
  kickoffOpen: boolean;
}

export const Dock: React.FC<DockProps> = ({
  apps,
  openAppKeys,
  activeAppKey,
  autoHide,
  onAddApp,
  onRemoveApp,
  onMoveApp,
  onLaunchApp,
  onToggleKickoff,
  kickoffOpen,
}) => {
  const [managerOpen, setManagerOpen] = useState(false);
  const [searchText, setSearchText] = useState('');
  const [hoverX, setHoverX] = useState<number | null>(null);
  const [hoveredName, setHoveredName] = useState<string | null>(null);
  const [dragIndex, setDragIndex] = useState<number | null>(null);
  const [dockHovered, setDockHovered] = useState(false);
  const rowRef = useRef<HTMLDivElement>(null);

  const centerIdx = Math.ceil(apps.length / 2);
  const leftApps = apps.slice(0, centerIdx);
  const rightApps = apps.slice(centerIdx);

  const filteredCatalog = useMemo(() => {
    const q = searchText.trim().toLowerCase();
    if (!q) return APPS_CATALOG;
    return APPS_CATALOG.filter((a) => a.name.toLowerCase().includes(q));
  }, [searchText]);

  const computeMagnification = (slotCenterX: number): number => {
    if (hoverX === null) return 1.0;
    const zoomRadius = 198;
    const maxZoom = 1.4;
    const distance = Math.abs(hoverX - slotCenterX);
    const influence = Math.max(0, 1 - distance / zoomRadius);
    return 1 + (maxZoom - 1) * influence;
  };

  const handlePointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (!rowRef.current) return;
    const rect = rowRef.current.getBoundingClientRect();
    setHoverX(e.clientX - rect.left);
  };

  const slotWidth = 60;
  const launcherWidth = 54;

  const renderAppSlot = (app: AppEntry, globalIndex: number, slotCenterX: number) => {
    const mag = computeMagnification(slotCenterX);
    const isHovered = hoveredName === app.name;
    const isDragged = dragIndex === globalIndex;
    const key = app.appKey ?? (app.command[0]?.split('/').pop() || app.name);
    const isOpen = openAppKeys.includes(key);
    const isActive = activeAppKey === key;

    return (
      <div
        key={app.name}
        draggable
        onDragStart={(e) => {
          setDragIndex(globalIndex);
          e.dataTransfer.effectAllowed = 'move';
        }}
        onDragOver={(e) => {
          e.preventDefault();
          if (dragIndex !== null && dragIndex !== globalIndex) {
            onMoveApp(dragIndex, globalIndex);
            setDragIndex(globalIndex);
          }
        }}
        onDragEnd={() => setDragIndex(null)}
        style={{ width: slotWidth }}
        onMouseEnter={() => setHoveredName(app.name)}
        onMouseLeave={() => setHoveredName(null)}
        onClick={() => onLaunchApp(app)}
        className={`relative h-[86px] flex flex-col items-center justify-end pb-3 cursor-pointer transition-opacity ${
          isDragged ? 'opacity-40' : 'opacity-100'
        }`}
      >
        {isHovered && (
          <div className="absolute -top-3 left-1/2 -translate-x-1/2 px-2.5 py-1 rounded-[8px] bg-[#1B1D2B]/95 border border-[#5F4B8B]/50 text-white text-[11px] font-medium whitespace-nowrap shadow-lg pointer-events-none z-30">
            {app.name}
          </div>
        )}

        <div
          style={{
            transform: `translateY(${-(mag - 1) * 26}px) scale(${mag})`,
            transformOrigin: 'bottom center',
          }}
          className="transition-transform duration-75 ease-out"
        >
          <AppIcon icon={app.icon} size={44} />
        </div>

        {/* Running / Active App Indicator */}
        {isOpen && (
          <span
            className={`absolute bottom-1 h-[3px] rounded-full transition-all ${
              isActive ? 'w-4 bg-[#00E5FF]' : 'w-1.5 bg-[#B84DFF]'
            }`}
          />
        )}
      </div>
    );
  };

  const totalRowWidth = apps.length * slotWidth + launcherWidth;
  const hiddenState = autoHide && !dockHovered && !managerOpen && !kickoffOpen;

  return (
    <>
      {/* App Manager Panel (Aplicaciones) */}
      {managerOpen && (
        <div className="fixed bottom-[122px] left-1/2 -translate-x-1/2 z-50 w-[520px] max-w-[94vw] h-[370px] rounded-[22px] bg-[#161928]/95 backdrop-blur-2xl border border-[#5F4B8B]/55 shadow-[0_24px_60px_rgba(0,0,0,0.75)] flex flex-col p-5">
          <div className="flex items-start justify-between">
            <div>
              <h2 className="font-display text-white text-[19px] font-semibold leading-tight">
                Aplicaciones del Dock
              </h2>
              <p className="text-[#AEB4C8] text-[11px] mt-0.5">
                Añade, quita o arrastra iconos en el Dock para reordenarlos
              </p>
            </div>
            <button
              type="button"
              onClick={() => setManagerOpen(false)}
              className="w-8 h-8 rounded-[10px] bg-[#2D3448]/35 hover:bg-[#2D3448]/70 text-white text-[20px] flex items-center justify-center cursor-pointer transition-colors"
            >
              ×
            </button>
          </div>

          <div className="mt-3.5 h-[34px] rounded-[10px] bg-[#2D3448]/35 border border-[#5F4B8B]/40 flex items-center px-3 focus-within:border-[#00E5FF]">
            <input
              type="text"
              autoFocus
              value={searchText}
              onChange={(e) => setSearchText(e.target.value)}
              placeholder="Buscar aplicación..."
              className="w-full bg-transparent text-white text-[12px] placeholder-[#8992A8] outline-none"
            />
          </div>

          <div className="mt-3 flex-1 overflow-y-auto pr-1 space-y-1">
            {filteredCatalog.map((app) => {
              const dockIndex = apps.findIndex((item) => item.name === app.name);
              const alreadyAdded = dockIndex >= 0;
              return (
                <div
                  key={app.name}
                  className="h-[46px] flex items-center gap-2.5 px-1.5 rounded-xl hover:bg-white/5"
                >
                  <AppIcon icon={app.icon} size={30} />
                  <span className="flex-1 text-[#F0F2FA] text-[12px] truncate">{app.name}</span>
                  <button
                    type="button"
                    disabled={alreadyAdded}
                    onClick={() => onAddApp(app)}
                    className={`w-[76px] h-[30px] rounded-[9px] text-[11px] font-bold border transition-colors whitespace-nowrap shrink-0 ${
                      alreadyAdded
                        ? 'bg-[#3B4658]/25 border-[#6B7B8D]/45 text-[#AEB4C8] opacity-65 cursor-default'
                        : 'bg-[#30FF80]/15 border-[#39FF9C] text-[#39FF9C] hover:bg-[#30FF80]/25 cursor-pointer'
                    }`}
                  >
                    {alreadyAdded ? 'Añadida' : 'AÑADIR'}
                  </button>
                  <button
                    type="button"
                    disabled={!alreadyAdded}
                    onClick={() => alreadyAdded && onRemoveApp(dockIndex)}
                    className={`w-[86px] h-[30px] rounded-[9px] text-[10px] font-bold border transition-colors whitespace-nowrap shrink-0 ${
                      alreadyAdded
                        ? 'bg-[#202D45]/40 border-[#FF315A] text-[#FF315A] hover:bg-[#FF315A]/20 cursor-pointer'
                        : 'bg-[#202D45]/20 border-[#FF315A]/30 text-[#FF315A]/40 cursor-default'
                    }`}
                  >
                    ELIMINAR
                  </button>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* Auto-hide bottom hover sensor */}
      {autoHide && (
        <div
          onMouseEnter={() => setDockHovered(true)}
          className="fixed bottom-0 left-1/4 right-1/4 h-4 z-30"
        />
      )}

      {/* Floating Dock */}
      <div
        onMouseEnter={() => setDockHovered(true)}
        onMouseLeave={() => setDockHovered(false)}
        className={`fixed bottom-2 left-1/2 -translate-x-1/2 z-40 select-none transition-transform duration-200 max-w-[96vw] ${
          hiddenState ? 'translate-y-[84px]' : 'translate-y-0'
        }`}
      >
        <div className="relative flex items-end justify-center">
          {/* '+' App Manager circular button */}
          <button
            type="button"
            onClick={() => setManagerOpen((v) => !v)}
            title="Gestionar aplicaciones del Dock"
            className={`absolute -top-3 left-2 z-20 w-[36px] h-[36px] rounded-full bg-[#25283A]/90 border border-[#39FF9C] text-[#39FF9C] text-[22px] leading-none flex items-center justify-center shadow-[0_0_16px_rgba(57,255,156,0.28)] hover:scale-105 transition-transform cursor-pointer ${
              managerOpen ? 'rotate-45' : ''
            }`}
          >
            +
          </button>

          {/* Dock Pill Container */}
          <div
            ref={rowRef}
            onPointerMove={handlePointerMove}
            onPointerLeave={() => {
              setHoverX(null);
              setHoveredName(null);
            }}
            style={{ minWidth: Math.min(window.innerWidth * 0.94, Math.max(460, totalRowWidth + 32)) }}
            className="relative h-[74px] px-4 rounded-[25px] bg-[#161928]/88 backdrop-blur-2xl border-2 border-[#B84DFF] shadow-[0_14px_40px_rgba(0,0,0,0.65),0_0_24px_rgba(184,77,255,0.22)] flex items-end justify-center overflow-x-auto sm:overflow-visible"
          >
            <div className="flex items-end justify-center">
              {leftApps.map((app, i) =>
                renderAppSlot(app, i, i * slotWidth + slotWidth / 2)
              )}

              {/* Central Kickoff Launcher '◉' */}
              <div
                style={{ width: launcherWidth }}
                className="h-[74px] flex items-center justify-center shrink-0"
              >
                <button
                  type="button"
                  onClick={onToggleKickoff}
                  title="Lanzador de aplicaciones (Alt+Espacio)"
                  className={`w-[38px] h-[38px] rounded-full border flex items-center justify-center text-[22px] transition-all cursor-pointer ${
                    kickoffOpen
                      ? 'bg-[#2D4B75]/75 border-[#00E5FF] text-[#00E5FF] shadow-[0_0_14px_rgba(0,229,255,0.5)]'
                      : 'bg-[#2D4B75]/35 border-[#72CFFF]/60 text-[#68D9FF] hover:bg-[#2D4B75]/60 hover:border-[#00E5FF]'
                  }`}
                >
                  ◉
                </button>
              </div>

              {rightApps.map((app, i) =>
                renderAppSlot(
                  app,
                  centerIdx + i,
                  leftApps.length * slotWidth + launcherWidth + i * slotWidth + slotWidth / 2
                )
              )}
            </div>
          </div>
        </div>
      </div>
    </>
  );
};
