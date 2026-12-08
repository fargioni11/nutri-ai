import { Prisma } from '../../generated/prisma/client';
import { dayStatus, isAvailable, type DayFacts } from './habit-status';

const D = Prisma.Decimal;
const facts = (over: Partial<DayFacts> = {}): DayFacts => ({
  entries: 0,
  fiberKnownG: new D(0),
  fiberUnknown: 0,
  waterMl: 0,
  checkins: new Set(),
  ...over,
});
const targets = { waterMl: 2000, fiberG: 25 };
const today = '2026-12-09';

describe('dayStatus', () => {
  it('future days are upcoming whatever happened', () => {
    expect(dayStatus('log_day', facts({ entries: 3 }), targets, '2026-12-10', today)).toBe(
      'upcoming',
    );
  });

  it('a past miss is neutral not_done; today is still pending', () => {
    expect(dayStatus('log_day', facts(), targets, '2026-12-08', today)).toBe('not_done');
    expect(dayStatus('log_day', facts(), targets, today, today)).toBe('pending');
    expect(dayStatus('log_day', facts({ entries: 1 }), targets, today, today)).toBe('done');
  });

  it('water compares the daily total with the target', () => {
    expect(dayStatus('water', facts({ waterMl: 2000 }), targets, today, today)).toBe('done');
    expect(dayStatus('water', facts({ waterMl: 1999 }), targets, '2026-12-08', today)).toBe(
      'not_done',
    );
    expect(dayStatus('water', facts({ waterMl: 5000 }), null, today, today)).toBe('no_data');
  });

  it('fiber with missing data is unknown, not a miss — unless known data already reaches it', () => {
    const past = '2026-12-08';
    expect(
      dayStatus('fiber', facts({ fiberKnownG: new D(10), fiberUnknown: 1 }), targets, past, today),
    ).toBe('no_data');
    expect(
      dayStatus('fiber', facts({ fiberKnownG: new D(25), fiberUnknown: 2 }), targets, past, today),
    ).toBe('done');
    expect(dayStatus('fiber', facts({ fiberKnownG: new D(10) }), targets, past, today)).toBe(
      'not_done',
    );
  });

  it('manual habits follow check-ins', () => {
    expect(
      dayStatus('vegetables', facts({ checkins: new Set(['vegetables']) }), null, today, today),
    ).toBe('done');
    expect(
      dayStatus('movement', facts({ checkins: new Set(['vegetables']) }), null, today, today),
    ).toBe('pending');
  });

  it('water and fiber need a target', () => {
    expect(isAvailable('water', null)).toBe(false);
    expect(isAvailable('fiber', { waterMl: 2000, fiberG: null })).toBe(false);
    expect(isAvailable('log_day', null)).toBe(true);
  });
});
