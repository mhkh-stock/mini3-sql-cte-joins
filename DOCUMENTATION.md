# Mini #3 — SQL CTEs & Joins Pack: Full Documentation

I am Muhammad Hashir. This document explains my Mini #3 project in
full: what it does, what data it uses, how every query works, what
the verified results are, and where its limits are. Every number
below comes from the code and data in this repo. I re-ran the pack
and recomputed the headline figures before writing this document.

**SAMPLE / DEMO data only.** The shop, the people, and the orders are
fictional. Nothing here is real client or real business data.

## 1. Overview

This is a small SQL pack. It answers ten shop questions with ten SQL
files. Each file teaches one join or CTE pattern.

The patterns are: LEFT JOIN anti-joins, a months "spine" CTE, a
bucket spine, aggregate-before-join, a self-join, a grand-total
CROSS JOIN, `HAVING COUNT(DISTINCT …)`, and picking one row per
customer with `ROW_NUMBER()`.

The pack runs on SQLite. It needs Python 3 and the standard library
only. There is nothing to install. One command builds the database,
runs all ten queries, writes the output files, and checks the
results: `python3 run_queries.py`.

I built this pack for two readers. The first is a shop owner who
wants answers like "who signed up but never bought?" The second is
a hiring manager who wants to see clean, correct join logic. Every
query is one file, one question, one named pattern, so both readers
can follow it.

This pack uses the same fictional shop as my Mini #1 window
functions pack, extended for joins. The total revenue is the same
in both packs, PKR 346,800, so the two packs reconcile.

## 2. Business problem

A shop's order tables hide the most useful rows. The customer who
never bought has no order row. The product that never sold has no
sales row. The month with no sales has no rows at all. A plain
`GROUP BY` on the orders table can never show these. It only shows
what happened, never what did not happen.

That gap causes real mistakes:

- Marketing mails only buyers, because non-buyers are invisible in
  an inner join. The two people who need a first-order offer never
  get one.
- Dead stock stays in the catalogue, because a sales report only
  lists products that sold.
- A monthly revenue chart skips dead months. The line looks smooth
  when the truth is a zero month.
- A customer summary built with an inner join drops zero-spenders.
  The customer count in the report is then smaller than the real
  customer count, and nobody notices.
- A bucket report hides empty buckets. "1 order: 0 customers" is a
  finding. Hiding it makes the report look complete when it is not.

This pack answers the questions behind those mistakes. Who never
bought? What never sold? What did each month earn, including dead
months? How much has each customer spent, including zero? How many
customers are one-time, repeat, and loyal? Which baskets mix
categories? Which customers share a city? What share of revenue is
each category? What was each customer's first order, and biggest
order?

## 3. What it delivers

The pack delivers ten query files in `sql/`, ten verified output
files in `outputs/`, a rebuildable SQLite database, and a runner
that checks its own results. The headline results on the SAMPLE
data are:

| # | Question | Verified answer |
|---|---|---|
| 01 | Who signed up but never bought? | 2 customers: Hira Shah (Peshawar), Danish Iqbal (Quetta) |
| 02 | Which catalogue items earn nothing? | 1 product: Bluetooth Speaker (Electronics, PKR 6,500 list) |
| 03 | What did each month earn, including dead months? | 7 months, Jan–Jul 2026; Jul 2026 = PKR 0; total PKR 346,800 |
| 04 | What was each customer's first order? | 10 rows, one per ordering customer; earliest 2026-01-08 |
| 05 | How much has each customer spent in total? | 12 rows; top Ayesha Khan PKR 56,700; total PKR 346,800 |
| 06 | How many customers are one-time, repeat, loyal? | 0 orders: 2, 1 order: 0, 2–3 orders: 7, 4+ orders: 3 |
| 07 | Which baskets mix categories? | 15 of 32 orders span more than one category |
| 08 | Which customers share a city? | 7 same-city pairs |
| 09 | What share of revenue is each category? | Kitchen 30.57%, Furniture 30.45%, Electronics 29.99%, Stationery 9.00% |
| 10 | What was each customer's biggest single order? | 10 rows; biggest Usman Tariq, order 11, PKR 20,400 |

Three totals must agree, and they do. Monthly revenue sums to
PKR 346,800. Customer totals sum to PKR 346,800. Category revenue
sums to PKR 346,800. The runner asserts the first two on every run.

