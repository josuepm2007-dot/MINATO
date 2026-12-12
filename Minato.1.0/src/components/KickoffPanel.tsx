import React, { useMemo, useState } from 'react';
import { Pin, Search, X } from 'lucide-react';
import { APPS_CATALOG } from '../data/catalog';
import { AppEntry } from '../types/minato';
import { AppIcon } from './AppIcon';

interface KickoffPanelProps {
  open: boolean;
  dockAppNames: string[];
  onClose: () => void;
  onLaunchApp: (app: AppEntry) => void;
  onPinToDock: (app: AppEntry) => void;
}

type CategoryFilter = 'all' | 'system' | 'dev' | 'media';

function matchesCategory(app: AppEntry, cat: CategoryFilter): boolean {
  if (cat === 'all') return true;
  const n = app.name.toLowerCase();
  const cmd = app.command.join(' ').toLowerCase();
  if (cat === 'dev') {
    return n.includes('code') || n.includes('konsole') || n.includes('kate') || n.includes('kwrite') || n.includes('xterm');
  }
  if (cat === 'media') {
    return n.includes('spotify') || n.includes('elisa') || n.includes('gwenview') || n.includes('haruna') || n.includes('kmines') || n.includes('steam') || n.includes('spectacle');
  }
  return cmd.includes('system') || n.includes('dolphin') || n.includes('settings') || n.includes('driver') || n.includes('monitor');
}

export const KickoffPanel: React.FC<KickoffPanelProps> = ({
  open,
  dockAppNames,
  onClose,
  onLaunchApp,
  onPinToDock,
}) => {
  const [query, setQuery] = useState('');
  const [category, setCategory] = useState<CategoryFilter>('all');

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return APPS_CATALOG.filter((a) => {
      if (!matchesCategory(a, category)) return false;
      if (!q) return true;
      return a.name.toLowerCase().includes(q);
    });
  }, [query, category]);

  if (!open) return null;

  const categories: { key: CategoryFilter; label: string }[] = [
    { key: 'all', label: 'Todas' },
    { key: 'dev', label: 'Código y Terminal' },
    { key: 'media', label: 'Media y Juegos' },
    { key: 'system', label: 'Sistema' },
  ];

  return (
    <div className="fixed bottom-[106px] left-1/2 -translate-x-1/2 z-50 w-[590px] max-w-[94vw] h-[450px] rounded-[22px] bg-[#0F1224]/95 backdrop-blur-2xl border border-[#00E5FF]/55 shadow-[0_24px_65px_rgba(0,0,0,0.8)] p-4 flex flex-col gap-3 select-none">
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-2">
          <span className="text-[#68D9FF] text-lg">◉</span>
          <span className="font-display text-[14px] font-bold tracking-[1.5px] text-white">
            MINATO · LANZADOR
          </span>
        </div>
        <button
          type="button"
          onClick={onClose}
          className="w-7 h-7 rounded-lg bg-white/5 hover:bg-white/15 text-white flex items-center justify-center cursor-pointer"
        >
          <X className="w-4 h-4" />
        </button>
      </div>

      <div className="h-9 rounded-xl bg-[#1C2038] border border-[#5B4BFF]/50 focus-within:border-[#00E5FF] px-3 flex items-center gap-2">
        <Search className="w-4 h-4 text-[#8992A8]" />
        <input
          type="text"
          autoFocus
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Escape') onClose();
            if (e.key === 'Enter' && filtered.length > 0) {
              onLaunchApp(filtered[0]);
              onClose();
            }
          }}
          placeholder="Buscar aplicaciones instaladas (Enter para abrir)..."
          className="flex-1 bg-transparent text-[13px] text-white placeholder-[#8992A8] outline-none"
        />
      </div>

      <div className="flex items-center gap-1.5 overflow-x-auto pb-0.5 shrink-0">
        {categories.map((cat) => (
          <button
            key={cat.key}
            type="button"
            onClick={() => setCategory(cat.key)}
            className={`px-3 py-1 rounded-lg text-[11px] font-semibold cursor-pointer transition-colors whitespace-nowrap shrink-0 ${
              category === cat.key
                ? 'bg-[#00E5FF]/20 border border-[#00E5FF] text-[#00E5FF]'
                : 'bg-white/5 border border-transparent text-[#AEB4C8] hover:text-white'
            }`}
          >
            {cat.label}
          </button>
        ))}
      </div>

      <div className="flex-1 overflow-y-auto grid grid-cols-3 sm:grid-cols-4 gap-2 pr-1 content-start">
        {filtered.length === 0 ? (
          <div className="col-span-full py-12 text-center text-[13px] text-[#8992A8]">
            No se encontraron aplicaciones para "{query}"
          </div>
        ) : (
          filtered.map((app) => {
            const pinned = dockAppNames.includes(app.name);
            return (
              <div
                key={app.name}
                className="group relative rounded-xl bg-white/[0.03] hover:bg-[#3D5C85]/35 border border-transparent hover:border-[#00E5FF]/45 transition-colors"
              >
                <button
                  type="button"
                  onClick={() => {
                    onLaunchApp(app);
                    onClose();
                  }}
                  className="w-full p-2.5 flex flex-col items-center gap-2 text-center cursor-pointer"
                >
                  <AppIcon icon={app.icon} size={36} />
                  <span className="text-[11px] text-[#EAF3FF] leading-tight line-clamp-2">
                    {app.name}
                  </span>
                </button>
                {!pinned && (
                  <button
                    type="button"
                    title="Fijar al Dock"
                    onClick={(e) => {
                      e.stopPropagation();
                      onPinToDock(app);
                    }}
                    className="opacity-0 group-hover:opacity-100 absolute top-1.5 right-1.5 w-5 h-5 rounded-md bg-[#120E26]/90 border border-[#39FF9C]/60 text-[#39FF9C] flex items-center justify-center cursor-pointer transition-opacity"
                  >
                    <Pin className="w-3 h-3" />
                  </button>
                )}
              </div>
            );
          })
        )}
      </div>
    </div>
  );
};
