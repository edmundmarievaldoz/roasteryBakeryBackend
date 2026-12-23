const model = {};

model.table = "users";

model.buildReadQuery = (req, variant) => {
  let table = model.table;
  let fields = [
    "users.userID",
    "users.userFirstName",
    "users.userLastName",
    "users.userEmail",
    "users.userRoleID",
  ];

  // Resolving Foreign Keys -------------------
  table = `(${table} LEFT JOIN roles ON users.userRoleID = roles.roleID)`;
  fields = [...fields, "roles.roleName"];
  // Build and return query -------------------

  let where = "";

  switch (variant) {
    case "primary":
      where = "WHERE users.userID = :ID";
      break;
  }
  return `SELECT ${fields.join(", ")} FROM ${table} ${where}`;
};

export default model;