## 4. Data

All data is SAMPLE data. I wrote it by hand in `data/seed.sql`. The
schema is in `data/schema.sql`. The data dictionary is in
`data/README.md`. The built database is `data/demo.db`. It is not
committed to the repo; the runner rebuilds it on every run.

The dataset is small on purpose. A reader can check any number by
hand:

| Table | Rows | What one row means |
|---|---|---|
| `customers` | 12 | One fictional customer |
| `products` | 9 | One catalogue product |
| `orders` | 32 | One order placed by one customer |
| `order_items` | 52 | One product line inside one order |

Period: orders run from 2026-01-08 to 2026-06-28. Signups run from
2025-11-02 to 2026-05-19. There are no July 2026 orders. Query 03
supplies July 2026 as a zero month through its spine.

Two customers never ordered: Hira Shah (id 11, Peshawar) and Danish
Iqbal (id 12, Quetta). One product never sold: Bluetooth Speaker
(id 9). I added these three rows on purpose. Without them, the
anti-join queries would return nothing and prove nothing.

Money is whole PKR. There are no decimals, no tax, and no discounts
in this pack. Revenue always means
`SUM(quantity * unit_price_at_sale)`. In this SAMPLE data the sale
price equals the list price on all 52 lines. I checked that line by
line. The queries still use the sale price, so a real discount in
future data would flow through correctly.

Units sold total 81. Orders carry 1 line in 14 cases, 2 lines in 16
cases, and 3 lines in 2 cases. No order repeats the same product on
two lines. The average order is PKR 10,837.50. The smallest order
is PKR 2,400. The biggest is PKR 20,400.

Customers by city: Lahore 3, Karachi 3, Islamabad 2, Faisalabad 1,
Multan 1, Peshawar 1, Quetta 1. Products by category: Electronics
4, Furniture 2, Kitchen 2, Stationery 1.

One honest note on the SAMPLE data: four orders are dated before
the customer's signup date. Order 19 and order 30 belong to Omar
Sheikh, who signed up 2026-03-10 but ordered on 2026-01-30 and
2026-02-21. Order 28 (Zainab Ali, 2026-01-19, signup 2026-02-03)
and order 31 (Sana Malik, 2026-02-08, signup 2026-03-22) have the
same issue. No query uses signup date for anything except display
in query 01, so no result changes. I left the data as it is and
recorded it here instead of silently editing history.

## 5. Architecture / pipeline

The pipeline has four steps. It is deliberately simple.

1. **Store.** `data/schema.sql` defines four tables.
   `data/seed.sql` fills them. `run_queries.py` deletes any old
   `data/demo.db`, creates a fresh one, and loads schema then seed.
2. **Transform and analyse.** The ten files in `sql/` run against
   the database, in filename order. Each query is self-contained.
   No query depends on another query's output.
3. **Output.** The runner writes one text file per query into
   `outputs/`. Each file has a header row, then data rows joined
   with ` | `. The output filename matches the query filename.
4. **Verify.** The runner asserts 18 checks (section 9). It exits
   with code 1 if any check fails. Four of the checks run the
   queries again on a changed copy of the data, to prove the
   patterns hold beyond this exact seed.

There is no scheduler, no dashboard, and no external service. The
automation is the runner itself: one command rebuilds and
re-verifies everything. A reader can also run any single query by
hand against the built database, for example with the `sqlite3`
command line tool.

## 6. Database design

Four tables. It is a small transactional model, not a star schema.
The grain is one row per customer, per product, per order, and per
order line.

### customers — 12 rows

`customer_id` INTEGER primary key. `name`, `city`, and
`signup_date` are TEXT and NOT NULL. Dates are ISO text,
`YYYY-MM-DD`, so text sorting is date sorting.

### products — 9 rows

`product_id` INTEGER primary key. `name` and `category` are TEXT
and NOT NULL. `unit_price` is INTEGER, NOT NULL, with
`CHECK (unit_price > 0)`. This is the list price in PKR.

### orders — 32 rows

`order_id` INTEGER primary key. `customer_id` is INTEGER, NOT NULL,
and references `customers`. `order_date` is TEXT and NOT NULL.

### order_items — 52 rows

