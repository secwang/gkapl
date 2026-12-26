-- DuckDB comparison benchmark for gkapldb (100k rows, single-thread, CTAS).
-- Run from repository root: duckdb < examples/data/duckdb_bench.sql
-- Times are printed as "Run Time (s): real ..." by DuckDB's .timer on.
SET threads=1;
.timer on
CREATE TABLE t AS SELECT chr(97 + ((i % 10)::INTEGER))::VARCHAR AS sym, (i % 100)::INTEGER AS grp, ((i*17) % 1000)::BIGINT AS qty, 10.0 + (((i*37) % 10000)::DOUBLE)/100.0 AS px, ((i*13) % 100000)::BIGINT AS tm FROM range(100000) r(i);
CREATE TABLE dim AS SELECT chr(97 + ((k % 10)::INTEGER))::VARCHAR AS sym, (k % 1000)::BIGINT AS tag FROM range(10) r(k);
CREATE TABLE dim2 AS SELECT chr(97 + ((k % 10)::INTEGER))::VARCHAR AS sym, (k % 100)::INTEGER AS grp, (k % 1000)::BIGINT AS tag FROM range(1000) r(k);
CREATE TABLE q AS SELECT chr(97 + ((j % 10)::INTEGER))::VARCHAR AS sym, ((j*37) % 100000)::BIGINT AS tm, (10.0 + (((j*7) % 1000)::DOUBLE)*0.01) AS px FROM range(1000) r(j);
.print ###filter_project
CREATE OR REPLACE TEMP TABLE r AS SELECT sym, qty FROM t WHERE qty > 500;
.print ###group_by
CREATE OR REPLACE TEMP TABLE r AS SELECT sym, sum(qty) AS total, avg(px) AS avgpx, count(*) AS n FROM t GROUP BY sym;
.print ###sort
CREATE OR REPLACE TEMP TABLE r AS SELECT * FROM t ORDER BY qty DESC;
.print ###left_join
CREATE OR REPLACE TEMP TABLE r AS SELECT t.sym, t.grp, t.qty, t.px, t.tm, dim.tag FROM t LEFT JOIN dim ON t.sym=dim.sym;
.print ###fby
CREATE OR REPLACE TEMP TABLE r AS SELECT sym, sum(qty) OVER (PARTITION BY sym) AS st FROM t;
.print ###asof_join
CREATE OR REPLACE TEMP TABLE r AS SELECT t.sym, t.tm, t.qty, q.px FROM t ASOF LEFT JOIN q ON t.sym=q.sym AND t.tm >= q.tm;
.print ###multikey_lj
CREATE OR REPLACE TEMP TABLE r AS SELECT t.sym, t.grp, t.qty, t.px, t.tm, dim2.tag FROM t LEFT JOIN dim2 ON t.sym=dim2.sym AND t.grp=dim2.grp;
.print ###wj
CREATE OR REPLACE TEMP TABLE r AS SELECT t.sym, t.tm, max(q.px) AS maxpx, min(q.px) AS minpx, count(q.px) AS cnt, avg(q.px) AS avgpx FROM t LEFT JOIN q ON t.sym=q.sym AND q.tm BETWEEN t.tm-1000 AND t.tm GROUP BY t.sym, t.tm;
