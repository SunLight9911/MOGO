import {
  PANTRY_CATEGORIES,
  parsePantryCategory,
} from "../src/pantry/pantry-category";

describe("pantry category", () => {
  it("accepts the four contract labels", () => {
    for (const category of PANTRY_CATEGORIES) {
      expect(parsePantryCategory(category)).toBe(category);
    }
  });

  it("rejects an unknown category instead of remapping it", () => {
    expect(() => parsePantryCategory("Бусад")).toThrow(
      /Unknown pantry category "Бусад"/,
    );
    expect(() => parsePantryCategory("Үр тариа ")).toThrow(
      /Unknown pantry category/,
    );
  });
});