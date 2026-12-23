// Imports---------------------------
import { Router } from 'express';
import Controller from '../Controller.js';
import model from '../models/recipeIngredient-model.js';
import database from '../database.js';
import makeRouter from './makeRouter.js';
import validateID from '../middleware/validateID.js';

// Controller ------------------------

const controller = new Controller(model, database);

// Router ----------------------------

const router = new Router();

// Bespoke Endpoints -----------------
// Registered before the generic routes, so GET /:id can never take a bespoke path.

// GET /api/recipeingredients/recipe/:id (ingredients of one recipe)
router.get('/recipe/:id', validateID, (req, res) => controller.get(req, res, 'recipe'));

// Generic Endpoints -----------------

router.use(makeRouter(controller));

export default router;
