// Imports---------------------------
import { Router } from 'express';
import Controller from '../Controller.js';
import model from '../models/recipe-model.js';
import allergenModel from '../models/allergen-model.js';
import database from '../database.js';
import makeRouter from './makeRouter.js';
import validateID from '../middleware/validateID.js';

// Controller ------------------------

const controller = new Controller(model, database);
const allergenController = new Controller(allergenModel, database);

// Router ----------------------------

const router = new Router();

// Bespoke Endpoints -----------------
// Registered before the generic routes, because makeRouter's GET / and POST / never call next().

// GET /api/recipes?status=Pending|Approved|Rejected
router.get('/', (req, res, next) => {
    const { status } = req.query;
    if (status === undefined) return next(); // no filter: generic list
    if (!model.statuses.includes(status)) {
        return res.status(400).json({
            message: `Invalid status '${status}'. Allowed values: ${model.statuses.join(', ')}.`,
        });
    }
    controller.get(req, res, 'status');
});

// GET /api/recipes/:id/allergens
router.get('/:id/allergens', validateID, (req, res) => allergenController.get(req, res, 'recipe'));

// POST /api/recipes (create a recipe with its ingredients, all or nothing)
// Body: { recipeName, recipeCreatedBy, ingredients: [{ ingredientID, ingredientQuantity }] }
// The new recipe always starts as 'Pending' (database default).
router.post('/', async (req, res) => {
    // Validate body format ----------
    const body = req.body;
    if (body === null || typeof body !== 'object' || Array.isArray(body)) {
        return res.status(400).json({ message: 'Request body must be a JSON object.' });
    }

    const { recipeName, recipeCreatedBy, ingredients } = body;
    const isPositiveInteger = (value) => Number.isInteger(value) && value > 0;

    if (typeof recipeName !== 'string' || recipeName.trim() === '') {
        return res.status(400).json({ message: 'recipeName must be a non-empty string.' });
    }
    const name = recipeName.trim();
    if (name.length > 100) {
        return res.status(400).json({ message: 'recipeName must be 100 characters or fewer.' });
    }

    if (!isPositiveInteger(recipeCreatedBy)) {
        return res.status(400).json({ message: 'recipeCreatedBy must be a positive integer.' });
    }

    // Validate ingredients ----------
    if (!Array.isArray(ingredients) || ingredients.length === 0) {
        return res.status(400).json({ message: 'ingredients must be an array with at least one ingredient.' });
    }

    for (const [index, item] of ingredients.entries()) {
        const row = `ingredients[${index}]`;
        if (item === null || typeof item !== 'object' || Array.isArray(item)) {
            return res.status(400).json({ message: `${row} must be an object.` });
        }
        if (!isPositiveInteger(item.ingredientID)) {
            return res.status(400).json({ message: `${row}.ingredientID must be a positive integer.` });
        }
        const quantity = item.ingredientQuantity;
        if (typeof quantity !== 'number' || !Number.isFinite(quantity)
            || quantity < model.minIngredientQuantity || quantity > model.maxIngredientQuantity) {
            return res.status(400).json({
                message: `${row}.ingredientQuantity must be a number from ${model.minIngredientQuantity} to ${model.maxIngredientQuantity}.`,
            });
        }
    }

    const ingredientIDs = ingredients.map((item) => item.ingredientID);
    const duplicateID = ingredientIDs.find((id, index) => ingredientIDs.indexOf(id) !== index);
    if (duplicateID !== undefined) {
        return res.status(400).json({ message: `Ingredient ${duplicateID} is listed more than once.` });
    }

    // Validate creator role and ingredients exist --
    try {
        const [creators] = await database.query(model.buildCreatorQuery(), { recipeCreatedBy });
        if (creators.length === 0) {
            return res.status(400).json({ message: `User ${recipeCreatedBy} does not exist.` });
        }
        if (!model.creatorRoles.includes(creators[0].roleName)) {
            return res.status(403).json({
                message: `User ${recipeCreatedBy} is not allowed to create recipes. Allowed roles: ${model.creatorRoles.join(', ')}.`,
            });
        }

        const [found] = await database.query(model.buildIngredientsExistQuery(), { ingredientIDs });
        const foundIDs = found.map((row) => row.ingredientID);
        const missingIDs = ingredientIDs.filter((id) => !foundIDs.includes(id));
        if (missingIDs.length > 0) {
            return res.status(400).json({ message: `Ingredient(s) ${missingIDs.join(', ')} do not exist.` });
        }
    } catch (error) {
        console.log('SQL ERROR:', error);
        return res.status(500).json({ message: `Failed to check recipe data: ${error.message}` });
    }

    // Save recipe and ingredients together (transaction) --
    let recipeID;
    let connection;
    try {
        connection = await database.getConnection();
        await connection.beginTransaction();

        const [recipeResult] = await connection.query(model.buildCreateQuery(), {
            recipeName: name,
            recipeCreatedBy,
        });
        recipeID = recipeResult.insertId;

        for (const item of ingredients) {
            await connection.query(model.buildCreateIngredientQuery(), {
                recipeID,
                ingredientID: item.ingredientID,
                ingredientQuantity: item.ingredientQuantity,
            });
        }

        await connection.commit();
    } catch (error) {
        console.log('SQL ERROR:', error);
        if (connection) {
            try {
                await connection.rollback();
            } catch (rollbackError) {
                console.log('ROLLBACK ERROR:', rollbackError);
            }
        }
        // UNIQUE rule on recipes.recipeName (case-insensitive)
        if (error.code === 'ER_DUP_ENTRY' && error.message.includes("recipeName'")) {
            return res.status(409).json({ message: `A recipe called '${name}' already exists.` });
        }
        return res.status(500).json({ message: `Failed to save recipe: ${error.message}` });
    } finally {
        if (connection) connection.release();
    }

    // Return the new recipe (same shape as GET /:id) --
    try {
        const [rows] = await database.query(model.buildReadQuery(null, 'primary'), { ID: recipeID });
        res.status(201).json(rows);
    } catch (error) {
        console.log('SQL ERROR:', error);
        res.status(500).json({
            message: `Recipe ${recipeID} was saved but could not be loaded: ${error.message}`,
        });
    }
});

// Generic Endpoints -----------------

router.use(makeRouter(controller));

export default router;
