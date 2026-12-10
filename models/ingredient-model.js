const model = {};

model.table = 'ingredients';
model.fields = ['ingredientID', 'ingredientName', 'ingredientUnit']

model.buildCreateQuery = (req) => {
    return `INSERT INTO ${model.table} SET
    ingredientName=:ingredientName,
    ingredientUnit=:ingredientUnit
    `;
};

model.buildReadQuery = (req, variant) => {
    let table = model.table;
    let fields = [
        'ingredients.ingredientID',
        'ingredients.ingredientName',
        'ingredients.ingredientUnit',
    ];

    // Resolving Foreign Keys -------------------

    // Build and return query -------------------

    let where = '';
    const order = 'ORDER BY ingredients.ingredientName'; // alphabetical, for the New Recipe dropdown

    switch (variant) {
        case 'primary':
            where = 'WHERE ingredients.ingredientID = :ID';
            break;
    }
    return `SELECT ${fields.join(', ')} FROM ${table} ${where} ${order}`;
}

export default model;