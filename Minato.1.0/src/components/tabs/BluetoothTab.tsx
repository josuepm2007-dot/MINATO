import React, { useState } from 'react';
import {
  Bluetooth,
  Check,
  ChevronRight,
  Copy,
  Eye,
  Gamepad2,
  Headphones,
  Keyboard,
  Laptop,
  Link2,
  Mouse,
  Pencil,
  Play,
  Power,
  Radio,
  RefreshCw,
  Search,
  Settings,
  ShieldCheck,
  Smartphone,
  Speaker,
  Volume2,
} from 'lucide-react';
import { BluetoothAudioProfile, BluetoothDevice, BluetoothDeviceKind } from '../../types/minato';

interface BluetoothTabProps {
  powered: boolean;
  discoverable: boolean;
  devices: BluetoothDevice[];
  onTogglePower: () => void;
  onToggleDiscoverable: () => void;
  onConnectDevice: (mac: string) => void;
  onDisconnectDevice: (mac: string) => void;
  onForgetDevice: (mac: string) => void;
  onToggleTrust: (mac: string) => void;
  onSetProfile: (mac: string, profile: BluetoothAudioProfile) => void;
  onRenameDevice: (mac: string, name: string) => void;
  onUseAudioOutput: (mac: string) => void;
  onOpenSettings: () => void;
}

const DeviceKindIcon: React.FC<{ kind: BluetoothDeviceKind; active?: boolean }> = ({ kind, active }) => {
  const cls = `w-5 h-5 shrink-0 ${active ? 'text-[#00E5FF]' : 'text-[#D8CFFF]'}`;
  switch (kind) {
    case 'headphones':
      return <Headphones className={cls} />;
    case 'mouse':
      return <Mouse className={cls} />;
    case 'gamepad':
      return <Gamepad2 className={cls} />;
    case 'keyboard':
      return <Keyboard className={cls} />;
    case 'phone':
      return <Smartphone className={cls} />;
    case 'computer':
      return <Laptop className={cls} />;
    case 'speaker':
      return <Speaker className={cls} />;
    default:
      return <Bluetooth className={cls} />;
  }
};

