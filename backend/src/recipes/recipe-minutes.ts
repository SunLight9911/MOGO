export const QUICK_MINUTES = 20;
export const QUICK_TAG = "хурдан";

export function derivedMinutes(
  timerSeconds: Array<number | null | undefined>,
): number {
  const seconds = timerSeconds.reduce<number>(
    (total, value) => total + (value ?? 0),
    0,
  );
  return Math.round(seconds / 60);
}

export function assertQuickTag(recipe: {
  id: string;
  tags: string[];
  steps: Array<{ timerSeconds?: number | null }>;
}): void {
  if (!recipe.tags.includes(QUICK_TAG)) {
    return;
  }
  const minutes = derivedMinutes(
    recipe.steps.map((step) => step.timerSeconds),
  );
  if (minutes > QUICK_MINUTES) {
    throw new Error(
      `Recipe ${recipe.id} is tagged ${QUICK_TAG} but its derived minutes are ${minutes}, above ${QUICK_MINUTES}`,
    );
  }
}
