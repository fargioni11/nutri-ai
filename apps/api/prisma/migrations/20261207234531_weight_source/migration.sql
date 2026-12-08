-- CreateEnum
CREATE TYPE "WeightSource" AS ENUM ('manual', 'health');

-- AlterTable
ALTER TABLE "WeightEntry" ADD COLUMN     "source" "WeightSource" NOT NULL DEFAULT 'manual';
