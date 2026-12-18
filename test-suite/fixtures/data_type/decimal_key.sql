CREATE TABLE DecimalKey (n DECIMAL PRIMARY KEY, label TEXT);
-- @expect: ok

INSERT INTO DecimalKey VALUES (1.1, 'a'), (0.5, 'b'), (-0.5, 'c');
-- @expect: ok

-- @name: A key differs from another whose fraction has the same digits at another scale
INSERT INTO DecimalKey VALUES (1.01, 'd'), (0.25, 'e'), (-1.5, 'f');
-- @expect: ok

-- @name: A key equals another of the same value at another scale
INSERT INTO DecimalKey VALUES (1.10, 'g');
-- @expect: error Insert.DuplicateEntryOnPrimaryKeyField

SELECT label FROM DecimalKey WHERE n = 1.01;
-- @expect:
-- | label: Str |
-- | ---------- |
-- | "d"        |

SELECT label FROM DecimalKey WHERE n = 0.50;
-- @expect:
-- | label: Str |
-- | ---------- |
-- | "b"        |

SELECT label FROM DecimalKey WHERE n = -1.5;
-- @expect:
-- | label: Str |
-- | ---------- |
-- | "f"        |
