export interface FieldError {
  field: string;
  message: string;
}

/** Domain error carrying a stable machine code; rendered as RFC 9457 problem details. */
export class AppError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
    readonly errors?: FieldError[],
  ) {
    super(message);
  }

  static notFound(code: string, message = 'Resource not found'): AppError {
    return new AppError(404, code, message);
  }

  static validation(errors: FieldError[], message = 'Request validation failed'): AppError {
    return new AppError(400, 'VALIDATION_FAILED', message, errors);
  }
}
