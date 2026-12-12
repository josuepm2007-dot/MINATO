import React, { useMemo, useState } from 'react';
import {
  Activity,
  ArrowDown,
  ArrowUp,
  Check,
  Copy,
  Eye,
  EyeOff,
  KeyRound,
  Lock,
  Pencil,
  Plane,
  Plus,
  QrCode,
  Radio,
  RefreshCw,
  Settings,
  ShieldCheck,
  Trash2,
  WifiOff,
} from 'lucide-react';
import { DnsPresetId, WifiFilterMode, WifiNetwork } from '../../types/minato';

interface WifiTabProps {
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
  onDisconnect: () => void;
  onRescan: () => void;
}

function bandLabel(freq: number): string {
  if (freq >= 5900) return '6 GHz';
  if (freq >= 4900) return '5 GHz';
  return '2.4 GHz';
}

function speedLabel(kbps: number): string {
  if (kbps < 1024) return `${Math.round(kbps)} KB/s`;
  return `${(kbps / 1024).toFixed(1)} MB/s`;
}

function signalLevel4(pct: number): number {
  if (pct >= 75) return 4;
  if (pct >= 50) return 3;
  if (pct >= 25) return 2;
  return pct > 0 ? 1 : 0;
}

/** Deterministic compact QR-style visual matrix for WIFI:T:WPA;S:...;P:...;; */
function buildQrMatrix(payload: string): boolean[][] {
  const size = 21;
  const grid: boolean[][] = Array.from({ length: size }, () => Array(size).fill(false));

  const drawFinder = (ox: number, oy: number) => {
    for (let y = 0; y < 7; y++) {
      for (let x = 0; x < 7; x++) {
        const border = x === 0 || x === 6 || y === 0 || y === 6;
        const inner = x >= 2 && x <= 4 && y >= 2 && y <= 4;
        grid[oy + y][ox + x] = border || inner;
      }
    }
  };

  drawFinder(0, 0);
  drawFinder(size - 7, 0);
  drawFinder(0, size - 7);

  let hash = 2166136261;
  for (let i = 0; i < payload.length; i++) {
    hash ^= payload.charCodeAt(i);
    hash = Math.imul(hash, 16777619);
  }

  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const inFinder =
        (x < 8 && y < 8) || (x >= size - 8 && y < 8) || (x < 8 && y >= size - 8);
      if (inFinder) continue;
      if (x === 6 || y === 6) {
        grid[y][x] = (x + y) % 2 === 0;
        continue;
      }
      hash ^= (x * 31 + y * 17 + 7) & 0xff;
      hash = Math.imul(hash, 16777619);
      grid[y][x] = ((hash >>> 3) & 1) === 1;
    }
  }
  return grid;
}

const WifiArcs: React.FC<{ level: number; color: string; size?: number }> = ({ level, color, size = 26 }) => (
  <svg width={size} height={size} viewBox="0 0 28 28">
    {[1, 2, 3].map((i) => (
      <path
        key={i}
        d={
          i === 1
            ? 'M 9.6 19.6 A 6.2 6.2 0 0 1 18.4 19.6'
            : i === 2
            ? 'M 6.2 16.2 A 11 11 0 0 1 21.8 16.2'
            : 'M 2.8 12.8 A 15.8 15.8 0 0 1 25.2 12.8'
        }
        fill="none"
        stroke={color}
        strokeWidth="2.4"
        strokeLinecap="round"
        opacity={i <= level ? 1 : 0.25}
      />
    ))}
    <circle cx="14" cy="23.5" r="2.2" fill={color} />
  </svg>
);

const SignalBars: React.FC<{ level: number; color?: string }> = ({ level, color = '#00E5FF' }) => (
  <div className="flex items-end gap-[2px] h-4">
    {[0, 1, 2, 3].map((i) => (
      <span
        key={i}
        style={{ height: `${5 + i * 3}px`, backgroundColor: color, opacity: i < level ? 1 : 0.25 }}
        className="w-[3px] rounded-xs"
      />
    ))}
  </div>
);