export const BluetoothTab: React.FC<BluetoothTabProps> = ({
  powered,
  discoverable,
  devices,
  onTogglePower,
  onToggleDiscoverable,
  onConnectDevice,
  onDisconnectDevice,
  onForgetDevice,
  onToggleTrust,
  onSetProfile,
  onRenameDevice,
  onUseAudioOutput,
  onOpenSettings,
}) => {
  const [scanning, setScanning] = useState(false);
  const [expandedMac, setExpandedMac] = useState<string | null>(null);
  const [editingMac, setEditingMac] = useState<string | null>(null);
  const [aliasDraft, setAliasDraft] = useState('');
  const [copiedMac, setCopiedMac] = useState<string | null>(null);
  const [searchTerm, setSearchTerm] = useState('');
  const [statusMsg, setStatusMsg] = useState('');

  const paired = devices
    .filter((d) => d.paired)
    .sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0));
  const available = devices.filter(
    (d) =>
      !d.paired &&
      (!searchTerm.trim() || d.name.toLowerCase().includes(searchTerm.trim().toLowerCase()))
  );
  const connectedList = powered ? paired.filter((d) => d.connected) : [];
  const current = connectedList[0] ?? null;

  const triggerScan = () => {
    if (!powered || scanning) return;
    setScanning(true);
    setStatusMsg('Buscando dispositivos cercanos…');
    setTimeout(() => {
      setScanning(false);
      setStatusMsg('');
    }, 1600);
  };

  const copyMac = async (mac: string) => {
    try {
      await navigator.clipboard.writeText(mac);
    } catch {
      // ignore clipboard restrictions
    }
    setCopiedMac(mac);
    window.setTimeout(() => setCopiedMac(null), 1500);
  };

  return (
    <div className="relative w-full h-full rounded-[16px] overflow-y-auto md:overflow-hidden border border-[#00E5FF] bg-[#09041C] p-3 flex flex-col md:flex-row gap-3">
      <img
        src="/assets/blutu.png"
        alt=""
        className="absolute inset-0 w-full h-full object-cover"
      />
      <div
        className="absolute inset-0 opacity-35"
        style={{
          background:
            'linear-gradient(180deg, rgba(0,229,255,0.27) 0%, rgba(18,8,41,0.34) 50%, rgba(184,77,255,0.4) 100%)',
        }}
      />

      {/* Left Panel */}
      <div
        className="relative z-10 w-full md:w-[296px] rounded-[22px] border-[1.3px] border-[#00E5FF] p-3.5 flex flex-col justify-between gap-2 shrink-0"
        style={{ background: 'linear-gradient(180deg, rgba(27,18,77,0.6) 0%, rgba(11,7,36,0.6) 100%)' }}
      >
        {/* Top circle + Title + Discoverable */}
        <div className="flex flex-col items-center text-center gap-1">
          <button
            type="button"
            onClick={onTogglePower}
            className={`relative w-[94px] h-[94px] rounded-full bg-[#180C42]/60 border-[2.5px] flex items-center justify-center cursor-pointer transition-colors ${
              powered ? 'border-[#B84DFF]' : 'border-[#4A4078]'
            }`}
          >
            {powered && (
              <span
                className={`absolute inset-1 rounded-full border-[4px] border-t-[#00E5FF] border-r-[#B84DFF] border-b-transparent border-l-transparent ${
                  scanning ? 'animate-spin' : ''
                }`}
              />
            )}
            <Bluetooth className={`w-10 h-10 ${powered ? 'text-[#00E5FF]' : 'text-[#7870A8]'}`} />
          </button>

          <h2 className="text-[22px] font-bold text-[#F4F0FF] leading-tight">Bluetooth</h2>
          <div className="flex items-center gap-2">
            <span className={`w-2.5 h-2.5 rounded-full ${powered ? 'bg-[#22E58B]' : 'bg-[#9C6BFF]'}`} />
            <span className={`text-[13.5px] font-medium ${powered ? 'text-[#22E58B]' : 'text-[#B4AADF]'}`}>
              {powered ? (connectedList.length > 0 ? `${connectedList.length} conectado${connectedList.length > 1 ? 's' : ''}` : 'Activado') : 'Desactivado'}
            </span>
          </div>

          {/* Visible / Discoverable Chip */}
          <button
            type="button"
            disabled={!powered}
            onClick={onToggleDiscoverable}
            className={`mt-1 h-7 px-3 rounded-full border text-[11px] font-semibold flex items-center gap-1.5 cursor-pointer transition-colors disabled:opacity-40 whitespace-nowrap ${
              discoverable && powered
                ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-[#00E5FF]'
                : 'bg-[#1C1048]/70 border-[#66439E] text-[#C6D2FF] hover:text-white'
            }`}
          >
            <Eye className="w-3.5 h-3.5" />
            <span>{discoverable && powered ? 'Equipo visible (2m)' : 'Hacer equipo visible'}</span>
          </button>
        </div>

        {/* Current Device Card */}
        <div className="rounded-[16px] bg-[#1C1048]/65 border border-[#B84DFF] p-2.5 flex items-center gap-2.5">
          <DeviceKindIcon kind={current ? current.kind : 'headphones'} active={!!current} />
          <div className="flex-1 min-w-0">
            <div className="text-[10.5px] text-[#B4AADF]">Principal activo:</div>
            <div className="text-[13.5px] font-semibold text-[#F4F0FF] truncate">
              {current ? current.name : 'Ninguno'}
            </div>
            <div className={`text-[11px] ${current ? 'text-[#00E5FF]' : 'text-[#B4AADF]'}`}>
              {current
                ? `${current.profile ? current.profile.toUpperCase() : 'Conectado'}${current.codec ? ` · ${current.codec}` : ''}`
                : 'Multipunto listo'}
            </div>
          </div>
          {current && current.battery >= 0 && (
            <div className="flex flex-col items-center gap-0.5 shrink-0">
              <div className="w-[30px] h-[14px] rounded-[3px] border border-[#22E58B] p-[2px]">
                <div
                  style={{ width: `${current.battery}%` }}
                  className="h-full rounded-[1px] bg-[#22E58B]"
                />
              </div>
              <span className="font-mono-tabular text-[11px] text-[#F4F0FF]">{current.battery}%</span>
            </div>
          )}
        </div>

        {/* Action Buttons */}
        <div className="space-y-1.5">
          <button
            type="button"
            onClick={() => (current ? onDisconnectDevice(current.mac) : onTogglePower())}
            style={{ background: 'linear-gradient(90deg, #6D3BFF 0%, #B84DFF 100%)' }}
            className="w-full h-[36px] rounded-full border border-[#00E5FF] text-white text-[13px] font-semibold flex items-center justify-center gap-2 cursor-pointer hover:brightness-110"
          >
            {current ? <RefreshCw className="w-3.5 h-3.5" /> : <Power className="w-3.5 h-3.5" />}
            <span>{current ? `Desconectar ${current.name.split(' ')[0]}` : powered ? 'Apagar' : 'Encender'}</span>
          </button>

          <button
            type="button"
            disabled={!powered}
            onClick={triggerScan}
            className="w-full h-[36px] rounded-full bg-[#1A0F42]/70 hover:bg-[#2A1966]/80 border border-[#B84DFF] text-[#F4F0FF] text-[13px] flex items-center justify-center gap-2 cursor-pointer disabled:opacity-50"
          >
            <Search className="w-3.5 h-3.5 text-[#00E5FF]" />
            <span>{scanning ? 'Buscando…' : 'Buscar dispositivos'}</span>
          </button>

          {statusMsg && (
            <div className="text-[11px] text-[#00E5FF] text-center truncate">{statusMsg}</div>
          )}
        </div>
      </div>

      {/* Right Column */}
      <div className="relative z-10 flex-1 min-w-0 flex flex-col gap-2.5">
        {/* Paired Devices */}
        <div
          className="flex-1 min-h-0 rounded-[22px] border-[1.3px] border-[#B84DFF] p-3 flex flex-col"
          style={{ background: 'linear-gradient(180deg, rgba(27,18,77,0.52) 0%, rgba(11,7,36,0.52) 100%)' }}
        >
          <div className="flex items-center gap-2 mb-2 shrink-0">
            <Link2 className="w-4 h-4 text-[#00E5FF]" />
            <h3 className="text-[14px] font-semibold text-[#F4F0FF]">
              Dispositivos emparejados
            </h3>
            <span className="px-2 py-0.5 rounded-md bg-white/10 font-mono-tabular text-[10px] text-[#00E5FF]">
              {connectedList.length}/{paired.length}
            </span>
            <span className="flex-1" />
            <button
              type="button"
              onClick={onOpenSettings}
              className="flex items-center gap-0.5 text-[12px] text-[#00E5FF] hover:underline cursor-pointer whitespace-nowrap"
            >
              <span>Gestionar</span>
              <ChevronRight className="w-3.5 h-3.5" />
            </button>
          </div>

          <div className="flex-1 overflow-y-auto space-y-1.5 pr-1 min-h-0">
            {paired.length === 0 ? (
              <div className="h-full flex items-center justify-center text-[13px] text-[#B4AADF]">
                No hay dispositivos emparejados
              </div>
            ) : (
              paired.map((dev) => {
                const expanded = expandedMac === dev.mac;
                const isConn = powered && dev.connected;
                const isAudio = dev.kind === 'headphones' || dev.kind === 'speaker';
                const isEditingName = editingMac === dev.mac;
                return (
                  <div
                    key={dev.mac}
                    className={`rounded-[15px] border transition-colors px-3 py-2 ${
                      isConn
                        ? 'bg-[#2B1D66]/60 border-[#00E5FF]'
                        : 'bg-[#181038]/60 border-[#66439E]'
                    }`}
                  >
                    <div className="flex items-center gap-2.5">
                      <DeviceKindIcon kind={dev.kind} active={isConn} />
                      <span
                        className={`w-2 h-2 rounded-full shrink-0 ${
                          isConn ? 'bg-[#22E58B]' : 'bg-[#9C6BFF]'
                        }`}
                      />
                      <div className="flex-1 min-w-0">
                        <div className="flex items-center gap-1.5 min-w-0">
                          <span className="text-[13.5px] font-semibold text-[#F4F0FF] truncate">
                            {dev.name}
                          </span>
                          {dev.trusted && (
                            <span title="De confianza (reconexión auto)">
                              <ShieldCheck className="w-3.5 h-3.5 text-[#22E58B] shrink-0" />
                            </span>
                          )}
                        </div>
                        <div className={`text-[11px] font-mono-tabular flex items-center gap-1.5 ${isConn ? 'text-[#8EF6FF]' : 'text-[#B4AADF]'}`}>
                          <span>{isConn ? 'Conectado' : 'Emparejado'}</span>
                          {dev.battery >= 0 && <span>· {dev.battery}%</span>}
                          {dev.codec && (
                            <span className="px-1.5 py-0.2 rounded bg-white/10 text-[9.5px] text-white/90">
                              {isAudio && dev.profile ? `${dev.profile.toUpperCase()} / ${dev.codec}` : dev.codec}
                            </span>
                          )}
                        </div>
                      </div>

                      <button
                        type="button"
                        disabled={!powered}
                        onClick={() =>
                          isConn
                            ? isAudio
                              ? onUseAudioOutput(dev.mac)
                              : onDisconnectDevice(dev.mac)
                            : onConnectDevice(dev.mac)
                        }
                        title={
                          isConn
                            ? isAudio
                              ? 'Usar como salida de audio'
                              : 'Desconectar'
                            : 'Conectar'
                        }
                        className="w-[32px] h-[32px] rounded-full bg-[#261647]/70 hover:bg-[#4D2F9E] border border-[#7C4DFF] hover:border-[#00E5FF] text-[#E6DFFF] hover:text-[#00E5FF] flex items-center justify-center cursor-pointer disabled:opacity-45 shrink-0"
                      >
                        {isConn && isAudio ? <Volume2 className="w-3.5 h-3.5" /> : <Play className="w-3.5 h-3.5" />}
                      </button>

                      <button
                        type="button"
                        onClick={() => {
                          setExpandedMac(expanded ? null : dev.mac);
                          setEditingMac(null);
                        }}
                        title="Detalles, perfil y alias"
                        className={`w-[32px] h-[32px] rounded-full border flex items-center justify-center cursor-pointer shrink-0 ${
                          expanded
                            ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-[#00E5FF]'
                            : 'bg-[#261647]/70 hover:bg-[#4D2F9E] border-[#7C4DFF] text-[#E6DFFF]'
                        }`}
                      >
                        <Settings className="w-3.5 h-3.5" />
                      </button>
                    </div>

                    {expanded && (
                      <div className="mt-2 pt-2 border-t border-white/10 space-y-2">
                        {/* MAC + Rename Row */}
                        <div className="flex flex-wrap items-center justify-between gap-2 text-[11px]">
                          <div className="flex items-center gap-1.5">
                            <span className="text-[#B4AADF]">MAC:</span>
                            <span className="font-mono-tabular text-white">{dev.mac}</span>
                            <button
                              type="button"
                              onClick={() => copyMac(dev.mac)}
                              className="p-1 rounded hover:bg-white/10 text-[#00E5FF] cursor-pointer"
                              title="Copiar dirección MAC"
                            >
                              {copiedMac === dev.mac ? <Check className="w-3 h-3 text-[#22E58B]" /> : <Copy className="w-3 h-3" />}
                            </button>
                          </div>

                          {!isEditingName ? (
                            <button
                              type="button"
                              onClick={() => {
                                setEditingMac(dev.mac);
                                setAliasDraft(dev.name);
                              }}
                              className="text-[#00E5FF] hover:underline flex items-center gap-1 cursor-pointer"
                            >
                              <Pencil className="w-3 h-3" />
                              <span>Renombrar</span>
                            </button>
                          ) : (
                            <div className="flex items-center gap-1.5">
                              <input
                                type="text"
                                value={aliasDraft}
                                onChange={(e) => setAliasDraft(e.target.value)}
                                className="h-6 px-2 rounded bg-[#0E0722] border border-[#00E5FF] text-white text-[11px] outline-none w-36"
                              />
                              <button
                                type="button"
                                onClick={() => {
                                  onRenameDevice(dev.mac, aliasDraft);
                                  setEditingMac(null);
                                }}
                                className="h-6 px-2 rounded bg-[#00E5FF] text-[#09041C] text-[10.5px] font-bold cursor-pointer"
                              >
                                OK
                              </button>
                            </div>
                          )}
                        </div>

                        {/* Audio Profile Selector (A2DP vs HFP) for Audio Devices */}
                        {isAudio && (
                          <div className="flex items-center gap-1.5 text-[10.5px]">
                            <span className="text-[#B4AADF]">Perfil:</span>
                            <button
                              type="button"
                              onClick={() => onSetProfile(dev.mac, 'a2dp')}
                              className={`px-2 py-0.5 rounded-md border cursor-pointer font-semibold ${
                                (dev.profile ?? 'a2dp') === 'a2dp'
                                  ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-[#00E5FF]'
                                  : 'bg-white/5 border-white/10 text-[#C4BAEB]'
                              }`}
                            >
                              Estéreo HD (A2DP)
                            </button>
                            <button
                              type="button"
                              onClick={() => onSetProfile(dev.mac, 'hfp')}
                              className={`px-2 py-0.5 rounded-md border cursor-pointer font-semibold ${
                                dev.profile === 'hfp'
                                  ? 'bg-[#B84DFF]/25 border-[#B84DFF] text-white'
                                  : 'bg-white/5 border-white/10 text-[#C4BAEB]'
                              }`}
                            >
                              Manos libres + Mic (HFP)
                            </button>
                          </div>
                        )}

                        {/* Trust, Disconnect, Forget */}
                        <div className="flex flex-wrap items-center gap-2">
                          <button
                            type="button"
                            onClick={() => onToggleTrust(dev.mac)}
                            className={`h-[26px] px-2.5 rounded-full border text-[11px] font-semibold flex items-center gap-1 cursor-pointer ${
                              dev.trusted
                                ? 'bg-[#22E58B]/15 border-[#22E58B]/70 text-[#22E58B]'
                                : 'bg-[#221440]/70 border-[#66439E] text-[#C4BAEB]'
                            }`}
                          >
                            <ShieldCheck className="w-3 h-3" />
                            <span>{dev.trusted ? 'Confiable (auto)' : 'Confiar'}</span>
                          </button>
                          {isConn && (
                            <button
                              type="button"
                              onClick={() => onDisconnectDevice(dev.mac)}
                              className="h-[26px] px-3 rounded-full bg-[#221440]/70 hover:bg-[#3B2575] border border-[#8C52FF] text-[#F6F2FF] text-[11px] cursor-pointer"
                            >
                              Desconectar
                            </button>
                          )}
                          <button
                            type="button"
                            onClick={() => {
                              setExpandedMac(null);
                              onForgetDevice(dev.mac);
                            }}
                            className="h-[26px] px-3 rounded-full bg-[#FF315A]/15 hover:bg-[#FF315A]/30 border border-[#FF315A]/60 text-[#FF8CA6] text-[11px] cursor-pointer"
                          >
                            Olvidar
                          </button>
                        </div>
                      </div>
                    )}
                  </div>
                );
              })
            )}
          </div>
        </div>

        {/* Available Devices */}
        <div
          className="h-[188px] rounded-[22px] border-[1.3px] border-[#00E5FF] p-3 flex flex-col shrink-0"
          style={{ background: 'linear-gradient(180deg, rgba(27,18,77,0.52) 0%, rgba(11,7,36,0.52) 100%)' }}
        >
          <div className="flex items-center gap-2 mb-2 shrink-0">
            <Radio className="w-4 h-4 text-[#00E5FF]" />
            <h3 className="text-[14px] font-semibold text-[#F4F0FF] whitespace-nowrap">Disponibles</h3>
            <input
              type="text"
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              placeholder="Filtrar…"
              className="flex-1 min-w-0 h-6 px-2.5 rounded-lg bg-[#0E0722]/75 border border-white/15 focus:border-[#00E5FF] text-white text-[11px] outline-none"
            />
            <button
              type="button"
              disabled={!powered}
              onClick={triggerScan}
              className="flex items-center gap-1 text-[12px] text-[#00E5FF] hover:underline cursor-pointer disabled:opacity-45 whitespace-nowrap"
            >
              <RefreshCw className={`w-3.5 h-3.5 ${scanning ? 'animate-spin' : ''}`} />
              <span>Actualizar</span>
            </button>
          </div>

          <div className="flex-1 overflow-y-auto space-y-1.5 pr-1 min-h-0">
            {!powered || available.length === 0 ? (
              <div className="h-full flex items-center justify-center text-[12.5px] text-[#B4AADF]">
                {powered ? 'Sin coincidencias cerca' : 'Activa el Bluetooth para buscar'}
              </div>
            ) : (
              available.map((dev) => (
                <div
                  key={dev.mac}
                  className="h-[46px] px-3 rounded-[13px] bg-[#181038]/60 border border-[#66439E] flex items-center gap-2.5"
                >
                  <DeviceKindIcon kind={dev.kind} />
                  <div className="flex-1 min-w-0">
                    <div className="text-[13px] font-semibold text-[#F4F0FF] truncate">{dev.name}</div>
                    <div className="font-mono-tabular text-[10.5px] text-[#B4AADF]">
                      {dev.rssi ? `${dev.rssi} dBm` : 'Disponible'}
                      {dev.codec ? ` · ${dev.codec}` : ''}
                    </div>
                  </div>
                  <button
                    type="button"
                    onClick={() => onConnectDevice(dev.mac)}
                    className="h-[28px] px-3.5 rounded-full bg-[#7D3CFF] hover:bg-[#9E5CFF] border border-[#00E5FF] text-[#F6F2FF] text-[12px] font-bold cursor-pointer whitespace-nowrap"
                  >
                    Conectar
                  </button>
                </div>
              ))
            )}
          </div>
        </div>
      </div>
    </div>
  );
};
