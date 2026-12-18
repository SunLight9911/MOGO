import { presentRecipe } from "../src/recipes/recipe.presenter";

describe("presentRecipe", () => {
  it("returns a string source when attribution columns are empty", () => {
    const body = presentRecipe(
      {
        id: "pasta",
        source: "fixture",
        sourceTitle: null,
        sourceUrl: null,
        sourceAuthor: null,
        sourceLicense: null,
        sourceLicenseUrl: null,
        sourceModified: null,
        title: "Паста",
        blurb: "Жишээ.",
        cuisine: "Итали зоог",
        meal: "Оройн хоол",
        level: "Хялбар",
        kcal: 10,
        rating: null,
        image: null,
        portions: "2",
        baseServings: 2,
        ingredients: [
          {
            name: "гурил",
            label: "Гурил",
            note: "",
            amount: { toString: () => "100" },
            unit: "г",
          },
        ],
        steps: [
          {
            title: "Холь",
            body: "Холино.",
            timeLabel: "30 сек",
            timerSeconds: 30,
            tip: null,
          },
        ],
        tags: [{ tag: "итали" }],
      },
      false,
    );
    expect(body.source).toBe("fixture");
    expect(body.minutes).toBe(1);
    expect(body.favorite).toBe(false);
    expect(body.rating).toBeNull();
  });

  it("returns the attribution object when sourceTitle is set", () => {
    const body = presentRecipe(
      {
        id: "bansh",
        source: "MOGO",
        sourceTitle: "MOGO",
        sourceUrl: null,
        sourceAuthor: null,
        sourceLicense: "MOGO-original",
        sourceLicenseUrl: null,
        sourceModified: false,
        title: "Банш",
        blurb: "Жишээ.",
        cuisine: "Монгол амт",
        meal: "Оройн хоол",
        level: "Хялбар",
        kcal: 400,
        rating: { toString: () => "4.5" },
        image: null,
        portions: "4",
        baseServings: 4,
        ingredients: [],
        steps: [],
        tags: [],
      },
      true,
    );
    expect(body.source).toEqual({
      title: "MOGO",
      url: null,
      author: null,
      license: "MOGO-original",
      licenseUrl: null,
      modified: false,
    });
    expect(body.rating).toBe(4.5);
    expect(body.favorite).toBe(true);
    expect(body.minutes).toBe(0);
  });
});