export const WifiTab: React.FC<WifiTabProps> = ({
  wifiOn,
  airplaneOn,
  networks,
  autoConnect,
  downKbps,
  upKbps,
  dnsPreset,
  hotspotOn,
  pingMs,
  onToggleWifi,
  onToggleAirplane,
  onToggleAutoConnect,
  onConnectNetwork,
  onConnectHiddenNetwork,
  onSaveWifiPassword,
  onForgetNetwork,
  onSetDnsPreset,
  onToggleHotspot,
  onRunPingTest,
  onDisconnect,
  onRescan,
}) => {
  const [scanning, setScanning] = useState(false);
  const [rightView, setRightView] = useState<'networks' | 'vault'>('networks');
  const [filterMode, setFilterMode] = useState<WifiFilterMode>('all');
  const [pwdSsid, setPwdSsid] = useState<string | null>(null);
  const [pwdValue, setPwdValue] = useState('');
  const [showPwd, setShowPwd] = useState(false);

  const [hiddenOpen, setHiddenOpen] = useState(false);
  const [hiddenSsid, setHiddenSsid] = useState('');
  const [hiddenPwd, setHiddenPwd] = useState('');
  const [hiddenBand, setHiddenBand] = useState<'5g' | '24g'>('5g');

  const [vaultSsid, setVaultSsid] = useState<string>(() => networks[0]?.ssid ?? '');
  const [revealVaultPwd, setRevealVaultPwd] = useState(false);
  const [copiedPwd, setCopiedPwd] = useState(false);
  const [editingVaultPwd, setEditingVaultPwd] = useState(false);
  const [manualPwdDraft, setManualPwdDraft] = useState('');

  const [statusMsg, setStatusMsg] = useState<{ text: string; kind: 'info' | 'ok' | 'error' } | null>(null);

  const effectiveOn = wifiOn && !airplaneOn;
  const activeNet = effectiveOn ? networks.find((n) => n.inuse) ?? null : null;
  const isConnected = !!activeNet;
  const savedNetworks = useMemo(() => networks.filter((n) => n.saved || n.inuse), [networks]);

  const inspectedNet =
    savedNetworks.find((n) => n.ssid === vaultSsid) ?? activeNet ?? savedNetworks[0] ?? networks[0];

  const qrMatrix = useMemo(() => {
    const ssid = inspectedNet?.ssid ?? 'MINATO-5G-Studio';
    const pwd = inspectedNet?.password ?? '';
    return buildQrMatrix(`WIFI:T:WPA;S:${ssid};P:${pwd};;`);
  }, [inspectedNet?.ssid, inspectedNet?.password]);

  const filteredNetworks = useMemo(() => {
    return networks.filter((net) => {
      if (filterMode === '5g') return net.freq >= 4900;
      if (filterMode === '24g') return net.freq < 4900;
      if (filterMode === 'saved') return net.saved || net.inuse;
      return true;
    });
  }, [networks, filterMode]);

  const stateText = airplaneOn
    ? 'Modo avión'
    : !effectiveOn
    ? 'Apagado'
    : isConnected
    ? 'Conectado'
    : 'Desconectado';

  const stateColor = airplaneOn
    ? '#B84DFF'
    : !effectiveOn
    ? '#8A82A8'
    : isConnected
    ? '#00E5FF'
    : '#D6CCFF';

  const dbmShown = activeNet ? Math.round(activeNet.signal / 2 - 100) : 0;

  const triggerScan = () => {
    if (!effectiveOn || scanning) return;
    setScanning(true);
    onRescan();
    setTimeout(() => setScanning(false), 850);
  };

  const handleSelectNet = (net: WifiNetwork) => {
    if (!effectiveOn || net.inuse) return;
    if (net.secured && !net.saved) {
      setStatusMsg(null);
      setPwdValue('');
      setShowPwd(false);
      setPwdSsid(net.ssid);
      return;
    }
    onConnectNetwork(net.ssid);
    setVaultSsid(net.ssid);
    setStatusMsg({ text: `Conectado a ${net.ssid}`, kind: 'ok' });
  };

  const submitPwd = () => {
    if (!pwdSsid || !pwdValue) return;
    const ok = onConnectNetwork(pwdSsid, pwdValue);
    if (ok) {
      setStatusMsg({ text: `Conectado a ${pwdSsid}`, kind: 'ok' });
      setVaultSsid(pwdSsid);
      setPwdSsid(null);
    } else {
      setStatusMsg({ text: 'Contraseña incorrecta (mínimo 4 caracteres)', kind: 'error' });
    }
  };

  const submitHidden = () => {
    if (!hiddenSsid.trim()) return;
    const ok = onConnectHiddenNetwork(hiddenSsid, hiddenPwd, hiddenBand);
    if (ok) {
      setVaultSsid(hiddenSsid.trim());
      setHiddenOpen(false);
      setHiddenSsid('');
      setHiddenPwd('');
      setStatusMsg({ text: `Conectado a red oculta`, kind: 'ok' });
    } else {
      setStatusMsg({ text: 'La clave debe tener al menos 4 caracteres', kind: 'error' });
    }
  };

  const openVaultFor = (ssid: string) => {
    setVaultSsid(ssid);
    setRevealVaultPwd(false);
    setEditingVaultPwd(false);
    setRightView('vault');
  };

  const handleCopyPassword = async (pwd: string) => {
    try {
      await navigator.clipboard.writeText(pwd);
      setCopiedPwd(true);
      window.setTimeout(() => setCopiedPwd(false), 1800);
    } catch {
      setCopiedPwd(true);
      window.setTimeout(() => setCopiedPwd(false), 1800);
    }
  };

  return (
    <div className="relative w-full h-full rounded-[16px] overflow-y-auto md:overflow-hidden border-[1.5px] border-[#00E5FF] bg-[#0B0617] p-3 flex flex-col md:flex-row gap-3">
      <img
        src="/assets/wifi.png"
        alt=""
        className="absolute inset-0 w-full h-full object-cover object-top"
      />
      <div
        className="absolute inset-0"
        style={{
          background:
            'linear-gradient(180deg, rgba(17,10,33,0.18) 0%, rgba(11,6,23,0.18) 55%, rgba(11,6,23,0.34) 100%)',
        }}
      />

      {/* Left Panel: Status + Switch + Telemetry */}
      <div className="relative z-10 w-full md:w-[30%] rounded-[16px] bg-[#120A26]/65 backdrop-blur-md border-[1.5px] border-[#00E5FF] p-3 flex flex-col justify-between gap-2">
        {/* Wi-Fi Toggle Row */}
        <div className="h-[38px] rounded-[11px] bg-[#1D1238]/65 border border-[#00E5FF]/80 px-2.5 flex items-center justify-between shrink-0">
          <span className="text-[12px] font-bold text-white">Interruptor Wi-Fi</span>
          <button
            type="button"
            onClick={onToggleWifi}
            className={`relative w-[46px] h-[24px] rounded-full border transition-colors cursor-pointer ${
              effectiveOn ? 'bg-[#00E5FF] border-white' : 'bg-[#2E204A]/70 border-[#6E4BFF]'
            }`}
          >
            <span
              className={`absolute top-[2px] w-[18px] h-[18px] rounded-full bg-white transition-all ${
                effectiveOn ? 'left-[24px]' : 'left-[2px]'
              }`}
            />
          </button>
        </div>

        {/* Center Circle */}
        <div className="flex flex-col items-center my-0.5">
          <div
            style={{ borderColor: stateColor }}
            className="w-[66px] h-[66px] rounded-full bg-[#00E5FF]/15 border-[2.5px] flex items-center justify-center shadow-[0_0_24px_rgba(0,229,255,0.2)]"
          >
            <WifiArcs level={isConnected ? 3 : 0} color={stateColor} size={36} />
          </div>
          <div className="text-[16px] font-bold text-white mt-1">Wi-Fi</div>
          <div className="flex items-center gap-1.5">
            <span
              className={`w-2 h-2 rounded-full ${
                airplaneOn
                  ? 'bg-[#B84DFF]'
                  : !effectiveOn
                  ? 'bg-[#8A82A8]'
                  : isConnected
                  ? 'bg-[#2EE66B]'
                  : 'bg-[#FF6B8A]'
              }`}
            />
            <span className="text-[11.5px]" style={{ color: isConnected ? '#2EE66B' : stateColor }}>
              {stateText}
            </span>
          </div>
        </div>

        {/* Connected Network Row */}
        {isConnected && activeNet && (
          <div className="flex items-center gap-1.5 px-1">
            <WifiArcs level={3} color="#00E5FF" size={16} />
            <span className="flex-1 text-[12.5px] font-bold text-white truncate">{activeNet.ssid}</span>
            <span className="px-1.5 py-0.5 rounded-[6px] bg-[#00E5FF]/20 border border-[#00E5FF] text-[#00E5FF] font-mono-tabular text-[9.5px] font-bold shrink-0">
              {bandLabel(activeNet.freq)}
            </span>
          </div>
        )}

        {/* Quick Actions: Disconnect + Inspect Key */}
        <div className="grid grid-cols-2 gap-1.5 shrink-0">
          <button
            type="button"
            disabled={!isConnected}
            onClick={onDisconnect}
            className={`h-[30px] rounded-[9px] border border-[#B84DFF] text-white text-[11px] font-medium flex items-center justify-center gap-1 transition-opacity whitespace-nowrap ${
              isConnected
                ? 'bg-gradient-to-r from-[#3A2A8A]/70 to-[#2A1D6A]/70 hover:from-[#4A3AAA]/85 cursor-pointer'
                : 'bg-[#2A1D6A]/35 opacity-45 cursor-default'
            }`}
          >
            <WifiOff className="w-3 h-3" />
            <span>Desconectar</span>
          </button>

          <button
            type="button"
            onClick={() => openVaultFor(activeNet?.ssid ?? savedNetworks[0]?.ssid ?? networks[0]?.ssid ?? '')}
            className="h-[30px] rounded-[9px] border border-[#00E5FF]/75 bg-[#00E5FF]/15 hover:bg-[#00E5FF]/25 text-white text-[11px] font-semibold flex items-center justify-center gap-1 cursor-pointer whitespace-nowrap"
          >
            <KeyRound className="w-3 h-3 text-[#00E5FF]" />
            <span>Ver clave</span>
          </button>
        </div>

        {/* Telemetry Box */}
        <div className="rounded-[12px] bg-[#120A26]/65 border border-[#6E4BFF] p-2.5 space-y-1.5 shrink-0">
          <div className="flex items-center justify-between text-[11.5px]">
            <div className="flex items-center gap-1.5">
              <SignalBars level={activeNet ? signalLevel4(activeNet.signal) : 0} />
              <span className="text-[#D6CCFF]">Señal</span>
            </div>
            <span className="font-mono-tabular text-white font-bold">
              {isConnected ? `${dbmShown} dBm` : '—'}
            </span>
          </div>

          <div className="grid grid-cols-2 gap-2 pt-0.5">
            <div className="flex items-center gap-1.5">
              <ArrowDown className="w-3.5 h-3.5 text-[#00E5FF] shrink-0" />
              <div>
                <div className="text-[9.5px] text-[#D6CCFF] leading-none">Descarga</div>
                <div className="font-mono-tabular text-[11.5px] font-bold text-white">
                  {isConnected ? speedLabel(downKbps) : '—'}
                </div>
              </div>
            </div>
            <div className="flex items-center gap-1.5">
              <ArrowUp className="w-3.5 h-3.5 text-[#B84DFF] shrink-0" />
              <div>
                <div className="text-[9.5px] text-[#D6CCFF] leading-none">Subida</div>
                <div className="font-mono-tabular text-[11.5px] font-bold text-white">
                  {isConnected ? speedLabel(upKbps) : '—'}
                </div>
              </div>
            </div>
          </div>

          <div className="pt-1 border-t border-white/10 flex items-center justify-between gap-2">
            <div className="flex items-center gap-1.5 text-[11px] text-[#D6CCFF]">
              <Activity className="w-3.5 h-3.5 text-[#2EE66B]" />
              <span>Ping</span>
              <span className="font-mono-tabular font-bold text-white">
                {isConnected ? `${pingMs} ms` : '—'}
              </span>
            </div>
            <button
              type="button"
              disabled={!isConnected}
              onClick={onRunPingTest}
              className="px-2 py-0.5 rounded-md bg-[#2E204A] hover:bg-[#3B2A63] border border-[#00E5FF]/50 text-[10px] font-semibold text-[#00E5FF] cursor-pointer disabled:opacity-40 whitespace-nowrap"
            >
              Medir
            </button>
          </div>
        </div>
      </div>

      {/* Right Column: Network List / Passwords & QR Vault + Advanced Options */}
      <div className="relative z-10 flex-1 min-w-0 flex flex-col gap-2.5">
        <div className="relative flex-1 min-h-0 rounded-[16px] bg-[#120A26]/55 backdrop-blur-md border-[1.5px] border-[#B84DFF] p-3 flex flex-col gap-2">
          {/* Card Header with View Switch */}
          <div className="flex flex-wrap items-center justify-between gap-2 shrink-0">
            <div className="flex items-center p-0.5 rounded-xl bg-[#0D071D]/85 border border-white/10">
              <button
                type="button"
                onClick={() => setRightView('networks')}
                className={`h-7 px-2.5 rounded-lg text-[11.5px] font-semibold flex items-center gap-1.5 cursor-pointer transition-colors whitespace-nowrap ${
                  rightView === 'networks'
                    ? 'bg-[#2A1B52] text-[#00E5FF]'
                    : 'text-[#C4BAEB] hover:text-white'
                }`}
              >
                <WifiArcs level={3} color={rightView === 'networks' ? '#00E5FF' : '#C4BAEB'} size={15} />
                <span>Redes</span>
              </button>
              <button
                type="button"
                onClick={() => setRightView('vault')}
                className={`h-7 px-2.5 rounded-lg text-[11.5px] font-semibold flex items-center gap-1.5 cursor-pointer transition-colors whitespace-nowrap ${
                  rightView === 'vault'
                    ? 'bg-[#2A1B52] text-[#00E5FF]'
                    : 'text-[#C4BAEB] hover:text-white'
                }`}
              >
                <KeyRound className="w-3.5 h-3.5" />
                <span>Claves y QR</span>
              </button>
            </div>

            {statusMsg && (
              <span
                className={`text-[11px] truncate max-w-[160px] ${
                  statusMsg.kind === 'error'
                    ? 'text-[#FF6B8A]'
                    : statusMsg.kind === 'ok'
                    ? 'text-[#2EE66B]'
                    : 'text-[#D6CCFF]'
                }`}
              >
                {statusMsg.text}
              </span>
            )}

            <div className="flex items-center gap-1.5">
              <button
                type="button"
                disabled={!effectiveOn}
                onClick={() => setHiddenOpen(true)}
                className="h-[28px] px-2.5 rounded-[9px] bg-[#22163F]/75 hover:bg-[#33224F] border border-[#B84DFF]/70 text-white text-[11px] font-semibold flex items-center gap-1 cursor-pointer disabled:opacity-40 whitespace-nowrap"
              >
                <Plus className="w-3.5 h-3.5 text-[#B84DFF]" />
                <span>Oculta</span>
              </button>
              <button
                type="button"
                disabled={!effectiveOn || scanning}
                onClick={triggerScan}
                className="h-[28px] px-2.5 rounded-[9px] bg-[#2E204A]/70 hover:bg-[#3A2A6A] border border-[#00E5FF] text-white text-[11px] font-semibold flex items-center gap-1.5 cursor-pointer disabled:opacity-45 whitespace-nowrap"
              >
                <RefreshCw className={`w-3.5 h-3.5 text-[#00E5FF] ${scanning ? 'animate-spin' : ''}`} />
                <span>{scanning ? 'Buscando…' : 'Actualizar'}</span>
              </button>
            </div>
          </div>

          {rightView === 'networks' ? (
            <>
              {/* Band / Saved Filters */}
              <div className="flex items-center gap-1.5 shrink-0">
                {(
                  [
                    { id: 'all', label: 'Todas' },
                    { id: '5g', label: '5 GHz' },
                    { id: '24g', label: '2.4 GHz' },
                    { id: 'saved', label: `Guardadas (${savedNetworks.length})` },
                  ] as { id: WifiFilterMode; label: string }[]
                ).map((f) => {
                  const active = filterMode === f.id;
                  return (
                    <button
                      key={f.id}
                      type="button"
                      onClick={() => setFilterMode(f.id)}
                      className={`px-2.5 py-1 rounded-lg border text-[10.5px] font-semibold cursor-pointer transition-colors whitespace-nowrap ${
                        active
                          ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-[#00E5FF]'
                          : 'bg-[#1A1035]/60 border-white/10 text-[#C4BAEB] hover:text-white'
                      }`}
                    >
                      {f.label}
                    </button>
                  );
                })}
              </div>

              {/* Networks List */}
              <div className="flex-1 overflow-y-auto space-y-1 pr-1 min-h-0">
                {!effectiveOn ? (
                  <div className="h-full flex items-center justify-center text-[13px] text-[#D6CCFF]">
                    {airplaneOn ? 'Modo avión activado' : 'Wi-Fi apagado'}
                  </div>
                ) : filteredNetworks.length === 0 ? (
                  <div className="h-full flex items-center justify-center text-[12.5px] text-[#D6CCFF]">
                    Sin redes en este filtro
                  </div>
                ) : (
                  filteredNetworks.map((net) => {
                    const cur = net.inuse;
                    return (
                      <div
                        key={net.ssid}
                        className={`w-full h-[46px] px-2.5 rounded-[12px] flex items-center gap-2 transition-colors border ${
                          cur
                            ? 'bg-[#00E5FF]/20 border-[#00E5FF]'
                            : 'bg-transparent border-transparent border-b-white/10 hover:bg-[#22163F]/55'
                        }`}
                      >
                        <button
                          type="button"
                          onClick={() => handleSelectNet(net)}
                          className="flex-1 min-w-0 flex items-center gap-2.5 text-left cursor-pointer"
                        >
                          <WifiArcs
                            level={net.signal >= 67 ? 3 : net.signal >= 34 ? 2 : 1}
                            color={cur ? '#00E5FF' : '#DCD3FF'}
                            size={22}
                          />
                          <span className="flex-1 text-[13.5px] text-white font-medium truncate">
                            {net.ssid}
                          </span>
                          <span className="font-mono-tabular text-[10px] text-[#D6CCFF] shrink-0">
                            {net.saved ? 'Guardada · ' : ''}
                            {bandLabel(net.freq)}
                          </span>
                        </button>

                        {net.saved && (
                          <>
                            <button
                              type="button"
                              onClick={() => openVaultFor(net.ssid)}
                              title="Ver contraseña y detalles"
                              className="w-7 h-7 rounded-lg bg-white/5 hover:bg-[#00E5FF]/20 text-[#00E5FF] flex items-center justify-center cursor-pointer shrink-0"
                            >
                              <KeyRound className="w-3.5 h-3.5" />
                            </button>
                            <button
                              type="button"
                              onClick={() => onForgetNetwork(net.ssid)}
                              title="Olvidar red"
                              className="w-7 h-7 rounded-lg bg-white/5 hover:bg-[#FF315A]/25 text-[#C4BAEB] hover:text-[#FF6B8A] flex items-center justify-center cursor-pointer shrink-0"
                            >
                              <Trash2 className="w-3.5 h-3.5" />
                            </button>
                          </>
                        )}

                        {net.secured && !cur && !net.saved && <Lock className="w-3.5 h-3.5 text-[#D6CCFF] shrink-0" />}
                        {!cur ? (
                          <SignalBars level={signalLevel4(net.signal)} />
                        ) : (
                          <span className="w-[22px] h-[22px] rounded-full bg-[#00E5FF] text-[#06121F] flex items-center justify-center shrink-0">
                            <Check className="w-3.5 h-3.5" strokeWidth={3} />
                          </span>
                        )}
                      </div>
                    );
                  })
                )}
              </div>
            </>
          ) : (
            /* Passwords Vault, Network Details & QR Code View */
            <div className="flex-1 min-h-0 flex flex-col gap-2 overflow-y-auto pr-0.5">
              {/* Saved Network Chips */}
              <div className="flex flex-wrap items-center gap-1.5 shrink-0">
                {savedNetworks.map((net) => {
                  const selected = inspectedNet?.ssid === net.ssid;
                  return (
                    <button
                      key={net.ssid}
                      type="button"
                      onClick={() => {
                        setVaultSsid(net.ssid);
                        setRevealVaultPwd(false);
                        setEditingVaultPwd(false);
                      }}
                      className={`px-2.5 py-1 rounded-lg border text-[11px] font-semibold flex items-center gap-1.5 cursor-pointer whitespace-nowrap ${
                        selected
                          ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-white'
                          : 'bg-[#1D1238]/65 border-white/10 text-[#C4BAEB] hover:text-white'
                      }`}
                    >
                      {net.inuse && <span className="w-1.5 h-1.5 rounded-full bg-[#2EE66B]" />}
                      <span>{net.ssid}</span>
                    </button>
                  );
                })}
              </div>

              {inspectedNet ? (
                <div className="flex-1 min-h-0 grid grid-cols-1 md:grid-cols-12 gap-2.5">
                  {/* Left inside Vault: Saved Password & Technical Details + DNS */}
                  <div className="md:col-span-7 flex flex-col justify-between gap-2 rounded-xl bg-[#0D071D]/70 border border-[#00E5FF]/40 p-2.5">
                    {/* Password Box */}
                    <div>
                      <div className="flex items-center justify-between mb-1">
                        <span className="text-[11px] font-bold text-[#00E5FF] flex items-center gap-1">
                          <KeyRound className="w-3.5 h-3.5" />
                          <span>Contraseña guardada</span>
                        </span>
                        <button
                          type="button"
                          onClick={() => {
                            setManualPwdDraft(inspectedNet.password ?? '');
                            setEditingVaultPwd((v) => !v);
                          }}
                          className="text-[10.5px] text-[#C4BAEB] hover:text-white flex items-center gap-1 cursor-pointer"
                        >
                          <Pencil className="w-3 h-3" />
                          <span>{editingVaultPwd ? 'Cancelar' : 'Guardar / Editar'}</span>
                        </button>
                      </div>

                      {editingVaultPwd ? (
                        <div className="flex items-center gap-1.5">
                          <input
                            type="text"
                            value={manualPwdDraft}
                            onChange={(e) => setManualPwdDraft(e.target.value)}
                            placeholder="Escribe la clave manual"
                            className="flex-1 h-8 px-2.5 rounded-lg bg-[#22163F] border border-[#00E5FF]/60 text-white font-mono-tabular text-[12px] outline-none"
                          />
                          <button
                            type="button"
                            disabled={manualPwdDraft.length < 4}
                            onClick={() => {
                              onSaveWifiPassword(inspectedNet.ssid, manualPwdDraft);
                              setEditingVaultPwd(false);
                              setRevealVaultPwd(true);
                            }}
                            className="h-8 px-2.5 rounded-lg bg-[#00E5FF] text-[#080514] text-[11px] font-bold cursor-pointer disabled:opacity-45 whitespace-nowrap"
                          >
                            Guardar
                          </button>
                        </div>
                      ) : (
                        <div className="h-9 px-2.5 rounded-lg bg-[#1A1035]/85 border border-white/15 flex items-center gap-2">
                          <span className="flex-1 font-mono-tabular text-[12.5px] text-white truncate">
                            {inspectedNet.password
                              ? revealVaultPwd
                                ? inspectedNet.password
                                : '•'.repeat(Math.min(16, Math.max(8, inspectedNet.password.length)))
                              : 'Sin clave guardada (puedes añadirla manualmente)'}
                          </span>
                          {inspectedNet.password && (
                            <>
                              <button
                                type="button"
                                onClick={() => setRevealVaultPwd((v) => !v)}
                                title={revealVaultPwd ? 'Ocultar' : 'Ver contraseña'}
                                className="p-1 text-[#00E5FF] hover:text-white cursor-pointer"
                              >
                                {revealVaultPwd ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                              </button>
                              <button
                                type="button"
                                onClick={() => handleCopyPassword(inspectedNet.password!)}
                                title="Copiar contraseña"
                                className="px-2 py-0.5 rounded-md bg-white/10 hover:bg-white/20 text-[10.5px] font-semibold text-white flex items-center gap-1 cursor-pointer whitespace-nowrap"
                              >
                                {copiedPwd ? (
                                  <>
                                    <Check className="w-3 h-3 text-[#2EE66B]" />
                                    <span>Copiada</span>
                                  </>
                                ) : (
                                  <>
                                    <Copy className="w-3 h-3" />
                                    <span>Copiar</span>
                                  </>
                                )}
                              </button>
                            </>
                          )}
                        </div>
                      )}
                    </div>

                    {/* IP / Gateway / DNS */}
                    <div className="grid grid-cols-2 gap-1.5 text-[11px]">
                      <div className="px-2 py-1.5 rounded-lg bg-white/5">
                        <div className="text-[9.5px] text-[#A79DD1]">IP Local</div>
                        <div className="font-mono-tabular font-semibold text-white">
                          {inspectedNet.ip ?? '192.168.1.42'}
                        </div>
                      </div>
                      <div className="px-2 py-1.5 rounded-lg bg-white/5">
                        <div className="text-[9.5px] text-[#A79DD1]">Puerta de enlace</div>
                        <div className="font-mono-tabular font-semibold text-white">
                          {inspectedNet.gateway ?? '192.168.1.1'}
                        </div>
                      </div>
                    </div>

                    {/* DNS Preset & Forget */}
                    <div className="flex items-center justify-between gap-2 pt-1 border-t border-white/10">
                      <div className="flex items-center gap-1">
                        <ShieldCheck className="w-3.5 h-3.5 text-[#B84DFF] shrink-0" />
                        <span className="text-[10.5px] text-[#D6CCFF] mr-1">DNS:</span>
                        {(
                          [
                            { id: 'auto', label: 'Auto' },
                            { id: 'cloudflare', label: '1.1.1.1' },
                            { id: 'google', label: '8.8.8.8' },
                          ] as { id: DnsPresetId; label: string }[]
                        ).map((d) => (
                          <button
                            key={d.id}
                            type="button"
                            onClick={() => onSetDnsPreset(d.id)}
                            className={`px-2 py-0.5 rounded-md font-mono-tabular text-[10px] font-semibold border cursor-pointer whitespace-nowrap ${
                              dnsPreset === d.id
                                ? 'bg-[#6A3BFF] border-[#00E5FF] text-white'
                                : 'bg-white/5 border-white/10 text-[#C4BAEB] hover:text-white'
                            }`}
                          >
                            {d.label}
                          </button>
                        ))}
                      </div>

                      <button
                        type="button"
                        onClick={() => {
                          onForgetNetwork(inspectedNet.ssid);
                          setRightView('networks');
                        }}
                        className="px-2 py-1 rounded-lg bg-[#FF315A]/15 hover:bg-[#FF315A]/30 border border-[#FF315A]/50 text-[#FF8CA6] text-[10.5px] font-semibold flex items-center gap-1 cursor-pointer whitespace-nowrap"
                      >
                        <Trash2 className="w-3 h-3" />
                        <span>Olvidar</span>
                      </button>
                    </div>
                  </div>

                  {/* Right inside Vault: QR Share Card */}
                  <div className="md:col-span-5 rounded-xl bg-[#0D071D]/70 border border-[#B84DFF]/50 p-2.5 flex flex-col items-center justify-center gap-1.5 text-center">
                    <div className="text-[11px] font-bold text-white flex items-center gap-1.5">
                      <QrCode className="w-3.5 h-3.5 text-[#00E5FF]" />
                      <span>Compartir Wi-Fi (QR)</span>
                    </div>
                    <div className="p-2 rounded-xl bg-white shadow-[0_0_20px_rgba(0,229,255,0.2)]">
                      <svg width="96" height="96" viewBox="0 0 21 21" shapeRendering="crispEdges">
                        {qrMatrix.map((row, y) =>
                          row.map((on, x) =>
                            on ? <rect key={`${x}-${y}`} x={x} y={y} width="1" height="1" fill="#0B0617" /> : null
                          )
                        )}
                      </svg>
                    </div>
                    <div className="text-[10.5px] font-semibold text-[#00E5FF] truncate max-w-full">
                      {inspectedNet.ssid}
                    </div>
                    <div className="text-[9.5px] text-[#A79DD1]">
                      Escanea con tu celular para conectar
                    </div>
                  </div>
                </div>
              ) : (
                <div className="flex-1 flex items-center justify-center text-[12.5px] text-[#D6CCFF]">
                  No hay redes guardadas todavía
                </div>
              )}
            </div>
          )}

          {/* Password Prompt Overlay */}
          {pwdSsid && (
            <div className="absolute inset-1.5 z-20 rounded-[14px] bg-[#120A24]/95 border-[1.5px] border-[#00E5FF] flex items-center justify-center p-5">
              <div className="w-full max-w-[340px] space-y-3">
                <div className="text-[15px] font-bold text-white text-center truncate">
                  Contraseña de “{pwdSsid}”
                </div>
                <div className="flex items-center gap-2">
                  <input
                    type={showPwd ? 'text' : 'password'}
                    autoFocus
                    value={pwdValue}
                    onChange={(e) => setPwdValue(e.target.value)}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter') submitPwd();
                      if (e.key === 'Escape') setPwdSsid(null);
                    }}
                    placeholder="Escribe la contraseña"
                    className="flex-1 h-[38px] px-3 rounded-[10px] bg-[#22163F]/65 border border-[#6E4BFF] focus:border-[#00E5FF] text-white text-[13px] placeholder-[#D6CCFF]/70 outline-none"
                  />
                  <button
                    type="button"
                    onClick={() => setShowPwd((v) => !v)}
                    className="text-[12px] text-[#00E5FF] hover:underline cursor-pointer"
                  >
                    {showPwd ? 'Ocultar' : 'Mostrar'}
                  </button>
                </div>
                <div className="flex items-center justify-center gap-2.5 pt-1">
                  <button
                    type="button"
                    onClick={() => setPwdSsid(null)}
                    className="w-[110px] h-[32px] rounded-[10px] bg-[#2E204A]/70 hover:bg-[#3A2A6A] border border-[#6E4BFF] text-white text-[13px] cursor-pointer"
                  >
                    Cancelar
                  </button>
                  <button
                    type="button"
                    disabled={!pwdValue}
                    onClick={submitPwd}
                    className="w-[110px] h-[32px] rounded-[10px] bg-[#6A3BFF] hover:bg-[#7A4BFF] border border-[#00E5FF] text-white text-[13px] font-bold disabled:opacity-50 cursor-pointer"
                  >
                    Conectar
                  </button>
                </div>
              </div>
            </div>
          )}

          {/* Hidden Network Overlay */}
          {hiddenOpen && (
            <div className="absolute inset-1.5 z-20 rounded-[14px] bg-[#120A24]/95 border-[1.5px] border-[#B84DFF] flex items-center justify-center p-4">
              <div className="w-full max-w-[350px] space-y-2.5">
                <div className="text-[14px] font-bold text-white text-center">
                  Conectar a red oculta
                </div>
                <input
                  type="text"
                  autoFocus
                  value={hiddenSsid}
                  onChange={(e) => setHiddenSsid(e.target.value)}
                  placeholder="Nombre de la red (SSID)"
                  className="w-full h-9 px-3 rounded-[10px] bg-[#22163F]/65 border border-[#6E4BFF] focus:border-[#00E5FF] text-white text-[12.5px] outline-none"
                />
                <input
                  type="text"
                  value={hiddenPwd}
                  onChange={(e) => setHiddenPwd(e.target.value)}
                  placeholder="Contraseña (se guardará para verla luego)"
                  className="w-full h-9 px-3 rounded-[10px] bg-[#22163F]/65 border border-[#6E4BFF] focus:border-[#00E5FF] text-white text-[12.5px] outline-none"
                />
                <div className="flex items-center justify-center gap-2">
                  {(['5g', '24g'] as const).map((b) => (
                    <button
                      key={b}
                      type="button"
                      onClick={() => setHiddenBand(b)}
                      className={`px-3 py-1 rounded-lg border text-[11px] font-semibold cursor-pointer ${
                        hiddenBand === b
                          ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-[#00E5FF]'
                          : 'bg-white/5 border-white/10 text-[#C4BAEB]'
                      }`}
                    >
                      {b === '5g' ? 'Banda 5 GHz' : 'Banda 2.4 GHz'}
                    </button>
                  ))}
                </div>
                <div className="flex items-center justify-center gap-2.5 pt-1">
                  <button
                    type="button"
                    onClick={() => setHiddenOpen(false)}
                    className="w-[110px] h-[32px] rounded-[10px] bg-[#2E204A]/70 hover:bg-[#3A2A6A] border border-[#6E4BFF] text-white text-[12.5px] cursor-pointer"
                  >
                    Cancelar
                  </button>
                  <button
                    type="button"
                    disabled={!hiddenSsid.trim()}
                    onClick={submitHidden}
                    className="w-[110px] h-[32px] rounded-[10px] bg-[#6A3BFF] hover:bg-[#7A4BFF] border border-[#00E5FF] text-white text-[12.5px] font-bold disabled:opacity-50 cursor-pointer"
                  >
                    Conectar
                  </button>
                </div>
              </div>
            </div>
          )}
        </div>

        {/* Bottom Card: Advanced Options (Airplane + AutoConnect + Hotspot) */}
        <div className="md:h-[82px] rounded-[16px] bg-[#120A26]/55 backdrop-blur-md border-[1.5px] border-[#00E5FF] px-3 py-2 flex flex-col justify-between shrink-0">
          <div className="flex items-center gap-1.5 text-[12px] font-bold text-white">
            <Settings className="w-3.5 h-3.5 text-[#00E5FF]" />
            <span>Opciones Avanzadas</span>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
            {/* Airplane */}
            <div className="flex items-center gap-2 min-w-0">
              <Plane className="w-4 h-4 text-[#B84DFF] shrink-0" />
              <div className="flex-1 min-w-0">
                <div className="text-[11.5px] font-bold text-white leading-tight truncate">Modo Avión</div>
                <div className="text-[9.5px] text-[#D6CCFF] truncate">Cortar radios</div>
              </div>
              <button
                type="button"
                onClick={onToggleAirplane}
                className={`relative w-[38px] h-[20px] rounded-full border transition-colors cursor-pointer shrink-0 ${
                  airplaneOn ? 'bg-[#B84DFF] border-white' : 'bg-[#2E204A]/65 border-[#6E4BFF]'
                }`}
              >
                <span
                  className={`absolute top-[1.5px] w-[15px] h-[15px] rounded-full bg-white transition-all ${
                    airplaneOn ? 'left-[19px]' : 'left-[2px]'
                  }`}
                />
              </button>
            </div>

            {/* Auto Connect */}
            <div className="flex items-center gap-2 min-w-0">
              <RefreshCw className="w-4 h-4 text-[#00E5FF] shrink-0" />
              <div className="flex-1 min-w-0">
                <div className="text-[11.5px] font-bold text-white leading-tight truncate">
                  Autoconexión
                </div>
                <div className="text-[9.5px] text-[#D6CCFF] truncate">
                  {isConnected ? 'Activa en esta red' : 'Sin red activa'}
                </div>
              </div>
              <button
                type="button"
                disabled={!isConnected}
                onClick={onToggleAutoConnect}
                className={`relative w-[38px] h-[20px] rounded-full border transition-colors cursor-pointer shrink-0 disabled:opacity-40 ${
                  autoConnect && isConnected
                    ? 'bg-[#00E5FF] border-white'
                    : 'bg-[#2E204A]/65 border-[#6E4BFF]'
                }`}
              >
                <span
                  className={`absolute top-[1.5px] w-[15px] h-[15px] rounded-full bg-white transition-all ${
                    autoConnect && isConnected ? 'left-[19px]' : 'left-[2px]'
                  }`}
                />
              </button>
            </div>

            {/* Hotspot */}
            <div className="flex items-center gap-2 min-w-0">
              <Radio className={`w-4 h-4 shrink-0 ${hotspotOn ? 'text-[#2EE66B]' : 'text-[#00E5FF]'}`} />
              <div className="flex-1 min-w-0">
                <div className="text-[11.5px] font-bold text-white leading-tight truncate">
                  Zona Wi-Fi
                </div>
                <div className="text-[9.5px] text-[#D6CCFF] truncate font-mono-tabular">
                  {hotspotOn ? 'MINATO · minato2026' : 'Compartir red'}
                </div>
              </div>
              <button
                type="button"
                disabled={airplaneOn}
                onClick={onToggleHotspot}
                className={`relative w-[38px] h-[20px] rounded-full border transition-colors cursor-pointer shrink-0 disabled:opacity-40 ${
                  hotspotOn ? 'bg-[#2EE66B] border-white' : 'bg-[#2E204A]/65 border-[#6E4BFF]'
                }`}
              >
                <span
                  className={`absolute top-[1.5px] w-[15px] h-[15px] rounded-full bg-white transition-all ${
                    hotspotOn ? 'left-[19px]' : 'left-[2px]'
                  }`}
                />
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
