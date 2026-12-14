import {
  QUICK_MINUTES,
  QUICK_TAG,
  assertQuickTag,
  derivedMinutes,
} from "../src/recipes/recipe-minutes";

describe("хурдан minutes", () => {
  it("rounds the sum of timerSeconds the way Dart num.round does", () => {
    expect(derivedMinutes([60, 480, 420, 240])).toBe(20);
    expect(derivedMinutes([90])).toBe(2);
    expect(derivedMinutes([30])).toBe(1);
    expect(derivedMinutes([null, undefined])).toBe(0);
  });

  it("rejects a хурдан tag when derived minutes are above 20", () => {
    expect(() =>
      assertQuickTag({
        id: "slow",
        tags: [QUICK_TAG],
        steps: [{ timerSeconds: (QUICK_MINUTES + 1) * 60 }],
      }),
    ).toThrow(/above 20/);
  });

  it("allows хурдан when derived minutes are 20 or less", () => {
    expect(() =>
      assertQuickTag({
        id: "quick",
        tags: [QUICK_TAG, "өглөө"],
        steps: [{ timerSeconds: QUICK_MINUTES * 60 }],
      }),
    ).not.toThrow();
  });
});