`order_item_id` INTEGER primary key. `order_id` references
`orders`. `product_id` references `products`. `quantity` and
`unit_price_at_sale` are INTEGER, NOT NULL, both with a
greater-than-zero check.

Relationships: one customer has many orders. One order has many
order lines. One product appears on many order lines. There are no
unique constraints beyond the primary keys. In particular, nothing
stops the same product appearing twice on one order. The seed does
not do that, but the schema would allow it.

`data/schema.sql` starts with `PRAGMA foreign_keys = ON`. That
setting applies to the connection that runs the schema. The runner
loads schema and seed on one connection, so the seed load runs with
foreign keys on. If a reader loads the schema and the seed in two
separate `sqlite3` sessions, the pragma from the first session does
not carry into the second. The seed has no orphan rows either way;
I confirmed `PRAGMA foreign_key_check` returns no rows.

One comment in `data/schema.sql` is out of date. It says "no window
functions in this pack". Queries 04 and 10 do use `ROW_NUMBER()`.
The header comments in those two files also describe a
MIN/MAX-then-join-back approach, while the code uses `ROW_NUMBER()`
with a tie-break. The code is correct and tie-safe; the comments
describe an older approach. I am recording that here rather than
rewriting the files in a documentation pass.

## 7. Transformation & analysis logic

Revenue is defined once and used everywhere:
`quantity * unit_price_at_sale`, summed at the grain each question
needs. The discipline in this pack is: aggregate first, then join.
Joining detail rows first and aggregating after is how totals get
double-counted.

**Query 01 — customers who never ordered.** LEFT JOIN `customers`
to `orders`, keep rows where `o.order_id IS NULL`. An inner join
would drop exactly the people the question asks for.

**Query 02 — products never sold.** The same anti-join from the
other side: LEFT JOIN `products` to `order_items`, keep
`oi.order_item_id IS NULL`.

**Query 03 — monthly revenue with zero months.** A recursive CTE
builds a spine of months. The spine starts at the first order
month. It ends one month after the last order month, so the report
always shows one trailing zero month. Monthly revenue is aggregated
in a second CTE and LEFT JOINed onto the spine, with
`COALESCE(revenue, 0)`. A dead month inside the range also shows
as 0. On this data the spine is Jan–Jul 2026 and July is 0. If a
new order lands in August, the spine follows the data: August
shows its revenue and September becomes the zero month. The runner
proves this with a variant check. If the orders table were empty,
the spine would be empty and the query would return no rows.

**Query 04 — first order per customer.** `ROW_NUMBER()` partitioned
by customer, ordered by `order_date`, then `order_id`. Row 1 is the
first order. The `order_id` tie-break means two orders on the same
earliest date still give exactly one row per customer.

**Query 05 — customer order summary.** Two CTEs. The first totals
each order from its lines. The second totals each customer from
their orders, LEFT JOINing the order totals so an order with no
lines still counts as an order with PKR 0. Then a LEFT JOIN onto
`customers` keeps the two never-ordered customers with zeros. The
result covers all 12 customers and sums to PKR 346,800. Rows sort
by total spent descending. There is no secondary sort key, so the
two zero rows can appear in either order; on this data they appear
as Hira Shah, then Danish Iqbal.

**Query 06 — customers by order bucket.** A VALUES spine lists the
four buckets: 0 orders, 1 order, 2–3 orders, 4+ orders. Each
customer is bucketed in a CTE. The spine is LEFT JOINed to the
bucketed customers and counted with `COUNT(x.bucket)`, not
`COUNT(*)`. That detail matters: `COUNT(*)` would count the NULL
row of an empty bucket and show "1 order: 1". The empty bucket
shows 0, and the buckets sum to 12.

**Query 07 — multi-category orders.** Lines join to products,
group by order, and `HAVING COUNT(DISTINCT category) > 1` keeps
mixed baskets. 15 orders qualify: 13 span 2 categories and 2 span
3 categories (orders 1 and 6). The other 17 orders are
single-category.

**Query 08 — same-city pairs.** The customers table joins to
itself with two aliases. The condition
`b.customer_id > a.customer_id` keeps each pair once and removes
self-pairs. City matching uses `lower(trim(city))` on both sides,
so case and stray spaces do not split a city. The output shows the
first customer's city text as stored. Lahore's 3 customers make 3
pairs, Karachi's 3 make 3 pairs, and Islamabad's 2 make 1 pair.
Total 7 pairs.

