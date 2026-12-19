# GlueSQL's benchmark on each storage

This harness runs GlueSQL's own benchmark on several of GlueSQL's storages. It exists to back the numbers in the GlueSQL pull request that adds `gluesql-varaq-storage`.

The benchmark is GlueSQL's `storages/sled-storage/benches/sled_benchmark.rs`, which was removed along with the sled storage in gluesql/gluesql#2066. Its table, statements, `ITEM_SIZE` of 5,000 and criterion's default settings are kept. Only the storage changes. The original used criterion 0.3; this harness uses 0.5.1, also at its defaults.

The three `_pk` benchmarks are additions: the same statements on a table whose `id` is the primary key.

Every storage is opened with its defaults:

| Name | Storage | Commit is durable? |
|---|---|---|
| `memory` | `MemoryStorage::default()` | no |
| `varaq-memory` | `Database::in_memory(Options::default())` | no |
| `sqlite-memory` | `SqliteStorage::in_memory()` | no |
| `redb` | `RedbStorage::new(path)` | yes |
| `sqlite-file` | `SqliteStorage::new(path)` | yes |
| `varaq-file` | `Database::open(dir, Options::default(), FileOptions::default())` | yes |
| `varaq-file-eventual` | the same, with `durability: Durability::Eventual` | no: once written to the OS, not on the device |

GlueSQL comes from `arriqaaq/gluesql` at the commit that moves the Varaq storage to Varaq 0.4.0 (`Cargo.toml` pins it). `Cargo.lock` pins everything else, including `varaq` 0.4.0, `redb` 2.6.0 and SQLite 3.54.1 (bundled by `libsqlite3-sys` 0.39.1).

## Running it

```bash
cargo bench --bench gluesql_benchmark
```

```bash
BACKENDS=redb,varaq-file cargo bench --bench gluesql_benchmark
```

```bash
python3 table.py bench.log
```

`bench.log` holds the full criterion output of the run below.

## Machine

- Intel Xeon @ 2.10 GHz, 4 vCPUs (1 thread per core), under KVM
- 15 GiB of RAM
- Linux 6.18, x86_64
- ext4 on a virtio disk, 76% full
- Rust 1.95.0

`dd bs=4k oflag=dsync` writes 4 KiB blocks at about 23.6 MB/s on this disk, or about 173 µs per synchronous write.

This is a shared cloud VM. Its disk and CPU are not isolated from other tenants.

## Results

Criterion's median estimate per iteration, from one run (`bench.log`):

| benchmark | memory | varaq-memory | sqlite-memory | redb | sqlite-file | varaq-file | varaq-file-eventual |
|---|---:|---:|---:|---:|---:|---:|---:|
| `insert_one` | 9.55 µs | 14.8 µs | 77.1 µs | 263 µs | 787 µs | 81.3 µs | 16.3 µs |
| `select_one` | 2.09 ms | 1.86 ms | 161 µs | 2.91 ms | 168 µs | 1.82 ms | 1.97 ms |
| `select_many` | 2.44 ms | 2.22 ms | 217 µs | 3.44 ms | 221 µs | 2.2 ms | 2.3 ms |
| `select_one_tainted` | 2.21 ms | 1.93 ms | 164 µs | 3.21 ms | 168 µs | 1.9 ms | 1.9 ms |
| `select_many_tainted` | 2.65 ms | 2.48 ms | 225 µs | 3.49 ms | 213 µs | 2.26 ms | 2.32 ms |
| `insert_one_pk` | 10.1 µs | 14.6 µs | 123 µs | 217 µs | 1.01 ms | 92.9 µs | 16.4 µs |
| `select_one_pk` | 10.1 µs | 12.4 µs | 83.1 µs | 95.9 µs | 85.4 µs | 12.7 µs | 12.3 µs |
| `select_many_pk` | 2.4 ms | 2.28 ms | 105 µs | 3.59 ms | 114 µs | 2.18 ms | 2.27 ms |

## Second run

A second run of redb and `varaq-file` alone (`bench-run2.log`), next to the first:

