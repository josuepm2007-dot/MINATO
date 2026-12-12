import React, { useMemo, useState } from 'react';
import { ChevronLeft, ChevronRight } from 'lucide-react';

interface CalendarPanelProps {
  open: boolean;
}

const MONTH_NAMES = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];
const DAY_NAMES = ['Lu', 'Ma', 'Mi', 'Ju', 'Vi', 'Sá', 'Do'];

export const CalendarPanel: React.FC<CalendarPanelProps> = ({ open }) => {
  const now = new Date();
  const [month, setMonth] = useState(now.getMonth());
  const [year, setYear] = useState(now.getFullYear());

  const { firstOffset, daysInMonth } = useMemo(() => {
    const day = new Date(year, month, 1).getDay();
    return {
      firstOffset: day === 0 ? 6 : day - 1,
      daysInMonth: new Date(year, month + 1, 0).getDate(),
    };
  }, [year, month]);

  if (!open) return null;

  return (
    <div className="fixed top-[64px] right-6 z-50 w-[310px] rounded-[24px] bg-[#0A0F1A]/90 backdrop-blur-2xl border border-[#5D8FE8]/50 shadow-[0_20px_50px_rgba(0,0,0,0.7)] p-5 select-none">
      <div className="text-[14px] font-bold tracking-[2px] text-[#EAF3FF]">CALENDARIO</div>
      <div className="h-[1px] bg-[#4C75A8]/25 my-2.5" />

      <div className="rounded-[18px] bg-[#2B4263]/25 border border-[#5C91C5]/35 p-3">
        <div className="flex items-center justify-center gap-3 mb-3">
          <button
            type="button"
            onClick={() => {
              if (month === 0) {
                setMonth(11);
                setYear((y) => y - 1);
              } else {
                setMonth((m) => m - 1);
              }
            }}
            className="text-[#69C8FF] hover:text-white cursor-pointer"
          >
            <ChevronLeft className="w-4 h-4" />
          </button>
          <span className="text-[14px] font-bold text-[#EAF3FF]">
            {MONTH_NAMES[month]} {year}
          </span>
          <button
            type="button"
            onClick={() => {
              if (month === 11) {
                setMonth(0);
                setYear((y) => y + 1);
              } else {
                setMonth((m) => m + 1);
              }
            }}
            className="text-[#69C8FF] hover:text-white cursor-pointer"
          >
            <ChevronRight className="w-4 h-4" />
          </button>
        </div>

        <div className="grid grid-cols-7 text-center text-[10px] text-[#7188A8] mb-2">
          {DAY_NAMES.map((d) => (
            <div key={d}>{d}</div>
          ))}
        </div>

        <div className="grid grid-cols-7 gap-y-1 text-center text-[12px]">
          {Array.from({ length: firstOffset }).map((_, i) => (
            <div key={`empty-${i}`} className="h-7" />
          ))}
          {Array.from({ length: daysInMonth }).map((_, i) => {
            const d = i + 1;
            const isToday =
              d === now.getDate() && month === now.getMonth() && year === now.getFullYear();
            return (
              <div key={d} className="h-7 flex items-center justify-center">
                <span
                  className={`w-6 h-6 rounded-full flex items-center justify-center ${
                    isToday
                      ? 'text-[#55FF88] font-bold border border-[#55FF88]'
                      : 'text-[#EAF3FF]'
                  }`}
                >
                  {d}
                </span>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
};
