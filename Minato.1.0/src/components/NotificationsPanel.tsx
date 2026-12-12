import React from 'react';
import { Bell, BellOff, CheckCheck, Trash2, Wifi, Bluetooth, Music, Settings } from 'lucide-react';
import { MinatoNotification } from '../types/minato';

interface NotificationsPanelProps {
  open: boolean;
  notifications: MinatoNotification[];
  dndOn: boolean;
  onToggleDnd: () => void;
  onMarkAllRead: () => void;
  onClearAll: () => void;
}

export const NotificationsPanel: React.FC<NotificationsPanelProps> = ({
  open,
  notifications,
  dndOn,
  onToggleDnd,
  onMarkAllRead,
  onClearAll,
}) => {
  if (!open) return null;

  const renderIcon = (kind: MinatoNotification['kind']) => {
    switch (kind) {
      case 'wifi':
        return <Wifi className="w-4 h-4 text-[#00E5FF] shrink-0" />;
      case 'bluetooth':
        return <Bluetooth className="w-4 h-4 text-[#5FB8FF] shrink-0" />;
      case 'media':
        return <Music className="w-4 h-4 text-[#B84DFF] shrink-0" />;
      case 'system':
        return <Settings className="w-4 h-4 text-[#39FF9C] shrink-0" />;
      default:
        return <Bell className="w-4 h-4 text-[#00E5FF] shrink-0" />;
    }
  };

  return (
    <div className="fixed top-[64px] right-4 sm:right-6 z-50 w-[330px] max-w-[92vw] rounded-[22px] bg-[#0A0F1A]/94 backdrop-blur-2xl border border-[#5D8FE8]/50 shadow-[0_20px_50px_rgba(0,0,0,0.75)] p-4 select-none flex flex-col gap-3">
      <div className="flex items-center justify-between">
        <div className="font-display text-[13px] font-bold tracking-[1.8px] text-[#EAF3FF]">
          NOTIFICACIONES
        </div>
        <div className="flex items-center gap-1.5">
          <button
            type="button"
            onClick={onToggleDnd}
            title={dndOn ? 'Desactivar No molestar' : 'Activar No molestar'}
            className={`px-2 py-1 rounded-lg text-[10.5px] font-semibold flex items-center gap-1 cursor-pointer border ${
              dndOn
                ? 'bg-[#E94FC9]/20 border-[#E94FC9] text-[#F7A6FF]'
                : 'bg-white/5 border-white/10 text-[#C6D2FF] hover:text-white'
            }`}
          >
            <BellOff className="w-3 h-3" />
            <span>{dndOn ? 'DND' : 'Silenciar'}</span>
          </button>
          {notifications.length > 0 && (
            <>
              <button
                type="button"
                onClick={onMarkAllRead}
                title="Marcar leídas"
                className="p-1.5 rounded-lg bg-white/5 hover:bg-white/15 text-[#00E5FF] cursor-pointer"
              >
                <CheckCheck className="w-3.5 h-3.5" />
              </button>
              <button
                type="button"
                onClick={onClearAll}
                title="Limpiar historial"
                className="p-1.5 rounded-lg bg-white/5 hover:bg-[#FF315A]/20 text-[#FF6B8A] cursor-pointer"
              >
                <Trash2 className="w-3.5 h-3.5" />
              </button>
            </>
          )}
        </div>
      </div>

      <div className="max-h-[280px] overflow-y-auto space-y-2 pr-0.5">
        {notifications.length === 0 ? (
          <div className="py-10 text-center text-[12px] text-[#7188A8]">
            No hay notificaciones recientes
          </div>
        ) : (
          notifications.map((n) => (
            <div
              key={n.id}
              className={`p-2.5 rounded-xl border flex items-start gap-2.5 ${
                n.read
                  ? 'bg-white/[0.02] border-white/10 opacity-80'
                  : 'bg-[#171236]/80 border-[#00E5FF]/50'
              }`}
            >
              <div className="mt-0.5">{renderIcon(n.kind)}</div>
              <div className="flex-1 min-w-0">
                <div className="flex items-center justify-between gap-2">
                  <span className="text-[12px] font-bold text-white truncate">{n.title}</span>
                  <span className="font-mono-tabular text-[10px] text-[#8992A8] shrink-0">
                    {n.time}
                  </span>
                </div>
                <p className="text-[11px] text-[#C6D2FF] mt-0.5 leading-snug">{n.body}</p>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
};
