# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

- `npm install`: install dependencies
- `npm start`: run the API with nodemon on port 5000 (override with the `PORT` env var)

There is no build step, linter, or test suite configured.

## Database

The app needs a local MySQL server with a `roasterybakery` database, reachable at `localhost:3306` as `root` with an empty password (hardcoded in `database.js`). If the connection fails, the process logs the error and exits.

`database/schema.sql` holds the full structure (tables, keys, foreign keys, CHECK rules) and fictional seed data. To rebuild, create an empty database in phpMyAdmin, select it, and import the file. It only creates (no CREATE DATABASE, USE or DROP), so it cannot overwrite existing data. Any change to the live database must also be made in `schema.sql`, so the two stay in step.

## Architecture

Express 5 REST API using ES modules. Each resource is a model, a router, and a mount point in `app.js`, all sharing one generic controller:

- **`models/*-model.js`**: plain objects that expose `buildReadQuery(req, variant)` and `buildCreateQuery(req)`, which return SQL strings. All resource-specific SQL lives here, including foreign key joins.
- **`Controller.js`**: generic `get` and `post` handlers that run whatever SQL the model builds. One class serves every resource.
- **`routers/makeRouter.js`**: creates the standard routes (`GET /`, `GET /:id`, `POST /`) for a controller.
- **`routers/*-router.js`**: wires a model to a `Controller` and `makeRouter`, then adds any bespoke routes under the `Bespoke Endpoints` comment.
- **`middleware/validateID.js`**: route middleware that returns 400 `{ message }` unless `req.params.id` is a positive integer. Every route with `:id` uses it, e.g. `router.get('/recipe/:id', validateID, handler)`.
- **`database.js`**: creates a connection pool (so transactions can use `getConnection()`), tested at startup with top-level await.

### Read variants

`variant` selects the `WHERE` clause in `buildReadQuery`: `null` lists all rows, `'primary'` filters by primary key, and models can define others. For example, `'recipe'` in the recipeIngredient model backs `GET /api/recipeingredients/recipe/:id`. To add a filtered read, add a `case` to the model's switch and a bespoke route that calls `controller.get(req, res, '<variant>')`.

### Behavior to preserve when changing this code

- `Controller` copies the query builders off the model, so they run without `this`. Builders must refer to the `model` variable, not `this.table`.
- `database.js` enables `namedPlaceholders`. `post` passes `req.body` directly as the query parameters, so JSON body keys must match the `:placeholder` names in `buildCreateQuery`. A missing key causes a 500.
- After an insert, `post` calls `read` with a stub request containing only `params.id`, using the `'primary'` variant, and responds 201 with the new record. Every model needs a `'primary'` case, and it must not read anything else from `req`.
- `read` binds the id as `:ID` for every variant, so the `WHERE` clause must use that name.
- `get` and `post` always respond with an array, including for single-record lookups. List and filter reads return 200 with `[]` when there are no rows; only the `'primary'` variant returns 404 `{ message }`.
- Every error response is a JSON object `{ message }`.
- `POST /api/recipes` has a bespoke handler in `recipe-router.js` that replaces the generic POST (it never calls `next()`). Body: `{ recipeName, recipeCreatedBy, ingredients: [{ ingredientID, ingredientQuantity }] }`. It returns 400 for bad data (name empty after trim or over 100 characters, creator not a positive integer or not an existing user, `ingredients` empty, an `ingredientID` that is invalid, repeated or unknown, a quantity outside `model.minIngredientQuantity`–`model.maxIngredientQuantity`), and 403 if the creator's role is not in `model.creatorRoles` (NFR-09). It inserts the recipe and all its ingredients in one transaction and rolls back on any error (NFR-12). A duplicate name (`ER_DUP_ENTRY` on the `UNIQUE recipeName`) returns 409. On success it returns 201 with the new recipe in the `GET /:id` shape. The status is never sent, so the database default `'Pending'` applies.
- `recipeingredients` has `UNIQUE (recipeID, ingredientID)` and `CHECK (ingredientQuantity > 0)` (added in Sprint 3). The generic `POST /api/recipeingredients` has no role check, but these rules still block duplicates and quantities that are not positive.
- `GET /api/ingredients` is sorted by `ingredientName` (the New Recipe dropdown relies on this).
- The CORS middleware in `app.js` does not set `Access-Control-Allow-Methods`, so browser clients will fail preflight for `PUT` or `DELETE` until it does.

## Version Control

All Git operations are managed by the developer using GitHub Desktop.

- Do not create, switch or delete branches.
- Do not stage, commit, push, pull, merge or discard changes.
- Do not offer to perform Git operations at the end of a task.
- You may inspect Git status and diffs when necessary.
- After implementation and review, inform the developer that the changes
  are ready for review and committing in GitHub Desktop.
- The developer is responsible for all Git operations.

## Clarification Questions

When exploring or planning a proposed change:

- Identify ambiguities, design decisions and unresolved requirements.
- Before finalising a plan, ask the developer to resolve important questions.
- Present questions interactively, one at a time, using selectable options
  when available.
- Briefly explain why each decision matters and the implications of options.
- Recommend a preferred option where appropriate and explain why.
- Allow an alternative response using "Other".
- Wait for each answer before proceeding to the next question.
- After all questions are answered, resume planning without requiring
  another prompt where possible.
- Incorporate the answers and present the revised implementation plan
  for the developer to review.
- Do not implement changes before the plan is approved.
- Do not invent questions when no clarification is needed.

## Validation for Small Changes

- Do not run automated diagnostics, tests, exports or build commands by
  default for small changes.
- After completing approved edits, summarise the modifications and provide
  clear manual testing instructions.
- The developer will run the application and report the results.
- Do not claim that the feature works until the developer has verified it.
- Ask before running any additional validation or inspection command.

## Sprint 3 – Learning Mode

This sprint uses two ways of working. At the start of each Change Request I will say which mode it uses.

### Mode A – "Claude builds" (Stories 1 and 2)
- Start in Plan mode. Show me the plan for the CR and wait for my approval before editing any file.
- Make one change at a time and wait for me to approve each edit.
- After each step, explain in 2–3 simple sentences what changed and why, then ask me one short check question.
- Before any database change, show me the SQL first, so I can run and test it myself in the phpMyAdmin query window.

### Mode B – "Guided, I build" (Stories 3 and 4)
- Do NOT edit any files yourself, unless I say "you can edit this one".
- Give me the code in small chunks (one function or block at a time, about 10–20 lines), with the file name and exactly where it goes.
- Explain the logic of each chunk in simple English before I type it.
- When I say "done", read the file and check my work. Point out mistakes and explain them, but let me fix them myself.
- If I am stuck after two tries, show me the fix and explain it.

### Both modes
- Follow the Sprint 3 plan: the four user stories, their constraints, and the role checks (NFR-09) and all-or-nothing saves (NFR-12).
- For every new endpoint, explain why the URL and HTTP method were chosen (RESTful naming), and show the Postman tests I should run: method, URL, body and expected response, including at least one failing case (wrong role or bad data).
- At the end of each CR, give me a short "Decisions" summary I can paste into my Word document: what was decided, what the alternatives were, and why.
- Do not commit. I commit myself in GitHub Desktop after testing.