import { Body, Controller, HttpCode, Post, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiBody, ApiConsumes, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { AppError } from '../../common/app-error';
import { LocaleService } from '../../common/locale';
import { jsonSchema } from '../../common/zod';
import { UserId } from '../auth/auth.decorators';
import { mealAnalysisSchema, textAnalysisSchema } from './ai.schemas';
import { AiService, sniffImage } from './ai.service';

const MAX_IMAGE_BYTES = 5 * 1024 * 1024;
const localeField = z.enum(['es-AR', 'en']).optional();

interface UploadedImage {
  buffer: Buffer;
  size: number;
}

@ApiTags('ai')
@ApiBearerAuth()
@Controller('v1/ai')
export class AiController {
  constructor(
    private readonly ai: AiService,
    private readonly locale: LocaleService,
  ) {}

  /** Accepts multipart `image` (+ optional `locale`) or JSON `{ text, locale? }`. Never logs anything. */
  @Post('meal-analysis')
  @HttpCode(200)
  @UseInterceptors(
    FileInterceptor('image', { limits: { fileSize: MAX_IMAGE_BYTES, files: 1, fields: 2 } }),
  )
  @ApiConsumes('multipart/form-data', 'application/json')
  @ApiBody({
    schema: jsonSchema(textAnalysisSchema),
    description: 'JSON text input, or multipart with an `image` file',
  })
  @ApiOkResponse({ schema: jsonSchema(mealAnalysisSchema) })
  async analyze(
    @UserId() userId: string,
    @UploadedFile() file: UploadedImage | undefined,
    @Body() body: unknown,
  ) {
    const userLocale = await this.locale.forUser(userId);
    if (file) {
      const mimeType = sniffImage(file.buffer);
      if (!mimeType) throw new AppError(415, 'UNSUPPORTED_IMAGE', 'Use a JPEG, PNG or WebP image');
      const parsedLocale = localeField.safeParse(
        (body as { locale?: unknown } | undefined)?.locale,
      );
      const locale = (parsedLocale.success && parsedLocale.data) || userLocale;
      return this.ai.analyze(userId, { kind: 'image', bytes: file.buffer, mimeType }, locale);
    }
    const parsed = textAnalysisSchema.safeParse(body);
    if (!parsed.success) {
      throw AppError.validation(
        parsed.error.issues.map((i) => ({ field: i.path.join('.') || 'text', message: i.message })),
      );
    }
    return this.ai.analyze(
      userId,
      { kind: 'text', text: parsed.data.text },
      parsed.data.locale ?? userLocale,
    );
  }
}
