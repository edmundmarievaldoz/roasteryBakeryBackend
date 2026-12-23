// Imports---------------------------
import { Router } from 'express';
import Controller from '../Controller.js';
import model from '../models/ingredientallergen-model.js';
import database from '../database.js';
import makeRouter from './makeRouter.js';
import validateID from '../middleware/validateID.js';

// Controller ------------------------

const controller = new Controller(model, database);

// Router ----------------------------

const router = new Router();

// Bespoke Endpoints -----------------
// Registered before the generic routes, so GET /:id can never take a bespoke path.

// GET /api/ingredientallergens/ingredient/:id (allergens of one ingredient)
router.get('/ingredient/:id', validateID, (req, res) => controller.get(req, res, 'ingredient'));

// Generic Endpoints -----------------

router.use(makeRouter(controller));

export default router;