| benchmark | redb, run 1 | redb, run 2 | varaq-file, run 1 | varaq-file, run 2 | redb ÷ varaq-file |
|---|---:|---:|---:|---:|---:|
| `insert_one` | 263 µs | 222 µs | 81.3 µs | 91.8 µs | 2.4–3.2 |
| `select_one` | 2.91 ms | 3.24 ms | 1.82 ms | 2.03 ms | 1.6 |
| `select_many` | 3.44 ms | 3.25 ms | 2.2 ms | 2.26 ms | 1.4–1.6 |
| `select_one_tainted` | 3.21 ms | 2.95 ms | 1.9 ms | 1.92 ms | 1.5–1.7 |
| `select_many_tainted` | 3.49 ms | 3.32 ms | 2.26 ms | 2.34 ms | 1.4–1.5 |
| `insert_one_pk` | 217 µs | 192 µs | 92.9 µs | 91.1 µs | 2.1–2.3 |
| `select_one_pk` | 95.9 µs | 90.7 µs | 12.7 µs | 12.5 µs | 7.3–7.5 |
| `select_many_pk` | 3.59 ms | 3.21 ms | 2.18 ms | 2.2 ms | 1.5–1.6 |

Between the two runs, the same benchmark moved by up to about 19% (redb's `insert_one`: 263 µs, then 222 µs). Varaq was faster than redb in every benchmark in both runs.

## Earlier run on Varaq 0.3.0

The same harness ran on Varaq 0.3.0 at commit 81b5e80; its README and `bench.log` there hold that run. On `varaq-file`, each benchmark of the first run above is within 6% of the 0.3.0 run (`insert_one`: 85.7 µs then, 81.3 µs now; `select_one_pk`: 12.2 µs then, 12.7 µs now). That is less than the same version moves between two runs on this machine.

## Syncs per commit

`src/bin/syncs.rs` runs the `insert_one` statement 1,000 times on one storage. Under `strace -f -c -e trace=fsync,fdatasync,sync_file_range,msync,syncfs`:

| Storage | Sync calls for 1,000 inserts |
|---|---|
| `redb` | 1,012 `fdatasync` |
| `sqlite-file` | 4,004 `fsync` |
| `varaq-file` | 1,005 `fdatasync` |
| `varaq-file-eventual` | 3 `fdatasync` |

The rest of each count comes from creating the store and the table. `redb` and `varaq-file` each sync once per commit. GlueSQL's SQLite storage sets no journal mode, so SQLite uses its defaults: a rollback journal with `synchronous=FULL`, which syncs four times per commit here. SQLite in WAL mode was not measured.

## Reading the results

- **Inserts on files.**
  - Varaq at its defaults commits in 81–93 µs, against 192–263 µs for redb: 2.1 to 3.2 times faster over the two runs. Both make one sync per commit.
  - SQLite at GlueSQL's defaults takes 0.79–1.01 ms, with four syncs per commit.
  - `varaq-file-eventual` is not comparable to the durable storages: it does not wait for the device.
- **Point lookups by primary key (`select_one_pk`).**
  - Varaq takes 12–13 µs, on files or in memory. redb takes 91–96 µs and SQLite 85 µs.
  - GlueSQL's planner makes this a primary-key lookup on all three.
- **Every other select scans the table**, on every storage except SQLite:
  - There is no index on `id`, or the filter is a range. GlueSQL's primary-key planner uses the key only for `id = value`.
  - Scanning 5,000 rows takes about 2 ms on Varaq and 3 ms on redb: Varaq is 1.4 to 1.7 times faster.
  - The memory storage, which does no I/O, takes 2.1–2.7 ms. Varaq's scans are at about the same level, so their time goes mostly to GlueSQL evaluating the filter on each row.
- **SQLite is much faster than every other storage on these scans**: about 10 to 19 times faster than Varaq and 16 to 32 times faster than redb. GlueSQL's SQLite storage hands the `WHERE` clause to SQLite (`planner/native_filter.rs`), which filters the rows before GlueSQL decodes them. Varaq and redb return every row to GlueSQL.
- **In memory, the memory storage inserts faster than Varaq** (10 µs against 15 µs). On scans, Varaq in memory is 5% to 13% faster than the memory storage.
- **This was measured on a shared VM.** The [second run](#second-run) shows how far the redb and Varaq numbers moved between two runs.

Not measured:
- sled: GlueSQL removed it.
- SlateDB: it keeps its data in an object store, and its commits wait for an object-store flush.
- Concurrent writers: this benchmark has one connection.
