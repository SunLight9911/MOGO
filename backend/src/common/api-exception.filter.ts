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
        error: {
          code: status === 401 ? "unauthorized" : "internal_error",
          message:
            status === 401
              ? "Authentication is required."
              : "Unexpected server failure.",
        },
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