**Query 09 — category revenue share.** Category revenue is
aggregated from `products` LEFT JOIN `order_items`, so a category
whose products never sold still appears with revenue 0. A grand
total CTE computes the denominator once, and a CROSS JOIN attaches
it to every category row. Share is
`ROUND(100.0 * revenue / NULLIF(total, 0), 2)`. The `NULLIF`
guards division by zero. Unrounded shares sum to exactly 100%.
Rounded shares sum to 100.01% on this data. That is rounding only.

**Query 10 — biggest order per customer.** Order totals are
aggregated first. `ROW_NUMBER()` partitioned by customer, ordered
by order total descending, then earliest date, then lowest
`order_id`. Row 1 is the biggest order. One difference from query
04: query 10 inner-joins orders to order totals, so a customer
whose only orders have no lines does not appear at all. Query 04
would show that customer, and query 05 would show them with an
order count and PKR 0. I confirmed this with a test row. On the
SAMPLE data every order has lines, so both queries return 10 rows.

## 8. Outputs

Ten output files, one per query, in `outputs/`. Each file is plain
text. The first line is the column names joined with ` | `. Data
rows follow in the same format. The runner rewrites these files on
every run, so they always match the current data and queries.

| File | Rows | What it shows |
|---|---|---|
| `outputs/01_customers_never_ordered.txt` | 2 + header | Hira Shah and Danish Iqbal, with city and signup date |
| `outputs/02_products_never_sold.txt` | 1 + header | Bluetooth Speaker, Electronics, PKR 6,500 |
| `outputs/03_monthly_revenue_with_zero_months.txt` | 7 + header | Monthly revenue Jan–Jul 2026, July 0 |
| `outputs/04_first_order_per_customer.txt` | 10 + header | First order id and date per ordering customer |
| `outputs/05_customer_order_summary.txt` | 12 + header | Order count and total spent per customer, zeros included |
| `outputs/06_customers_by_order_bucket.txt` | 4 + header | Bucket counts 2, 0, 7, 3 |
| `outputs/07_multi_category_orders.txt` | 15 + header | Mixed-category orders with category count |
| `outputs/08_same_city_pairs.txt` | 7 + header | Same-city customer pairs |
| `outputs/09_category_revenue_share.txt` | 4 + header | Category revenue and share percent |
| `outputs/10_biggest_order_per_customer.txt` | 10 + header | Biggest order per ordering customer |

The other output is `data/demo.db`, the built SQLite database. It
is a runner artifact. `.gitignore` keeps every `*.db` file out of
the repo, and the runner checks that rule. A reader who wants the
database runs the runner and gets a fresh one.

There is no dashboard, no workbook, and no PDF in this pack. The
deliverable is the queries plus their verified text outputs.

## 9. Data-quality checks

There is no separate `checks.py`. The checks live inside
`run_queries.py` and run on every execution. There are 18 checks.
All 18 pass on the SAMPLE data. The runner prints PASS or FAIL per
check and exits 1 on any failure.

The checks fall into four groups:

- **Base data (1 check).** Row counts are exactly 12 customers, 9
  products, 32 orders, 52 lines.
- **Headline results (12 checks).** Query 01 returns 2 rows. Query
  02 returns 1 row and it is the Bluetooth Speaker. Query 03 sums
  to 346,800 and July 2026 is 0. Query 05 sums to 346,800 and
  covers all 12 customers. Query 06 buckets sum to 12. Query 08
  returns 7 pairs. Query 09 shares sum to 100 within 0.05. Queries
  04 and 10 return 10 rows each. The `.gitignore` contains `*.db`
  and no exception line re-includes `data/demo.db`.
