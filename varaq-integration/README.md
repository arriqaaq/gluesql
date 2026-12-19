# Varaq integration and benchmarks

The Varaq storage itself is [`storages/varaq-storage`](../storages/varaq-storage), proposed to
GlueSQL in [gluesql/gluesql#2115](https://github.com/gluesql/gluesql/pull/2115). This folder holds
the work around it, moved here from the Varaq repository:

| Folder | What it is |
|---|---|
| [`gluesql`](gluesql) | The same storage as the crate `varaq-gluesql`, built on GlueSQL 0.21.0's core with two patches (vendored in [`gluesql/vendor`](gluesql/vendor/README.md)): `UPDATE` and `DELETE` read by key or index, and index bounds and `DECIMAL =` compare by value. Its tests `keyed_dml.rs` and `typed_keys.rs` check the patches. |
| [`gluesql-bench`](gluesql-bench) | GlueSQL's former sled benchmark and a TPC-C-derived workload, run on Varaq, redb, sled, memory and native SQLite. Results in [`RESULTS.md`](gluesql-bench/RESULTS.md). |
| [`gluesql-storage-bench`](gluesql-storage-bench) | GlueSQL's own benchmark on each storage of this repository, pinned to the commit that moves the Varaq storage to Varaq 0.4.0. The numbers quoted in gluesql/gluesql#2115 come from here. |

Each folder is its own Cargo workspace; run `cargo test` or `cargo bench` inside it. `gluesql` and
`gluesql-bench` use Varaq 0.3.0 from crates.io; `gluesql-storage-bench` gets Varaq 0.4.0 through the storage.

The core patches are also on branches of this repository, ported to GlueSQL's `main`:
`fix-index-bound-type` and `fix-decimal-literal-eq`. The `UPDATE`/`DELETE` patch is only here.
