import { BadRequestException, ValidationError } from "@nestjs/common";
import type { FieldErrorBody } from "./api-error";

function fieldPath(parent: string, property: string): string {
  return parent.length === 0 ? property : `${parent}.${property}`;
}

function flatten(
  errors: ValidationError[],
  parent = "",
): FieldErrorBody[] {
  const details: FieldErrorBody[] = [];
  for (const error of errors) {
    const path = fieldPath(parent, error.property);
    if (error.constraints) {
      for (const message of Object.values(error.constraints)) {
        details.push({ field: path, message });
      }
    }
    if (error.children && error.children.length > 0) {
      details.push(...flatten(error.children, path));
    }
  }
  return details;
}

export function validationException(
  errors: ValidationError[],
): BadRequestException {
  return new BadRequestException({
    error: {
      code: "validation_error",
      message: "Request validation failed.",
      details: flatten(errors),
    },
  });
}
