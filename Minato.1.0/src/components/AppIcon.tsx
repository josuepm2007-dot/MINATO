import React from 'react';
import {
  Activity,
  Archive,
  BookOpen,
  Calculator,
  Camera,
  Code2,
  Cpu,
  Disc,
  FileText,
  FolderOpen,
  Gamepad2,
  Globe,
  HardDrive,
  Image as ImageIcon,
  Info,
  Layers,
  ListTree,
  Lock,
  Mail,
  MessageCircle,
  Monitor,
  Music,
  Package,
  PenTool,
  QrCode,
  Search,
  Settings,
  Smartphone,
  Smile,
  Terminal,
  Video,
  Wrench,
} from 'lucide-react';

interface AppIconProps {
  icon: string;
  size?: number;
}

export const AppIcon: React.FC<AppIconProps> = ({ icon, size = 26 }) => {
  const key = icon.toLowerCase();

  let IconComp = Package;
  let bg = 'from-[#2A1D52] to-[#140B2E]';
  let border = 'border-[#00E5FF]/50';
  let color = 'text-[#00E5FF]';

  if (key.includes('vscode') || key.includes('code')) {
    IconComp = Code2;
    bg = 'from-[#007ACC]/35 to-[#0D213B]';
    border = 'border-[#38BDF8]/70';
    color = 'text-[#38BDF8]';
  } else if (key.includes('terminal') || key.includes('konsole') || key.includes('xterm')) {
    IconComp = Terminal;
    bg = 'from-[#17253D] to-[#0B111E]';
    border = 'border-[#00E5FF]/70';
    color = 'text-[#00E5FF]';
  } else if (key.includes('spotify')) {
    IconComp = Music;
    bg = 'from-[#1DB954]/30 to-[#0B2214]';
    border = 'border-[#2EE66B]/70';
    color = 'text-[#2EE66B]';
  } else if (key.includes('firefox') || key.includes('web-browser')) {
    IconComp = Globe;
    bg = 'from-[#FF7139]/35 via-[#B84DFF]/25 to-[#1E103C]';
    border = 'border-[#FF9F43]/70';
    color = 'text-[#FFB84D]';
  } else if (key.includes('preferences-system') || key.includes('systemsettings') || key.includes('jockey') || key.includes('emblem-system')) {
    IconComp = Settings;
    bg = 'from-[#4C6EF5]/35 to-[#161938]';
    border = 'border-[#79AFFF]/70';
    color = 'text-[#9ED0FF]';
  } else if (key.includes('kate') || key.includes('kwrite') || key.includes('libreoffice-writer')) {
    IconComp = FileText;
    bg = 'from-[#00E5FF]/25 to-[#19163A]';
    border = 'border-[#5FB8FF]/70';
    color = 'text-[#5FB8FF]';
  } else if (key.includes('dolphin')) {
    IconComp = FolderOpen;
    bg = 'from-[#0A8CFF]/30 to-[#0F1F40]';
    border = 'border-[#00E5FF]/70';
    color = 'text-[#38BDF8]';
  } else if (key.includes('kmenuedit') || key.includes('kvantum')) {
    IconComp = ListTree;
    bg = 'from-[#B84DFF]/35 to-[#1C0F38]';
    border = 'border-[#B84DFF]/70';
    color = 'text-[#D8B4FF]';
  } else if (key.includes('calculator') || key.includes('kcalc')) {
    IconComp = Calculator;
    bg = 'from-[#39FF9C]/25 to-[#0E261E]';
    border = 'border-[#39FF9C]/70';
    color = 'text-[#39FF9C]';
  } else if (key.includes('spectacle')) {
    IconComp = Camera;
    bg = 'from-[#E94FC9]/30 to-[#250E36]';
    border = 'border-[#E94FC9]/70';
    color = 'text-[#F29CFF]';
  } else if (key.includes('gwenview') || key.includes('display-im')) {
    IconComp = ImageIcon;
    bg = 'from-[#A78BFA]/30 to-[#1D133B]';
    border = 'border-[#A78BFA]/70';
    color = 'text-[#C4B5FD]';
  } else if (key.includes('haruna') || key.includes('elisa')) {
    IconComp = Video;
    bg = 'from-[#E94FC9]/30 to-[#1A0E35]';
    border = 'border-[#E94FC9]/70';
    color = 'text-[#E94FC9]';
  } else if (key.includes('inkscape')) {
    IconComp = PenTool;
    bg = 'from-[#F4F2FF]/20 to-[#1A162D]';
    border = 'border-[#C6D2FF]/60';
    color = 'text-[#F4F2FF]';
  } else if (key.includes('ark')) {
    IconComp = Archive;
    bg = 'from-[#FFB84D]/30 to-[#2A1C0E]';
    border = 'border-[#FFB84D]/70';
    color = 'text-[#FFD166]';
  } else if (key.includes('discover') || key.includes('synaptic') || key.includes('software')) {
    IconComp = Disc;
    bg = 'from-[#00E5FF]/25 to-[#16203D]';
    border = 'border-[#00E5FF]/60';
    color = 'text-[#00E5FF]';
  } else if (key.includes('kdeconnect')) {
    IconComp = Smartphone;
    bg = 'from-[#00E5FF]/25 to-[#18173A]';
    border = 'border-[#00E5FF]/70';
    color = 'text-[#00E5FF]';
  } else if (key.includes('thunderbird')) {
    IconComp = Mail;
    bg = 'from-[#0A8CFF]/35 to-[#111C3D]';
    border = 'border-[#5FB8FF]/70';
    color = 'text-[#69C8FF]';
  } else if (key.includes('neochat')) {
    IconComp = MessageCircle;
    bg = 'from-[#39FF9C]/25 to-[#102624]';
    border = 'border-[#39FF9C]/70';
    color = 'text-[#39FF9C]';
  } else if (key.includes('steam') || key.includes('kmahjongg') || key.includes('kmines') || key.includes('kpat') || key.includes('ksudoku')) {
    IconComp = Gamepad2;
    bg = 'from-[#6D3BFF]/35 to-[#150E36]';
    border = 'border-[#B84DFF]/70';
    color = 'text-[#D8B4FF]';
  } else if (key.includes('system-monitor')) {
    IconComp = Activity;
    bg = 'from-[#00E5FF]/30 to-[#101C36]';
    border = 'border-[#00E5FF]/70';
    color = 'text-[#00E5FF]';
  } else if (key.includes('partitionmanager') || key.includes('usb-creator')) {
    IconComp = HardDrive;
    bg = 'from-[#B84DFF]/30 to-[#1D123B]';
    border = 'border-[#B84DFF]/70';
    color = 'text-[#B84DFF]';
  } else if (key.includes('okular') || key.includes('help-browser')) {
    IconComp = BookOpen;
    bg = 'from-[#5FB8FF]/30 to-[#131D3B]';
    border = 'border-[#5FB8FF]/70';
    color = 'text-[#83CFFF]';
  } else if (key.includes('kwallet')) {
    IconComp = Lock;
    bg = 'from-[#FFD166]/25 to-[#281E12]';
    border = 'border-[#FFD166]/70';
    color = 'text-[#FFD166]';
  } else if (key.includes('emoticons')) {
    IconComp = Smile;
    bg = 'from-[#FFD166]/25 to-[#271C12]';
    border = 'border-[#FFD166]/70';
    color = 'text-[#FFD166]';
  } else if (key.includes('qrca')) {
    IconComp = QrCode;
    bg = 'from-[#00E5FF]/25 to-[#131C36]';
    border = 'border-[#00E5FF]/70';
    color = 'text-[#00E5FF]';
  } else if (key.includes('remmina')) {
    IconComp = Monitor;
    bg = 'from-[#39FF9C]/25 to-[#102624]';
    border = 'border-[#39FF9C]/70';
    color = 'text-[#39FF9C]';
  } else if (key.includes('hwinfo')) {
    IconComp = Cpu;
    bg = 'from-[#5FB8FF]/30 to-[#121D3A]';
    border = 'border-[#5FB8FF]/70';
    color = 'text-[#5FB8FF]';
  } else if (key.includes('libreoffice')) {
    IconComp = Layers;
    bg = 'from-[#B84DFF]/25 to-[#1A1038]';
    border = 'border-[#B84DFF]/60';
    color = 'text-[#D6A8FF]';
  } else if (key.includes('log-viewer')) {
    IconComp = Search;
    bg = 'from-[#6D3BFF]/25 to-[#161032]';
    border = 'border-[#79AFFF]/60';
    color = 'text-[#83CFFF]';
  } else if (key.includes('plasma-welcome')) {
    IconComp = Info;
    bg = 'from-[#00E5FF]/30 to-[#141E3C]';
    border = 'border-[#00E5FF]/70';
    color = 'text-[#00E5FF]';
  } else {
    IconComp = Wrench;
  }

  return (
    <div
      style={{ width: size, height: size }}
      className={`rounded-xl bg-gradient-to-br ${bg} border ${border} flex items-center justify-center shadow-[0_2px_10px_rgba(0,0,0,0.45)] shrink-0`}
    >
      <IconComp className={color} style={{ width: size * 0.56, height: size * 0.56 }} strokeWidth={2} />
    </div>
  );
};
