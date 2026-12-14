-- AlterTable
ALTER TABLE "Recipe" ADD COLUMN "sourceTitle" TEXT,
ADD COLUMN "sourceUrl" TEXT,
ADD COLUMN "sourceAuthor" TEXT,
ADD COLUMN "sourceLicense" TEXT,
ADD COLUMN "sourceLicenseUrl" TEXT,
ADD COLUMN "sourceModified" BOOLEAN;
