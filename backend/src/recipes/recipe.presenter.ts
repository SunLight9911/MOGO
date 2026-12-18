import { derivedMinutes } from "./recipe-minutes";

type IngredientRow = {
  name: string;
  label: string;
  note: string;
  amount: { toString(): string };
  unit: string;
};

type StepRow = {
  title: string;
  body: string;
  timeLabel: string;
  timerSeconds: number | null;
  tip: string | null;
};

export type RecipeRecord = {
  id: string;
  source: string;
  sourceTitle: string | null;
  sourceUrl: string | null;
  sourceAuthor: string | null;
  sourceLicense: string | null;
  sourceLicenseUrl: string | null;
  sourceModified: boolean | null;
  title: string;
  blurb: string;
  cuisine: string;
  meal: string;
  level: string;
  kcal: number;
  rating: { toString(): string } | null;
  image: string | null;
  portions: string;
  baseServings: number;
  ingredients: IngredientRow[];
  steps: StepRow[];
  tags: Array<{ tag: string }>;
};

export type RecipeBody = {
  id: string;
  source:
    | string
    | {
        title: string;
        url: string | null;
        author: string | null;
        license: string;
        licenseUrl: string | null;
        modified: boolean;
      };
  title: string;
  blurb: string;
  cuisine: string;
  meal: string;
  minutes: number;
  level: string;
  kcal: number;
  rating: number | null;
  image: string | null;
  portions: string;
  baseServings: number;
  ingredients: Array<{
    name: string;
    label: string;
    note: string;
    amount: number;
    unit: string;
  }>;
  steps: Array<{
    title: string;
    body: string;
    timeLabel: string;
    timerSeconds: number | null;
    tip: string | null;
  }>;
  tags: string[];
  favorite: boolean;
};

export function presentRecipe(
  recipe: RecipeRecord,
  favorite: boolean,
): RecipeBody {
  const source =
    recipe.sourceTitle === null
      ? recipe.source
      : {
          title: recipe.sourceTitle,
          url: recipe.sourceUrl,
          author: recipe.sourceAuthor,
          license: recipe.sourceLicense ?? "",
          licenseUrl: recipe.sourceLicenseUrl,
          modified: recipe.sourceModified ?? false,
        };
  return {
    id: recipe.id,
    source,
    title: recipe.title,
    blurb: recipe.blurb,
    cuisine: recipe.cuisine,
    meal: recipe.meal,
    minutes: derivedMinutes(recipe.steps.map((step) => step.timerSeconds)),
    level: recipe.level,
    kcal: recipe.kcal,
    rating: recipe.rating === null ? null : Number(recipe.rating.toString()),
    image: recipe.image,
    portions: recipe.portions,
    baseServings: recipe.baseServings,
    ingredients: recipe.ingredients.map((ingredient) => ({
      name: ingredient.name,
      label: ingredient.label,
      note: ingredient.note,
      amount: Number(ingredient.amount.toString()),
      unit: ingredient.unit,
    })),
    steps: recipe.steps.map((step) => ({
      title: step.title,
      body: step.body,
      timeLabel: step.timeLabel,
      timerSeconds: step.timerSeconds,
      tip: step.tip,
    })),
    tags: recipe.tags.map((tag) => tag.tag),
    favorite,
  };
}
