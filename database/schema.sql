-- =====================================================================
-- Roastery Bakery: database structure and seed data
-- =====================================================================
-- How to rebuild the database (phpMyAdmin):
--   1. Create a new, EMPTY database (e.g. roasterybakery),
--      collation utf8mb4_general_ci.
--   2. Select that database, open the Import tab and choose this file.
--
-- This script only CREATES. It has no CREATE DATABASE, USE or DROP, so it
-- can never delete existing data. If the tables already exist, it stops
-- with "Table ... already exists" and changes nothing.
--
-- Tables are created in foreign key order: a table comes after the
-- tables it references. Seed rows use explicit IDs so the foreign keys
-- line up.
--
-- Tested on MariaDB 10.4 (XAMPP).
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- Structure
-- ---------------------------------------------------------------------

CREATE TABLE `roles` (
  `roleID` int(11) NOT NULL AUTO_INCREMENT,
  `roleName` varchar(50) NOT NULL,
  PRIMARY KEY (`roleID`),
  UNIQUE KEY `roleName` (`roleName`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE `users` (
  `userID` int(11) NOT NULL AUTO_INCREMENT,
  `userFirstName` varchar(50) NOT NULL,
  `userLastName` varchar(50) NOT NULL,
  `userEmail` varchar(100) NOT NULL,
  `userRoleID` int(11) NOT NULL,
  PRIMARY KEY (`userID`),
  UNIQUE KEY `userEmail` (`userEmail`),
  KEY `userRoleID` (`userRoleID`),
  CONSTRAINT `users_ibfk_1` FOREIGN KEY (`userRoleID`) REFERENCES `roles` (`roleID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE `allergens` (
  `allergenID` int(11) NOT NULL AUTO_INCREMENT,
  `allergenName` varchar(50) NOT NULL,
  PRIMARY KEY (`allergenID`),
  UNIQUE KEY `allergenName` (`allergenName`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE `ingredients` (
  `ingredientID` int(11) NOT NULL AUTO_INCREMENT,
  `ingredientName` varchar(100) NOT NULL,
  `ingredientUnit` varchar(10) NOT NULL,
  PRIMARY KEY (`ingredientID`),
  UNIQUE KEY `ingredientName` (`ingredientName`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE `ingredientallergens` (
  `ingredientAllergenID` int(11) NOT NULL AUTO_INCREMENT,
  `ingredientID` int(11) NOT NULL,
  `allergenID` int(11) NOT NULL,
  PRIMARY KEY (`ingredientAllergenID`),
  UNIQUE KEY `ingredientID` (`ingredientID`, `allergenID`),
  KEY `allergenID` (`allergenID`),
  CONSTRAINT `ingredientallergens_ibfk_1` FOREIGN KEY (`ingredientID`) REFERENCES `ingredients` (`ingredientID`),
  CONSTRAINT `ingredientallergens_ibfk_2` FOREIGN KEY (`allergenID`) REFERENCES `allergens` (`allergenID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- New recipes start as 'Pending'. The API never sends a status on create.
CREATE TABLE `recipes` (
  `recipeID` int(11) NOT NULL AUTO_INCREMENT,
  `recipeName` varchar(100) NOT NULL,
  `recipeStatus` enum('Pending','Approved','Rejected') NOT NULL DEFAULT 'Pending',
  `recipeCreatedBy` int(11) NOT NULL,
  PRIMARY KEY (`recipeID`),
  UNIQUE KEY `recipeName` (`recipeName`),
  KEY `recipeCreatedBy` (`recipeCreatedBy`),
  CONSTRAINT `recipes_ibfk_1` FOREIGN KEY (`recipeCreatedBy`) REFERENCES `users` (`userID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- UNIQUE and CHECK added in Sprint 3: an ingredient appears once per
-- recipe, and its quantity is positive.
CREATE TABLE `recipeingredients` (
  `recipeIngredientID` int(11) NOT NULL AUTO_INCREMENT,
  `recipeID` int(11) NOT NULL,
  `ingredientID` int(11) NOT NULL,
  `ingredientQuantity` decimal(10,2) NOT NULL,
  PRIMARY KEY (`recipeIngredientID`),
  UNIQUE KEY `uq_recipeingredients_recipe_ingredient` (`recipeID`, `ingredientID`),
  KEY `ingredientID` (`ingredientID`),
  CONSTRAINT `recipeingredients_ibfk_1` FOREIGN KEY (`recipeID`) REFERENCES `recipes` (`recipeID`),
  CONSTRAINT `recipeingredients_ibfk_2` FOREIGN KEY (`ingredientID`) REFERENCES `ingredients` (`ingredientID`),
  CONSTRAINT `chk_recipeingredients_quantity_positive` CHECK (`ingredientQuantity` > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE `recipereviews` (
  `recipeReviewID` int(11) NOT NULL AUTO_INCREMENT,
  `recipeID` int(11) NOT NULL,
  `reviewerID` int(11) NOT NULL,
  `reviewStatus` enum('Approved','Rejected') NOT NULL,
  `reviewComment` text DEFAULT NULL,
  `reviewDate` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`recipeReviewID`),
  KEY `recipeID` (`recipeID`),
  KEY `reviewerID` (`reviewerID`),
  CONSTRAINT `recipereviews_ibfk_1` FOREIGN KEY (`recipeID`) REFERENCES `recipes` (`recipeID`),
  CONSTRAINT `recipereviews_ibfk_2` FOREIGN KEY (`reviewerID`) REFERENCES `users` (`userID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- ---------------------------------------------------------------------
-- Seed data (fictional test data)
-- ---------------------------------------------------------------------

INSERT INTO `roles` (`roleID`, `roleName`) VALUES
  (1, 'Head Roaster / R&D Chef'),
  (2, 'Compliance Lead'),
  (3, 'Operations Manager'),
  (4, 'Production Staff'),
  (5, 'Store Staff'),
  (6, 'Admin');

INSERT INTO `users` (`userID`, `userFirstName`, `userLastName`, `userEmail`, `userRoleID`) VALUES
  (1, 'Daniel', 'Okafor',   'daniel.okafor@roastandrise.com',  1),
  (2, 'Mei',    'Chen',     'mei.chen@roastandrise.com',       1),
  (3, 'Priya',  'Sharma',   'priya.sharma@roastandrise.com',   2),
  (4, 'Marcus', 'Reid',     'marcus.reid@roastandrise.com',    2),
  (5, 'Tom',    'Fletcher', 'tom.fletcher@roastandrise.com',   3),
  (6, 'Ana',    'Costa',    'ana.costa@roastandrise.com',      4),
  (7, 'Jordan', 'Lee',      'jordan.lee@roastandrise.com',     5),
  (8, 'Helen',  'Mitchell', 'helen.mitchell@roastandrise.com', 6);

-- The 14 allergens UK food law requires to be declared
INSERT INTO `allergens` (`allergenID`, `allergenName`) VALUES
  (1,  'Celery'),
  (2,  'Cereals containing gluten'),
  (3,  'Crustaceans'),
  (4,  'Eggs'),
  (5,  'Fish'),
  (6,  'Lupin'),
  (7,  'Milk'),
  (8,  'Molluscs'),
  (9,  'Mustard'),
  (10, 'Tree nuts'),
  (11, 'Peanuts'),
  (12, 'Sesame'),
  (13, 'Soya'),
  (14, 'Sulphur dioxide and sulphites');

INSERT INTO `ingredients` (`ingredientID`, `ingredientName`, `ingredientUnit`) VALUES
  (1,  'Plain Flour',     'g'),
  (2,  'Bread Flour',     'g'),
  (3,  'Unsalted Butter', 'g'),
  (4,  'Caster Sugar',    'g'),
  (5,  'Brown Sugar',     'g'),
  (6,  'Salt',            'g'),
  (7,  'Dried Yeast',     'g'),
  (8,  'Baking Powder',   'g'),
  (9,  'Whole Milk',      'ml'),
  (10, 'Oat Milk',        'ml'),
  (11, 'Water',           'ml'),
  (12, 'Egg',             'each'),
  (13, 'Dark Chocolate',  'g'),
  (14, 'Cocoa Powder',    'g'),
  (15, 'Vanilla Extract', 'ml'),
  (16, 'Cinnamon',        'g'),
  (17, 'Espresso Beans',  'g'),
  (18, 'Vanilla Syrup',   'ml'),
  (19, 'Chocolate Sauce', 'ml'),
  (20, 'Blueberries',     'g'),
  (21, 'Cream Cheese',    'g'),
  (22, 'Strawberry',      'g');

INSERT INTO `ingredientallergens` (`ingredientAllergenID`, `ingredientID`, `allergenID`) VALUES
  (1,  2,  2),  -- Bread Flour: gluten
  (2,  1,  2),  -- Plain Flour: gluten
  (4,  21, 7),  -- Cream Cheese: milk
  (5,  10, 7),  -- Oat Milk: milk
  (6,  3,  7),  -- Unsalted Butter: milk
  (7,  9,  7),  -- Whole Milk: milk
  (11, 12, 4);  -- Egg: eggs

-- All recipes created by user 1 (Head Roaster / R&D Chef)
INSERT INTO `recipes` (`recipeID`, `recipeName`, `recipeStatus`, `recipeCreatedBy`) VALUES
  (1,  'Croissant',              'Rejected', 1),
  (2,  'White Bread Loaf',       'Approved', 1),
  (3,  'Chocolate Chip Cookies', 'Pending',  1),
  (4,  'Blueberry Muffins',      'Approved', 1),
  (5,  'Cinnamon Rolls',         'Pending',  1),
  (6,  'Brownies',               'Rejected', 1),
  (7,  'Latte',                  'Pending',  1),
  (8,  'Cappuccino',             'Pending',  1),
  (9,  'Flat White',             'Pending',  1),
  (10, 'Vanilla Latte',          'Pending',  1),
  (11, 'Mocha',                  'Pending',  1),
  (12, 'Oat Milk Latte',         'Pending',  1),
  (13, 'Strawberry Jam',         'Pending',  1);

INSERT INTO `recipeingredients` (`recipeIngredientID`, `recipeID`, `ingredientID`, `ingredientQuantity`) VALUES
  -- 1 Croissant
  (1,  1,  2,  250.00), (2,  1,  3,  130.00), (3,  1,  9,  80.00),  (4,  1,  4,  30.00),
  (5,  1,  6,  5.00),   (6,  1,  7,  7.00),   (7,  1,  12, 1.00),
  -- 2 White Bread Loaf
  (8,  2,  2,  500.00), (9,  2,  11, 320.00), (10, 2,  6,  10.00),  (11, 2,  7,  7.00),
  (12, 2,  3,  20.00),  (13, 2,  4,  10.00),
  -- 3 Chocolate Chip Cookies
  (14, 3,  1,  280.00), (15, 3,  3,  170.00), (16, 3,  5,  150.00), (17, 3,  4,  50.00),
  (18, 3,  12, 1.00),   (19, 3,  13, 200.00), (20, 3,  6,  3.00),   (21, 3,  8,  3.00),
  (22, 3,  15, 5.00),
  -- 4 Blueberry Muffins
  (23, 4,  1,  250.00), (24, 4,  4,  120.00), (25, 4,  9,  180.00), (26, 4,  12, 2.00),
  (27, 4,  3,  80.00),  (28, 4,  8,  10.00),  (29, 4,  20, 150.00), (30, 4,  6,  2.00),
  -- 5 Cinnamon Rolls
  (31, 5,  2,  400.00), (32, 5,  9,  200.00), (33, 5,  3,  100.00), (34, 5,  5,  80.00),
  (35, 5,  4,  40.00),  (36, 5,  16, 10.00),  (37, 5,  7,  7.00),   (38, 5,  12, 1.00),
  (39, 5,  21, 100.00), (40, 5,  6,  5.00),
  -- 6 Brownies
  (41, 6,  13, 200.00), (42, 6,  3,  150.00), (43, 6,  4,  200.00), (44, 6,  12, 3.00),
  (45, 6,  1,  100.00), (46, 6,  14, 30.00),  (47, 6,  6,  2.00),   (48, 6,  15, 5.00),
  -- 7 Latte, 8 Cappuccino, 9 Flat White
  (49, 7,  17, 18.00),  (50, 7,  9,  250.00),
  (51, 8,  17, 18.00),  (52, 8,  9,  150.00),
  (53, 9,  17, 18.00),  (54, 9,  9,  120.00),
  -- 10 Vanilla Latte, 11 Mocha, 12 Oat Milk Latte
  (55, 10, 17, 18.00),  (56, 10, 9,  220.00), (57, 10, 18, 20.00),
  (58, 11, 17, 18.00),  (59, 11, 9,  200.00), (60, 11, 19, 25.00),
  (61, 12, 17, 18.00),  (62, 12, 10, 250.00),
  -- 13 Strawberry Jam
  (63, 13, 4,  250.00), (64, 13, 22, 500.00);

-- Reviews by user 3 (Compliance Lead). Every rejection has a comment.
INSERT INTO `recipereviews` (`recipeReviewID`, `recipeID`, `reviewerID`, `reviewStatus`, `reviewComment`, `reviewDate`) VALUES
  (1, 1, 3, 'Rejected', 'Milk is not declared on the label',           '2026-11-10 17:04:13'),
  (2, 2, 3, 'Approved', NULL,                                          '2026-11-10 22:16:45'),
  (3, 6, 3, 'Rejected', 'lack of measurements',                        '2026-11-18 16:16:59'),
  (4, 4, 3, 'Approved', 'Blueberry muffins passed the allergen check', '2026-11-24 12:12:04');
