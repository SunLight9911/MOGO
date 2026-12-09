-- CreateEnum
CREATE TYPE "PantryCategory" AS ENUM ('Мах, уураг', 'Ногоо, жимс', 'Сүү, өндөг', 'Үр тариа');

-- DropIndex
DROP INDEX "GroceryItem_userId_ingredientName_unit_idx";

-- AlterTable
ALTER TABLE "PantryItem" DROP COLUMN "category",
ADD COLUMN     "category" "PantryCategory" NOT NULL;

-- AlterTable
ALTER TABLE "Payment" DROP COLUMN "callbackToken",
ADD COLUMN     "expiresAt" TIMESTAMP(3) NOT NULL;

-- CreateIndex
CREATE UNIQUE INDEX "GroceryItem_userId_ingredientName_unit_key" ON "GroceryItem"("userId", "ingredientName", "unit");

