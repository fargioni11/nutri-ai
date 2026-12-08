import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiBody,
  ApiOkResponse,
  ApiTags,
} from '@nestjs/swagger';
import { jsonSchema, ZodPipe } from '../../common/zod';
import { AllowUnprovisioned, CurrentAuth, Public, type AuthContext } from './auth.decorators';
import {
  authSessionSchema,
  loginSchema,
  provisionSchema,
  refreshSchema,
  registerSchema,
  userSchema,
  type LoginInput,
  type ProvisionInput,
  type RegisterInput,
} from './auth.schemas';
import { AuthService } from './auth.service';
import { AppError } from '../../common/app-error';

@ApiTags('auth')
@Controller('v1/auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Public()
  @Post('register')
  @ApiBody({ schema: jsonSchema(registerSchema) })
  @ApiCreatedResponse({ schema: jsonSchema(authSessionSchema) })
  register(@Body(new ZodPipe(registerSchema)) body: RegisterInput) {
    return this.auth.register(body);
  }

  @Public()
  @Post('login')
  @HttpCode(200)
  @ApiBody({ schema: jsonSchema(loginSchema) })
  @ApiOkResponse({ schema: jsonSchema(authSessionSchema) })
  login(@Body(new ZodPipe(loginSchema)) body: LoginInput) {
    return this.auth.login(body);
  }

  @Public()
  @Post('refresh')
  @HttpCode(200)
  @ApiBody({ schema: jsonSchema(refreshSchema) })
  @ApiOkResponse({ schema: jsonSchema(authSessionSchema) })
  refresh(@Body(new ZodPipe(refreshSchema)) body: { refreshToken: string }) {
    return this.auth.refresh(body.refreshToken);
  }

  @Public()
  @Post('logout')
  @HttpCode(204)
  @ApiBody({ schema: jsonSchema(refreshSchema) })
  async logout(@Body(new ZodPipe(refreshSchema)) body: { refreshToken: string }): Promise<void> {
    await this.auth.logout(body.refreshToken);
  }

  @ApiBearerAuth()
  @AllowUnprovisioned()
  @Post('provision')
  @ApiBody({ schema: jsonSchema(provisionSchema) })
  @ApiCreatedResponse({ schema: jsonSchema(userSchema) })
  provision(
    @CurrentAuth() auth: AuthContext,
    @Body(new ZodPipe(provisionSchema)) body: ProvisionInput,
  ) {
    if (!auth.externalId)
      throw new AppError(409, 'AUTH_PROVIDER_MISMATCH', 'Not an external identity');
    return this.auth.provision(
      { externalId: auth.externalId, email: auth.email, emailVerified: auth.emailVerified },
      body,
    );
  }
}
