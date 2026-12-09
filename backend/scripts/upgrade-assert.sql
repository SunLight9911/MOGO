DO $$
DECLARE
  salt_count integer;
  salt_name text;
  salt_checked boolean;
  null_count integer;
  pantry_count integer;
  unknown_category text;
  meat_category text;
  expiry_ok boolean;
  token_column integer;
  kept_rating numeric;
  kept_image text;
BEGIN
  SELECT count(*) INTO pantry_count FROM "PantryItem";
  IF pantry_count <> 5 THEN
    RAISE EXCEPTION 'expected 5 pantry rows, found %', pantry_count;
  END IF;

  SELECT category::text INTO meat_category FROM "PantryItem" WHERE name = 'үхрийн мах';
  IF meat_category <> 'Мах, уураг' THEN
    RAISE EXCEPTION 'meat category became %', meat_category;
  END IF;

  SELECT category::text INTO unknown_category FROM "PantryItem" WHERE name = 'хадгалсан нэр';
  IF unknown_category <> 'Үр тариа' THEN
    RAISE EXCEPTION 'unknown category became %', unknown_category;
  END IF;

  SELECT count(*) INTO token_column
  FROM information_schema.columns
  WHERE table_name = 'Payment' AND column_name = 'callbackToken';
  IF token_column <> 0 THEN
    RAISE EXCEPTION 'callbackToken column still exists';
  END IF;

  SELECT "expiresAt" = "createdAt" + INTERVAL '15 minutes' INTO expiry_ok FROM "Payment";
  IF expiry_ok IS NOT TRUE THEN
    RAISE EXCEPTION 'expiresAt was not createdAt plus 15 minutes';
  END IF;

  SELECT count(*) INTO salt_count
  FROM "GroceryItem"
  WHERE "ingredientName" = 'давс' AND unit = 'халбага';
  IF salt_count <> 1 THEN
    RAISE EXCEPTION 'expected 1 salt row, found %', salt_count;
  END IF;

  SELECT name, "checked" INTO salt_name, salt_checked
  FROM "GroceryItem"
  WHERE "ingredientName" = 'давс' AND unit = 'халбага';
  IF salt_name <> 'Давс' OR salt_checked IS NOT TRUE THEN
    RAISE EXCEPTION 'kept grocery row % checked %', salt_name, salt_checked;
  END IF;

  SELECT count(*) INTO null_count FROM "GroceryItem" WHERE "ingredientName" IS NULL;
  IF null_count <> 2 THEN
    RAISE EXCEPTION 'expected 2 null-key grocery rows, found %', null_count;
  END IF;

  SELECT rating, image INTO kept_rating, kept_image FROM "Recipe" WHERE id = 'kept';
  IF kept_rating <> 4.5 OR kept_image <> 'https://example.com/kept.jpg' THEN
    RAISE EXCEPTION 'recipe rating % image %', kept_rating, kept_image;
  END IF;
END $$;
