-- SP_NEW_AI_CITIZEN_VALUE: the AI's value of one point of a Yield, and the share of it kept while
-- the owner's happiness is negative. MPDLL adds the columns (default 0) and the switch; this mod
-- fills the rows and switches SP_NEW_AI_CITIZEN_VALUE on in Gameplay\XML\DLL_Options.xml.
--
-- The classic six keep the weights the AI_CITIZEN_VALUE_* Defines hold today.
UPDATE Yields SET DefaultValue = 14 WHERE Type = 'YIELD_FOOD';
UPDATE Yields SET DefaultValue = 12 WHERE Type = 'YIELD_PRODUCTION';
UPDATE Yields SET DefaultValue = 8  WHERE Type = 'YIELD_GOLD';
UPDATE Yields SET DefaultValue = 7  WHERE Type = 'YIELD_SCIENCE';
UPDATE Yields SET DefaultValue = 15 WHERE Type = 'YIELD_CULTURE';
UPDATE Yields SET DefaultValue = 5  WHERE Type = 'YIELD_FAITH';

-- Other positive Yields: keep a modest weight so a plot carrying them is not ignored.
UPDATE Yields SET DefaultValue = 6 WHERE Type = 'YIELD_TOURISM';
UPDATE Yields SET DefaultValue = 6 WHERE Type = 'YIELD_GOLDEN_AGE_POINTS';

-- Negative Yields: a penalty per point, so a plot that produces them scores lower.
UPDATE Yields SET DefaultValue = -8 WHERE Type = 'YIELD_DISEASE';
UPDATE Yields SET DefaultValue = -8 WHERE Type = 'YIELD_CRIME';

-- While unhappy, food keeps 10% of its value instead of dropping to nothing.
UPDATE Yields SET ValueChangeWhenUnhappyMod = -90 WHERE Type = 'YIELD_FOOD';
