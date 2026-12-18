import { apiException } from "./api-error";

export function parseIsoDate(value: string, field: string): Date {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    throw apiException(400, "validation_error", "Request validation failed.", [
      { field, message: "Must be a YYYY-MM-DD date." },
    ]);
  }
  const [year, month, day] = value.split("-").map(Number);
  const date = new Date(Date.UTC(year!, month! - 1, day));
  if (
    date.getUTCFullYear() !== year ||
    date.getUTCMonth() !== month! - 1 ||
    date.getUTCDate() !== day
  ) {
    throw apiException(400, "validation_error", "Request validation failed.", [
      { field, message: "Must be a real calendar date." },
    ]);
  }
  return date;
}

export function formatIsoDate(date: Date): string {
  return date.toISOString().slice(0, 10);
}

export function addUtcDays(date: Date, days: number): Date {
  const next = new Date(date.getTime());
  next.setUTCDate(next.getUTCDate() + days);
  return next;
}

export function parseWeekStart(value: string): Date {
  const date = parseIsoDate(value, "weekStart");
  if (date.getUTCDay() !== 1) {
    throw apiException(400, "validation_error", "Request validation failed.", [
      { field: "weekStart", message: "Must be a Monday." },
    ]);
  }
  return date;
}

export function weekDates(weekStart: Date): string[] {
  return Array.from({ length: 7 }, (_, index) =>
    formatIsoDate(addUtcDays(weekStart, index)),
  );
}

export function assertUuid(value: string, field: string): void {
  if (
    !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(
      value,
    )
  ) {
    throw apiException(400, "validation_error", "Request validation failed.", [
      { field, message: "Must be a UUID." },
    ]);
  }
}
