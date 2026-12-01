# Indexing test

## Goal
Show with real query plans whether `idx_tickets_technician` speeds up the query
"tickets assigned to one technician".

## Why a separate database
The main database `it_helpdesk` has only 30 tickets. They fit on one page, so
PostgreSQL reads the whole table (Seq Scan) even when an index exists.
The test therefore uses `it_helpdesk_perf`: the same schema and sample data, plus
100,000 synthetic tickets from `sql/13_performance_data.sql`. Only every 50th
generated ticket has a technician, so technician 2 has 507 of 100,030 tickets
(about 0.5%).

## How to reproduce (PowerShell, project root)
```powershell
createdb -h localhost -U postgres it_helpdesk_perf
psql -h localhost -U postgres -d it_helpdesk_perf -f sql\01_schema.sql -f sql\02_sample_data.sql
psql -h localhost -U postgres -d it_helpdesk_perf -f sql\13_performance_data.sql
psql -h localhost -U postgres -d it_helpdesk_perf -f sql\06_indexes.sql -L evidence\indexing_perf_output.txt
```

## Query
```sql
SELECT ticket_id, title, status, assigned_technician_id
FROM tickets
WHERE assigned_technician_id = 2;
```

## Results (one run, 2026-12-01, PostgreSQL 18)

| | Before index | After index |
|---|---|---|
| Plan | Seq Scan | Bitmap Index Scan + Bitmap Heap Scan |
| Rows read and discarded | 99,523 | none |
| Pages read (buffers) | 1,641 | 503 (2 index + 501 table) |
| Execution time | 12.47 ms | 1.65 ms |

Full output: `evidence/indexing_perf_output.txt`.

## Interpretation
- Without the index, PostgreSQL read every table page and checked every row.
- With the index, it found the 507 matching rows in 2 index pages and then read
  only the table pages that contain them.
- 501 table pages are still needed because the matching tickets are spread
  across the table. The bitmap scan reads each of these pages once, in order.
- Page counts are the more reliable comparison; execution times vary between runs.

## Limitations
- One run on a laptop with the data in memory. This is not a formal benchmark.
- The data is synthetic and designed so that the query is selective.
- Indexes use disk space and make INSERT and UPDATE slightly slower,
  because each index must be updated too.
- In the 30-ticket main database the index gives no measurable benefit.
  It is there for growth.
- `idx_tickets_status`, `idx_tickets_created_at` and `idx_tickets_computer`
  were created but not measured. `idx_tickets_status` may help little,
  because `status` has only three values.