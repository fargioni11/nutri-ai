-- CreateTable
CREATE TABLE "CoachSettings" (
    "userId" UUID NOT NULL,
    "memoryEnabled" BOOLEAN NOT NULL DEFAULT false,
    "consentVersion" TEXT,
    "consentedAt" TIMESTAMP(3),
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "CoachSettings_pkey" PRIMARY KEY ("userId")
);

-- CreateTable
CREATE TABLE "CoachMemory" (
    "id" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "text" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "CoachMemory_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "CoachMemory_userId_idx" ON "CoachMemory"("userId");

-- AddForeignKey
ALTER TABLE "CoachSettings" ADD CONSTRAINT "CoachSettings_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "CoachMemory" ADD CONSTRAINT "CoachMemory_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
