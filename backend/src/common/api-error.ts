import { HttpException } from "@nestjs/common";

export type FieldErrorBody = {
  field?: string;
  message: string;
};

export type ApiErrorBody = {
  error: {
    code: string;
    message: string;
    details?: FieldErrorBody[];
  };
};

export function apiException(
  status: number,
  code: string,
  message: string,
  details?: FieldErrorBody[],
): HttpException {
  const error: ApiErrorBody["error"] = { code, message };
  if (details && details.length > 0) {
    error.details = details;
  }
  return new HttpException({ error }, status);
}

export function isApiErrorBody(value: unknown): value is ApiErrorBody {
  if (typeof value !== "object" || value === null || !("error" in value)) {
    return false;
  }
  const error = (value as { error: unknown }).error;
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    typeof (error as { code: unknown }).code === "string"
  );
}
