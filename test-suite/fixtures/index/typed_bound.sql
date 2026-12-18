CREATE TABLE TypedIdx (
    id INTEGER,
    i INT32 NULL,
    u UINT8 NULL,
    d DATE NULL
);
-- @expect: ok

INSERT INTO TypedIdx
VALUES
    (1, 4, 0, '2024-01-02'),
    (2, 5, 5, '2024-01-03'),
    (3, 6, 255, '2024-01-04'),
    (4, NULL, NULL, NULL);
-- @expect: ok

CREATE INDEX idx_i ON TypedIdx (i);
-- @expect: payload CreateIndex

CREATE INDEX idx_u ON TypedIdx (u);
-- @expect: payload CreateIndex

CREATE INDEX idx_d ON TypedIdx (d);
-- @expect: payload CreateIndex

SELECT id FROM TypedIdx WHERE i = 5;
-- @expect-index: idx_i = 5
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 2       |

SELECT id FROM TypedIdx WHERE i < 6;
-- @expect-index: idx_i < 6
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 1       |
-- | 2       |

SELECT id FROM TypedIdx WHERE i = 5.5;
-- @expect-index: idx_i = 5.5
-- @expect:
-- | id: I64 |
-- | ------- |

SELECT id FROM TypedIdx WHERE i = CAST(5 AS INTEGER);
-- @expect-index: idx_i = CAST(5 AS INTEGER)
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 2       |

SELECT id FROM TypedIdx WHERE i > CAST(4 AS INTEGER);
-- @expect-index: idx_i > CAST(4 AS INTEGER)
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 2       |
-- | 3       |

SELECT id FROM TypedIdx WHERE i >= CAST(5 AS INTEGER);
-- @expect-index: idx_i >= CAST(5 AS INTEGER)
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 2       |
-- | 3       |

SELECT id FROM TypedIdx WHERE i < CAST(5 AS INTEGER);
-- @expect-index: idx_i < CAST(5 AS INTEGER)
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 1       |

SELECT id FROM TypedIdx WHERE i <= CAST(5 AS INTEGER);
-- @expect-index: idx_i <= CAST(5 AS INTEGER)
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 1       |
-- | 2       |

SELECT id FROM TypedIdx WHERE u = 5;
-- @expect-index: idx_u = 5
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 2       |

SELECT id FROM TypedIdx WHERE u <= 255;
-- @expect-index: idx_u <= 255
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 1       |
-- | 2       |
-- | 3       |

SELECT id FROM TypedIdx WHERE d = '2024-01-03';
-- @expect-index: idx_d = '2024-01-03'
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 2       |

SELECT id FROM TypedIdx WHERE d < '2024-01-04';
-- @expect-index: idx_d < '2024-01-04'
-- @expect:
-- | id: I64 |
-- | ------- |
-- | 1       |
-- | 2       |

SELECT id FROM TypedIdx WHERE d < 'not a date';
-- @expect-index: idx_d < 'not a date'
-- @expect:
-- | id: I64 |
-- | ------- |
