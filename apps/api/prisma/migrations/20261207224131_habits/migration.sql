-- CreateEnum
CREATE TYPE "HabitKind" AS ENUM ('log_day', 'water', 'fiber', 'vegetables', 'movement');

-- CreateTable
CREATE TABLE "HabitSetting" (
    "userId" UUID NOT NULL,
    "kind" "HabitKind" NOT NULL,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "targetDays" INTEGER NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "HabitSetting_pkey" PRIMARY KEY ("userId","kind")
);

-- CreateTable
CREATE TABLE "HabitCheckin" (
    "userId" UUID NOT NULL,
    "kind" "HabitKind" NOT NULL,
    "date" DATE NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "HabitCheckin_pkey" PRIMARY KEY ("userId","kind","date")
);

-- AddForeignKey
ALTER TABLE "HabitSetting" ADD CONSTRAINT "HabitSetting_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "HabitCheckin" ADD CONSTRAINT "HabitCheckin_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
