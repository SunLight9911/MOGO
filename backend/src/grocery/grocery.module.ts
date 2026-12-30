import { Module } from "@nestjs/common";
import { AuthModule } from "../auth/auth.module";
import {
  GroceryController,
  GroceryImportController,
} from "./grocery.controller";
import { GroceryService } from "./grocery.service";

@Module({
  imports: [AuthModule],
  controllers: [GroceryController, GroceryImportController],
  providers: [GroceryService],
})
export class GroceryModule {}