- **Variant checks (4 checks).** The runner copies the database in
  memory and changes it: it adds an August 2026 order with one
  PKR 1,000 line, an empty order with no lines, and a new unsold
  product in a new category. Then it proves query 03's spine
  follows the data (August 1,000, September 0), query 05 counts
  the empty order (Ayesha Khan's order count becomes 6), query 09
  includes the unsold new category at 0, and queries 04 and 10
  still return one row per ordering customer.
- **Suite floor (1 check).** At least 17 checks ran, so checks
  cannot silently go missing. With this check itself, the suite
  is 18.

What the checks do not assert: query 07's count of 15 is printed
but not asserted. The names in query 01, the top customer in query
05, and the exact category shares in query 09 are not asserted
either. I verified those numbers by recomputing them from the raw
tables for this document. The checks also pin the SAMPLE counts,
so they are regression checks for this dataset, not general tests
for any shop's data. A different dataset needs its expected values
updated.

For this document I also ran the pack from a clean copy with the
database and outputs deleted. All 18 checks passed and every
regenerated output file was byte-identical to the delivered one.

## 10. How to run / reproduce

From a fresh clone:

1. `cd mini3-sql-cte-joins`
2. `python3 run_queries.py` — builds `data/demo.db`, runs all 10
   queries, writes `outputs/*.txt`, and asserts the 18 checks.
3. Optional: run one query by hand, for example
   `sqlite3 -header -column data/demo.db < sql/01_customers_never_ordered.sql`

Requirements: Python 3 with the standard library. SQLite comes with
Python. I verified this pack on Python 3.12.3 and SQLite 3.45.1.
The queries use CTEs, a recursive CTE, and `ROW_NUMBER()`, so they
need SQLite 3.25 or newer for the window functions.

Warning: the runner deletes and rebuilds `data/demo.db` and
rewrites every file in `outputs/`. That is the design. Do not keep
hand edits in those files; they will be overwritten.

## 11. Results

All figures below are from the SAMPLE data. I recomputed them from
the raw tables, independent of the query files, and they match the
outputs.

**Revenue.** Total revenue is PKR 346,800 over 32 orders and 81
units. Monthly revenue: Jan PKR 37,100 (5 orders), Feb PKR 50,000
(6 orders), Mar PKR 30,500 (4 orders), Apr PKR 62,100 (5 orders),
May PKR 72,900 (5 orders), Jun PKR 94,200 (7 orders), Jul PKR 0
(no orders; spine month). June is the strongest month. March is
the weakest month with sales. Revenue rises in each of the last
three months, Apr to Jun.

**Customers.** Ten of twelve customers ordered. Total spent per
customer: Ayesha Khan PKR 56,700 (4 orders), Bilal Ahmed
PKR 46,600 (4), Fatima Noor PKR 44,100 (4), Maryam Iqbal
PKR 37,400 (3), Usman Tariq PKR 34,800 (3), Omar Sheikh PKR 34,100
(3), Hassan Raza PKR 26,000 (3), Zainab Ali PKR 25,400 (3), Sana
Malik PKR 23,600 (3), Ali Nawaz PKR 18,100 (2), Hira Shah PKR 0,
Danish Iqbal PKR 0. The top customer is 16.3% of revenue. The top
three are 42.5% of revenue.

**Loyalty buckets.** 2 customers never ordered, 0 ordered once,
7 ordered 2–3 times, 3 ordered 4 or more times. The empty
"1 order" bucket is the interesting line: in this SAMPLE data,
every customer who bought once came back at least once more.

**First and biggest orders.** First orders run from 2026-01-08
(Ayesha Khan, order 1) to 2026-04-15 (Ali Nawaz, order 23). The
biggest single order per customer: Usman Tariq PKR 20,400 (order
11), Bilal Ahmed PKR 20,100 (order 6), Omar Sheikh PKR 19,200
(order 20), Fatima Noor PKR 19,000 (order 9), Sana Malik
PKR 18,700 (order 22), Ayesha Khan PKR 18,000 (order 3), Maryam
Iqbal PKR 18,000 (order 29), Hassan Raza PKR 14,500 (order 16),
Ali Nawaz PKR 11,700 (order 24), Zainab Ali PKR 11,000 (order 13).

**Categories.** Kitchen PKR 106,000 (30.57%), Furniture
PKR 105,600 (30.45%), Electronics PKR 104,000 (29.99%), Stationery
PKR 31,200 (9.00%). The top three categories are within PKR 2,000
of each other. By product, Office Chair earns the most revenue,
PKR 72,000 from 4 units. Notebook Set sells the most units, 26,
for PKR 31,200. Bluetooth Speaker earns PKR 0.

**Baskets and cities.** 15 of 32 orders (46.9%) mix categories.
7 customer pairs share a city: 3 in Lahore, 3 in Karachi, 1 in
Islamabad.

**Reconciliation.** Monthly sum PKR 346,800 = customer sum
PKR 346,800 = category sum PKR 346,800. The same total is the
verified total of my Mini #1 pack on the same shop.

## 12. Limitations & honest notes

- SAMPLE data only. The shop, people, and orders are fictional.
  The numbers show the method. They are not evidence about any
  real shop.
- SQLite only. The SQL uses SQLite date functions (`substr`,
  `date(…, '+1 month')`) and SQLite CTE syntax. Moving to another
  database means translating those parts.
- Money is whole PKR. No decimals, tax, discounts, returns, or
  refunds. Revenue is gross line value only.
- The sale price equals the list price on every SAMPLE line, so
  this data cannot prove discount handling. The queries use the
  sale price, which is the correct column, but the proof is in the
  code, not in the data.
- Four orders predate the customer's signup date (section 4). No
  result uses signup date, so nothing changes, but the SAMPLE data
  is not perfectly realistic.
- Query 10 excludes a customer whose orders all have no lines.
  Queries 04 and 05 include that customer. On this data the case
  does not occur.
- Query 05 has no secondary sort key. Equal totals can appear in
  either order. The two zero-spend rows are the visible case.
- Query 03 on an empty orders table returns no rows, not a zero
  report. The spine needs at least one order to anchor to.
- The checks pin this dataset's exact counts and totals. They are
  regression checks. New data needs new expected values.
- The runner overwrites `data/demo.db` and `outputs/*.txt` on
  every run. Hand edits there are lost.
- Two comments are stale: `data/schema.sql` says there are no
  window functions, and queries 04 and 10 describe a MIN/MAX join
  approach. The code uses `ROW_NUMBER()`. Results are unaffected.
- There is no cost or profit data, so no margin question can be
  answered from this pack.

## 13. File structure

```text
mini3-sql-cte-joins/
├── README.md                  Project summary, query table, verified results
├── DOCUMENTATION.md           This document
├── LICENSE                    Licence for the repo
├── .gitignore                 Keeps *.db and caches out of the repo
├── run_queries.py             Builds demo.db, runs 10 queries, asserts 18 checks
├── data/
│   ├── README.md              Data dictionary for the SAMPLE dataset
│   ├── schema.sql             Four table definitions with keys and checks
│   ├── seed.sql               SAMPLE rows: 12 customers, 9 products, 32 orders, 52 lines
│   └── demo.db                Built database (runner artifact, not committed)
├── sql/
│   ├── 01_customers_never_ordered.sql            LEFT JOIN anti-join
│   ├── 02_products_never_sold.sql                Anti-join from the product side
│   ├── 03_monthly_revenue_with_zero_months.sql    Recursive months spine + LEFT JOIN
│   ├── 04_first_order_per_customer.sql           ROW_NUMBER, earliest date tie-break
│   ├── 05_customer_order_summary.sql             Aggregate before joining, zeros kept
│   ├── 06_customers_by_order_bucket.sql          Bucket spine, empty bucket visible
│   ├── 07_multi_category_orders.sql              HAVING COUNT(DISTINCT category) > 1
│   ├── 08_same_city_pairs.sql                    Self-join with id ordering
│   ├── 09_category_revenue_share.sql             Grand-total CTE + CROSS JOIN
│   └── 10_biggest_order_per_customer.sql         ROW_NUMBER, biggest total tie-break
└── outputs/
    ├── 01_customers_never_ordered.txt            2 rows + header
    ├── 02_products_never_sold.txt                1 row + header
    ├── 03_monthly_revenue_with_zero_months.txt   7 rows + header
    ├── 04_first_order_per_customer.txt           10 rows + header
    ├── 05_customer_order_summary.txt             12 rows + header
    ├── 06_customers_by_order_bucket.txt          4 rows + header
    ├── 07_multi_category_orders.txt              15 rows + header
    ├── 08_same_city_pairs.txt                    7 rows + header
    ├── 09_category_revenue_share.txt             4 rows + header
    └── 10_biggest_order_per_customer.txt         10 rows + header
```

— Muhammad Hashir
