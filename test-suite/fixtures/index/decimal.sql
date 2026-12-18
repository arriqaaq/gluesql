CREATE TABLE DecimalIdx (id INTEGER, n DECIMAL);
-- @expect: ok

INSERT INTO DecimalIdx
VALUES
    (1, 1.1),
    (2, 0.5),
    (3, -0.5),
    (4, 1.01),
    (5, 0.25),
    (6, -1.5);
-- @expect: ok

CREATE INDEX idx_n ON DecimalIdx (n);
-- @expect: payload CreateIndex

SELECT id, n FROM DecimalIdx ORDER BY n ASC;
-- @expect-index: idx_n ASC
-- @expect:
-- | id: I64 | n: Decimal |
-- | ------- | ---------- |
-- | 6       | -1.5       |
-- | 3       | -0.5       |
-- | 5       | 0.25       |
-- | 2       | 0.5        |
-- | 4       | 1.01       |
-- | 1       | 1.1        |

SELECT id, n FROM DecimalIdx ORDER BY n DESC;
-- @expect-index: idx_n DESC
-- @expect:
-- | id: I64 | n: Decimal |
-- | ------- | ---------- |
-- | 1       | 1.1        |
-- | 4       | 1.01       |
-- | 2       | 0.5        |
-- | 5       | 0.25       |
-- | 3       | -0.5       |
-- | 6       | -1.5       |
