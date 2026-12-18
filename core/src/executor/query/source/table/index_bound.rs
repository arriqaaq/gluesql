use {
    crate::{
        ast::{DataType, Expr, IndexOperator},
        data::Value,
        executor::evaluate::Evaluated,
        plan::SchemaPlan,
        result::Result,
    },
    std::{borrow::Cow, cmp::Ordering},
};

/// The bound an index scan compares the index's values with.
pub(super) enum IndexBound<'a> {
    /// No bound: the scan reads the whole index.
    Unbounded,
    /// A bound the storage seeks to: of the type of the column the index holds, or of an index
    /// that holds an expression, whose type the schema does not give.
    Seek(&'a IndexOperator, Value),
    /// A bound that does not convert to the type of the column the index holds, such as
    /// `CAST(5 AS INTEGER)` on an `INT32` column. A storage orders index entries of different
    /// types apart, so it cannot seek to such a bound: the scan reads the whole index, and
    /// [`IndexBound::admits`] compares the value at `column` of each row with it.
    Filter {
        operator: &'a IndexOperator,
        bound: Evaluated<'a>,
        column: usize,
    },
}

impl<'a> IndexBound<'a> {
    /// Converts `evaluated` to the type of the column the index `index_name` holds, as a primary
    /// key is converted to the type of its column.
    pub(super) fn new(
        schema: &SchemaPlan,
        index_name: &str,
        operator: &'a IndexOperator,
        evaluated: Evaluated<'a>,
    ) -> Result<Self> {
        let Some((column, data_type)) = indexed_column(schema, index_name) else {
            return Ok(Self::Seek(operator, evaluated.try_into()?));
        };

        match evaluated.clone().try_into_value(data_type, true) {
            Ok(value) => Ok(Self::Seek(operator, value)),
            Err(_) => Ok(Self::Filter {
                operator,
                bound: evaluated,
                column,
            }),
        }
    }

    /// The bound to pass the storage's index scan.
    pub(super) fn seek(&self) -> Option<(&IndexOperator, Value)> {
        match self {
            Self::Seek(operator, value) => Some((*operator, value.clone())),
            Self::Unbounded | Self::Filter { .. } => None,
        }
    }

    /// Whether a row the storage's index scan returned meets the bound. The storage applies a
    /// bound it seeks to; a [`IndexBound::Filter`] bound is compared here as the WHERE clause it
    /// came from compares it, so no row whose column is `NULL` meets it.
    pub(super) fn admits(&self, row: &[Value]) -> bool {
        let Self::Filter {
            operator,
            bound,
            column,
        } = self
        else {
            return true;
        };
        let Some(value) = row.get(*column).filter(|value| !value.is_null()) else {
            return false;
        };
        let value = Evaluated::Value(Cow::Borrowed(value));

        match operator {
            IndexOperator::Eq => value.evaluate_eq(bound).is_true(),
            IndexOperator::Gt => value.evaluate_cmp(bound) == Some(Ordering::Greater),
            IndexOperator::GtEq => matches!(
                value.evaluate_cmp(bound),
                Some(Ordering::Greater | Ordering::Equal)
            ),
            IndexOperator::Lt => value.evaluate_cmp(bound) == Some(Ordering::Less),
            IndexOperator::LtEq => matches!(
                value.evaluate_cmp(bound),
                Some(Ordering::Less | Ordering::Equal)
            ),
        }
    }
}

/// The position and type of the column the index `index_name` holds, if it holds a column
/// rather than an expression.
fn indexed_column<'s>(schema: &'s SchemaPlan, index_name: &str) -> Option<(usize, &'s DataType)> {
    let index = schema
        .indexes
        .iter()
        .find(|index| index.name == index_name)?;
    let Expr::Identifier(column) = &index.expr else {
        return None;
    };

    schema
        .column_defs
        .as_ref()?
        .iter()
        .enumerate()
        .find(|(_, column_def)| &column_def.name == column)
        .map(|(position, column_def)| (position, &column_def.data_type))
}
