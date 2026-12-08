import { ArgumentsHost, Catch, ExceptionFilter, HttpException, Logger } from '@nestjs/common';
import type { Response } from 'express';
import { Prisma } from '../generated/prisma/client';
import { AppError, FieldError } from './app-error';

interface Problem {
  type: string;
  title: string;
  status: number;
  code: string;
  detail: string;
  errors?: FieldError[];
}

const TITLES: Record<number, string> = {
  400: 'Bad Request',
  401: 'Unauthorized',
  403: 'Forbidden',
  404: 'Not Found',
  409: 'Conflict',
  413: 'Payload Too Large',
  415: 'Unsupported Media Type',
  422: 'Unprocessable Entity',
  429: 'Too Many Requests',
  500: 'Internal Server Error',
  502: 'Bad Gateway',
  503: 'Service Unavailable',
};

function problem(status: number, code: string, detail: string, errors?: FieldError[]): Problem {
  return {
    type: 'about:blank',
    title: TITLES[status] ?? 'Error',
    status,
    code,
    detail,
    ...(errors ? { errors } : {}),
  };
}

export function toProblem(exception: unknown): Problem {
  if (exception instanceof AppError) {
    return problem(exception.status, exception.code, exception.message, exception.errors);
  }
  if (exception instanceof Prisma.PrismaClientKnownRequestError) {
    if (exception.code === 'P2002') return problem(409, 'CONFLICT', 'Resource already exists');
    if (exception.code === 'P2025') return problem(404, 'NOT_FOUND', 'Resource not found');
  }
  if (exception instanceof HttpException) {
    const status = exception.getStatus();
    const code =
      status === 429 ? 'RATE_LIMITED' : status === 404 ? 'ROUTE_NOT_FOUND' : `HTTP_${status}`;
    const detail = status === 413 ? 'Payload too large' : exception.message;
    return problem(status, code, detail);
  }
  return problem(500, 'INTERNAL', 'Unexpected error');
}

@Catch()
export class ProblemFilter implements ExceptionFilter {
  private readonly logger = new Logger('Errors');

  catch(exception: unknown, host: ArgumentsHost): void {
    const res = host.switchToHttp().getResponse<Response>();
    const body = toProblem(exception);
    if (body.status >= 500) {
      // Never log request bodies (may contain health data, photos or prompts).
      const name = exception instanceof Error ? exception.name : 'Unknown';
      const stack = exception instanceof Error ? exception.stack : undefined;
      this.logger.error(`${name}: ${body.code}`, stack);
    }
    res.status(body.status).type('application/problem+json').json(body);
  }
}
