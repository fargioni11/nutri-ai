import { Body, Controller, Get, Headers, HttpCode, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiBody, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { AppError } from '../../common/app-error';
import { jsonSchema, ZodPipe } from '../../common/zod';
import { Public, UserId } from '../auth/auth.decorators';
import { BillingService, subscriptionSchema } from './billing.service';
import { revenueCatWebhookSchema, webhookAuthorized } from './revenuecat';

const webhookResultSchema = z.object({ outcome: z.string() });

@ApiTags('billing')
@Controller('v1/billing')
export class BillingController {
  constructor(private readonly billing: BillingService) {}

  @Get('subscription')
  @ApiBearerAuth()
  @ApiOkResponse({ schema: jsonSchema(subscriptionSchema) })
  subscription(@UserId() userId: string) {
    return this.billing.subscription(userId);
  }

  /**
   * RevenueCat → server (ADR-0015). Authenticated by the shared secret RevenueCat
   * sends as `Authorization`; never by user tokens. Answers 200 for every
   * well-formed event (also ignored ones) so RevenueCat stops retrying.
   */
  @Public()
  @Post('revenuecat/webhook')
  @HttpCode(200)
  @ApiBody({ schema: jsonSchema(revenueCatWebhookSchema) })
  @ApiOkResponse({ schema: jsonSchema(webhookResultSchema) })
  async webhook(
    @Headers('authorization') authorization: string | undefined,
    @Body() body: unknown,
  ) {
    const expected = this.billing.assertWebhookEnabled();
    if (!webhookAuthorized(authorization, expected)) {
      throw new AppError(401, 'UNAUTHORIZED', 'Invalid webhook authorization');
    }
    const { event } = new ZodPipe(revenueCatWebhookSchema).transform(body);
    return this.billing.handleEvent(event);
  }
}
