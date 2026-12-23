const model = {};

model.table = "recipeingredients";

model.buildCreateQuery = (req) => {
  return `INSERT INTO ${model.table} SET
    recipeID = :recipeID,
    ingredientID = :ingredientID,
    ingredientQuantity = :ingredientQuantity`;
};

model.buildReadQuery = (req, variant) => {
  let table = model.table;
  let fields = [
    "recipeingredients.recipeIngredientID",
    "recipeingredients.recipeID",
    "recipeingredients.ingredientID",
    "recipeingredients.ingredientQuantity",
  ];

  // Resolving Foreign Keys -------------------

  table = `(${table} LEFT JOIN recipes ON recipeingredients.recipeID = recipes.recipeID)`;
  fields = [...fields, "recipes.recipeName"];

  table = `(${table} LEFT JOIN ingredients ON recipeingredients.ingredientID = ingredients.ingredientID)`;
  fields = [...fields, "ingredients.ingredientName"];

  // Build and return query -------------------

  let where = "";

  switch (variant) {
    case "primary":
      where = "WHERE recipeingredients.recipeIngredientID = :ID";
      break;
    case "recipe":
      where = "WHERE recipeingredients.recipeID = :ID";
      break;
  }
  return `SELECT ${fields.join(", ")} FROM ${table} ${where}`;
};

export default model;
