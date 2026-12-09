-- Prisma applies this file in one PostgreSQL transaction. If a statement
-- fails, the enum, column changes, dedupe, and index roll back together.
-- CreateEnum
CREATE TYPE "PantryCategory" AS ENUM ('Мах, уураг', 'Ногоо, жимс', 'Сүү, өндөг', 'Үр тариа');

-- DropIndex
DROP INDEX "GroceryItem_userId_ingredientName_unit_idx";

-- Convert pantry categories in place. A label outside the four contract
-- values is kept on the row and stored as 'Үр тариа' so the cast cannot
-- abort the migration or drop the item.
ALTER TABLE "PantryItem" ALTER COLUMN "category" TYPE "PantryCategory" USING (
  CASE
    WHEN "category" IN ('Мах, уураг', 'Ногоо, жимс', 'Сүү, өндөг', 'Үр тариа')
      THEN "category"::"PantryCategory"
    ELSE 'Үр тариа'::"PantryCategory"
  END
);

-- Drop the unused callback token, then backfill expiry before NOT NULL.
ALTER TABLE "Payment" DROP COLUMN "callbackToken";

ALTER TABLE "Payment" ADD COLUMN "expiresAt" TIMESTAMP(3);

UPDATE "Payment"
SET "expiresAt" = "createdAt" + INTERVAL '15 minutes'
WHERE "expiresAt" IS NULL;

ALTER TABLE "Payment" ALTER COLUMN "expiresAt" SET NOT NULL;

-- Catalog rows may omit a rating or a licensed image. Existing values stay.
ALTER TABLE "Recipe" ALTER COLUMN "rating" DROP NOT NULL;
ALTER TABLE "Recipe" ALTER COLUMN "image" DROP NOT NULL;

-- Collapse complete grocery keys so the unique index can be created.
-- The earliest row is kept. If any duplicate is checked, the kept row is
-- checked. A null ingredientName or unit stays distinct and is not removed.
WITH ranked AS (
  SELECT
    id,
    bool_or("checked") OVER (
      PARTITION BY "userId", "ingredientName", "unit"
    ) AS any_checked,
    row_number() OVER (
      PARTITION BY "userId", "ingredientName", "unit"
      ORDER BY "createdAt" ASC, id ASC
    ) AS rn
  FROM "GroceryItem"
  WHERE "ingredientName" IS NOT NULL
    AND "unit" IS NOT NULL
),
marked AS (
  UPDATE "GroceryItem" AS item
  SET "checked" = ranked.any_checked
  FROM ranked
  WHERE item.id = ranked.id
    AND ranked.rn = 1
    AND item."checked" IS DISTINCT FROM ranked.any_checked
  RETURNING item.id
)
DELETE FROM "GroceryItem" AS item
USING ranked
WHERE item.id = ranked.id
  AND ranked.rn > 1;

-- CreateIndex
CREATE UNIQUE INDEX "GroceryItem_userId_ingredientName_unit_key" ON "GroceryItem"("userId", "ingredientName", "unit");
