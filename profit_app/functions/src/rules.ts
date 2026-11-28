export type Rule = {
  type: 'weekly' | 'biweekly' | 'monthly' | 'monthly_days' | 'every_n_days';
  days?: number[];
  weekday?: number;
  intervalDays?: number;
  anchor?: string;
  adjust: 'none' | 'previous_business_day' | 'next_business_day';
};

const pad = (n: number) => String(n).padStart(2, '0');
const key = (y: number, m: number, d: number) => `${y}-${pad(m)}-${pad(d)}`;
const parse = (k: string) => {
  const [y, m, d] = k.split('-').map(Number);
  return { y, m, d };
};
const daysInMonth = (y: number, m: number) => new Date(Date.UTC(y, m, 0)).getUTCDate();

export const addDays = (k: string, n: number) => {
  const { y, m, d } = parse(k);
  const t = new Date(Date.UTC(y, m - 1, d + n));
  return key(t.getUTCFullYear(), t.getUTCMonth() + 1, t.getUTCDate());
};

const isoWeekday = (k: string) => {
  const { y, m, d } = parse(k);
  const w = new Date(Date.UTC(y, m - 1, d)).getUTCDay();
  return w === 0 ? 7 : w;
};

export function adjustDate(k: string, mode: Rule['adjust'], holidays: Set<string>): string {
  if (mode === 'none') return k;
  const step = mode === 'previous_business_day' ? -1 : 1;
  let c = k;
  while (isoWeekday(c) >= 6 || holidays.has(c)) c = addDays(c, step);
  return c;
}

function nextRaw(rule: Rule, afterKey: string): string {
  switch (rule.type) {
    case 'weekly': {
      let c = addDays(afterKey, 1);
      while (isoWeekday(c) !== rule.weekday) c = addDays(c, 1);
      return c;
    }
    case 'biweekly':
    case 'every_n_days': {
      const n = rule.type === 'biweekly' ? 14 : rule.intervalDays!;
      let c = rule.anchor!;
      while (c <= afterKey) c = addDays(c, n);
      return c;
    }
    default: {
      const days = [...rule.days!].sort((a, b) => a - b);
      let { y, m } = parse(afterKey);
      for (let i = 0; i < 14; i++) {
        for (const d of days) {
          const c = key(y, m, Math.min(d, daysInMonth(y, m)));
          if (c > afterKey) return c;
        }
        m++;
        if (m > 12) {
          m = 1;
          y++;
        }
      }
      throw new Error('sin próxima fecha');
    }
  }
}

export function nextOccurrence(rule: Rule, fromKey: string, holidays = new Set<string>()): string {
  let cursor = fromKey;
  for (let i = 0; i < 400; i++) {
    const raw = nextRaw(rule, cursor);
    const adj = adjustDate(raw, rule.adjust, holidays);
    if (adj > fromKey) return adj;
    cursor = raw;
  }
  throw new Error('sin próxima fecha');
}
