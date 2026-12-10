const model = {};

model.table = "recipes";
model.fields = [
  "recipes.recipeID",
  "recipes.recipeName",
  "recipes.recipeStatus",
  "recipes.recipeCreatedBy",
];
model.statuses = ["Pending", "Approved", "Rejected"];
model.creatorRoles = ["Head Roaster / R&D Chef"]; // roles allowed to create recipes (NFR-09)
// recipeingredients.ingredientQuantity is decimal(10,2): values below 0.01 would round to 0
model.minIngredientQuantity = 0.01;
model.maxIngredientQuantity = 99999999.99;

model.buildCreateQuery = (req) => {
  return `INSERT INTO ${model.table} SET
    recipeName = :recipeName,
    recipeCreatedBy = :recipeCreatedBy
  `;
};

// Recipe creation (POST /api/recipes) --------
// Run by the bespoke POST handler, which binds the named parameters explicitly.

// Creator and their role name, to check they may create recipes
model.buildCreatorQuery = () => {
  return `SELECT users.userID, roles.roleName
    FROM users LEFT JOIN roles ON users.userRoleID = roles.roleID
    WHERE users.userID = :recipeCreatedBy`;
};

// Which of the chosen ingredients exist. :ingredientIDs is an array, which
// query() expands to "1, 2, 3", so it must never be empty (IN () is a syntax error)
model.buildIngredientsExistQuery = () => {
  return `SELECT ingredientID FROM ingredients
    WHERE ingredientID IN (:ingredientIDs)`;
};

// Run inside the transaction, once per ingredient
model.buildCreateIngredientQuery = () => {
  return `INSERT INTO recipeingredients (recipeID, ingredientID, ingredientQuantity)
    VALUES (:recipeID, :ingredientID, :ingredientQuantity)`;
};

model.buildReadQuery = (req, variant) => {
  let table = model.table;
  let fields = [
    "recipes.recipeID",
    "recipes.recipeName",
    "recipes.recipeStatus",
    "recipes.recipeCreatedBy",
  ];

  // Resolving Foreign Keys -------------------
  table = `(${table} LEFT JOIN users ON recipes.recipeCreatedBy = users.userID)`;
  fields = [
    ...fields,
    "users.userFirstName AS recipeCreatedByFirstName",
    "users.userLastName AS recipeCreatedByLastName",
  ];

  // Build and return query -------------------

  let where = "";

  switch (variant) {
    case "primary":
      where = "WHERE recipes.recipeID = :ID";
      break;
    case "status":
      where = "WHERE recipes.recipeStatus = :status";
      break;
  }
  return `SELECT ${fields.join(", ")} FROM ${table} ${where}`;
};

// Values bound alongside :ID. Only reads req.query for the 'status' variant,
// because post() calls get() with a stub request that has no query.
model.buildReadParameters = (req, variant) => {
  switch (variant) {
    case "status":
      return { status: req.query.status };
    default:
      return {};
  }
};

export default model;
