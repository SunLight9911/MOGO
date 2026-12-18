import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  HttpStatus,
} from "@nestjs/common";
import { isApiErrorBody } from "./api-error";

type JsonResponse = {
  status(code: number): JsonResponse;
  json(body: unknown): void;
};

function fallbackClientError(status: number): {
  code: string;
  message: string;
} {
  switch (status) {
    case 400:
      return {
        code: "validation_error",
        message: "Request validation failed.",
      };
    case 401:
      return {
        code: "unauthorized",
        message: "Authentication is required.",
      };
    case 404:
      return {
        code: "not_found",
        message: "The resource was not found.",
      };
    case 409:
      return {
        code: "conflict",
        message: "The request conflicts with stored state.",
      };
    case 429:
      return {
        code: "rate_limited",
        message: "Too many attempts.",
      };
    default:
      if (status >= 400 && status < 500) {
        return {
          code: "validation_error",
          message: "Request validation failed.",
        };
      }
      return {
        code: "internal_error",
        message: "Unexpected server failure.",
      };
  }
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null;
}

@Catch()
export class ApiExceptionFilter implements ExceptionFilter {
  catch(exception: unknown, host: ArgumentsHost): void {
    const response = host.switchToHttp().getResponse<JsonResponse>();
    if (exception instanceof HttpException) {
      const status = exception.getStatus();
      const body = exception.getResponse();
      if (isApiErrorBody(body)) {
        response.status(status).json(body);
        return;
      }
      if (
        isRecord(body) &&
        body.status === "error" &&
        body.database === "down"
      ) {
        response.status(status).json(body);
        return;
      }
      response.status(status).json({
        error: fallbackClientError(status),
      });
      return;
    }
    response.status(HttpStatus.INTERNAL_SERVER_ERROR).json({
      error: {
        code: "internal_error",
        message: "Unexpected server failure.",
      },
    });
  }
}
