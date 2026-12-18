# Hotel Bookings Analysis

Graduation project for **Team 3 · Information Systems · Junior Data Analyst track**
Executed by **ITC (Information Technology Colleague)** within the **Digital Egypt Pioneers Initiative (DEPI), Round 5** (group ONL5_DAT1_S1).
Supervised by **Eng. Mohamed Kharboush**. Presented 14 December 2026.

A Power BI report built on **86,638 cleaned hotel bookings (2015–2017)** that answers one question per page: what we earn, what we cancel, who stays, how far ahead they book, and what we charge.

![One-page summary](Dashboard-One-Page-Summary.jpg)

---

## The problem

The raw booking log hides where the money goes. It arrives as 119,390 rows across 32 text columns, including 31,994 exact duplicate rows, missing values and `Undefined` labels. From that log nobody could say which markets, deposit types or lead times actually carry the cancellations, and about a quarter of the bookings never arrive.

## What we built

1. **Clean in SQL Server.** 119,390 raw rows become 86,638 clean bookings. Each stage writes its own table, so any problem traces back to the step that caused it.
2. **Model as a star schema.** `fact_bookings` plus seven dimensions, joined by seven many-to-one relationships and checked against the clean table.
3. **Report in Power BI.** Six page tabs: a cover, four analysis pages and a drill-through page, plus a hidden tooltip page.
4. **Measure in DAX.** 41 measures grouped by theme: bookings, revenue, cancellation rate, lost revenue, ADR and lead time.

The idea: one report a hotel manager can filter, drill into and trust, instead of five spreadsheets rebuilt every month.

---

## Dataset

| | |
|---|---|
| Source | Public Hotel Booking Demand dataset (CSV), 32 text columns |
| Raw rows | 119,390 |
| Clean rows | 86,638 |
| Period | 2015 – 2017 |
| Grain | one row per booking |

Raw dataset: [Hotel Booking Demand on Kaggle](https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand) - the 119,390-row source file, which is not committed to this repo.

The cleaned file (`bookings_clean.csv`) keeps the 32 source columns and adds six derived ones: `arrival_date`, `total_nights`, `total_guests`, `revenue`, `is_free_booking` and `room_changed`.

**Cleaning path**

| Stage | Result |
|---|---|
| Import | 119,390 raw rows, all text |
| De-duplicate | −31,994 exact duplicate rows (26.8%) |
| Fix nulls | 0 nulls or `Undefined` labels left |
| Drop impossible rows | −758 rows |
| Validate | 86,638 clean bookings |

32,752 rows (27.4%) were removed in total.

---

## Data model: one fact table, seven dimensions

| Table | Rows | Grain |
|---|---|---|
| `fact_bookings` | 86,638 | one row per booking |
| `dim_date` | 1,096 | one row per day, 2015 → 2017 |
| `dim_hotel` | 2 | City Hotel · Resort Hotel |
| `dim_country` | 178 | country code, including Unknown |
| `dim_customer` | 8 | customer type × repeated guest |
| `dim_market` | 26 | segment × distribution channel |
| `dim_room` | 73 | reserved × assigned room type |
| `dim_deal` | 11 | deposit type × meal |

Seven many-to-one relationships (`FK_fact_date` … `FK_fact_deal`). Every key is `NOT NULL`, and every row count was validated against the clean table.

![Hotel bookings star schema](Schema/Star-Schema.jpg)

*Star schema: fact_bookings connected to its seven dimensions.*

---

## The report: six pages, one question each

The report file carries six page tabs: a cover, four analysis pages, and a drill-through page. A hidden tooltip page sits behind the map. The deck says "five pages" because it counts the four analysis pages plus the drill-through.

**1 · Home.** Cover page: the project title with the ITC and DEPI logos.

![Report cover page](Screenshots/00-Report-Cover.jpg)

**2 · Bookings & Revenue Analysis.** *What do we earn, and where does it come from?*

![Hotel Bookings & Revenue Performance](Screenshots/01-Bookings-and-Revenue.jpg)
87K bookings, $34.5M revenue, 28% cancelled, 176K guests. Revenue peaks at $7.24M in August; Online TA leads at $22.3M, ahead of Offline TA/TO at $5.4M and Direct at $4.86M. City Hotel carries 53K bookings at 30% cancelled, Resort 34K at 24%. Top markets: Portugal 27K, United Kingdom 10K, France 9K. Filters: year, customer type, country search.

**3 · Cancellation Analysis.** *What do we lose, and who cancels?*

![Cancellation Analysis](Screenshots/02-Cancellation-Analysis.jpg)
24K cancelled bookings, $11.5M of lost revenue, 28% cancellation rate. Non-refundable bookings cancel at 94.7%, no-deposit at 26.9%, refundable at 24.3%. The TA/TO channel accounts for $10.4M of the loss. Cancellations peak in August (3.6K) and are lowest in January (1.0K); room type A alone accounts for 14,664 cancellations and $5.4M.

**4 · Guest & Stay Dynamics.** *Who stays, and how?*

![Guest & Stay Dynamics](Screenshots/03-Guest-and-Stay-Dynamics.jpg)
63K active bookings, 3.52 nights average stay, 2.03 guests per booking and $196 revenue per guest. 14.6% of bookings change room type, 3.6% are repeat guests, and transient guests cancel at 30.3%. Stays peak at 4.1 nights in July-August.

**5 · Lead Time & Pricing Dynamics.** *How far ahead do they book, and what do we charge?*

![Lead Time & Pricing Dynamics](Screenshots/04-Lead-Time-and-Pricing.jpg)
80 days average lead time and an ADR of $107 ($109 revenue per night). 20.6% of bookings are made within 7 days and 34.5% more than 90 days ahead. Cancellation rate climbs from 8.5% for 0-7 days out to 39.8% at 180+ days: a 4.7x gap.

**6 · Country Details.** *What does one country look like?* Right-click any country on the map to open its own page. Great Britain: 10K bookings, $4.7M revenue, 19% cancellation rate, ADR $98, average lead time 118 days. Portugal, the largest market: $9.08M revenue at a 36.4% cancellation rate.

![Country Details - GBR](Screenshots/05-Country-Details-GBR.jpg)

The hidden tooltip page reports cancellation rate and average lead time when you hover the map.

**Hidden page · Tooltip.** The hidden tooltip page: hover a country on the map and it surfaces over the report, showing that country's cancellation rate, average lead time and bookings by month.

![Tooltip](Screenshots/06-Tooltip.jpg)

---

## Headline numbers

| Metric | Value |
|---|---|
| Clean bookings | 86,638 |
| Active (non-cancelled) bookings | 62,652 |
| Revenue | $34,451,654.93 ($34.5M) |
| Cancelled bookings | 23,986 (24K) |
| Cancellation rate | 28% |
| Revenue lost to cancellations | $11,484,043 ($11.5M) |
| Guests | 176K |
| Average lead time | 80 days |
| ADR | $107 |
| Average length of stay | 3.52 nights |
| Repeat guests | 3.6% |

Every figure above was recomputed from `bookings_clean.csv` and matches the report.

---

## What the numbers say

- 28% of bookings are cancelled, and non-refundable bookings cancel at 94.7%. The loss sits in the deposit policy, not in the market mix.
- TA/TO accounts for $10.4M of the lost revenue.
- Cancellation rate climbs from 8.5% at 0-7 days out to 39.8% at 180+ days, at an 80-day average.
- City Hotel carries 53K bookings at 30% cancelled; Resort 34K at 24%.

## Recommendations

- Treat non-refundable bookings as the loss driver: reprice them or take a deposit.
- Renegotiate or rebalance the TA/TO channel behind $10.4M of the loss.
- Protect long-lead bookings with deposits, and fill the 20.6% last-minute demand.
- Grow repeat guests (3.6%) and cut room changes (14.6%) to protect the 3.5-night stay.

**Next:** longer history past August 2017, room rates, channel cost and competitor prices, a scheduled refresh published to the Power BI service, and a model that predicts which bookings will cancel. Publishing the report with a scheduled refresh comes first.

---

## Tools

Power BI Desktop · DAX · Power Query · star schema modelling · custom visuals · report filters, drill-through and tooltips · SQL Server and SSMS with T-SQL for the cleaning pipeline.

## Validation

Every check passed against the clean table:

| Check | Expected | Result |
|---|---|---|
| `dim_date` rows | 1,096 | 1,096 |
| Arrival dates missing from `dim_date` | 0 | 0 |
| `dim_hotel` / `dim_country` / `dim_customer` | 2 / 178 / 8 | 2 / 178 / 8 |
| `dim_market` / `dim_room` / `dim_deal` | 26 / 73 / 11 | 26 / 73 / 11 |
| `fact_bookings` vs `bookings_clean` | equal | 86,638 / 86,638 |
| Total revenue: fact vs clean | equal | 34,451,654.93 |
| Cancelled bookings: fact vs clean | equal | 23,986 |
| NULL keys in `fact_bookings` | 0 | 0 |
| Foreign keys in the model | 7 | 7 |

Cleaning checks: 119,390 → 86,638 rows (32,752 removed, 27.4%) · 0 NULL arrival dates · 0 illogical rows left · every stage ends with a validation query.

---

## Team

| | Member | Contribution |
|---|---|---|
| 1 | **Judy Khaled** | Team lead · Revenue Performance page · tooltip and drill-through |
| 2 | **Somaia Othman** | SQL, data cleaning and the star schema |
| 3 | **Youssef Soliman** | Cancellation Analysis page |
| 4 | **Retaj Ahmed** | Guest & Stay Dynamics page |
| 5 | **Menna Abdelwahab** | Lead Time & Pricing Dynamics page |

Supervisor: Eng. Mohamed Kharboush · ITC · DEPI Round 5 · December 2026

---

## Files in this folder

| File | What it is |
|---|---|
| `Hotel-Bookings-Analysis.pbix` | The Power BI report file: six page tabs plus a hidden tooltip page, 41 DAX measures, the star-schema model. Open it in Power BI Desktop |
| `bookings_clean.csv` | The cleaned dataset: 86,638 bookings, 38 columns (the 32 source columns plus six derived ones) |
| `Hotel-Bookings-Cleaning.sql` | T-SQL cleaning script: missing-value counts, duplicate detection, label checks, illogical rows, then the staged tables and validation queries |
| `Hotel-Bookings-Modeling.sql` | T-SQL modelling script: builds `dim_date` and the other six dimensions, `fact_bookings`, and the seven foreign keys |
| `Hotel-Bookings-Analysis-Deck.pptx` | Final 33-slide presentation deck (editable) |
| `Hotel-Bookings-Analysis-Deck.pdf` | The same deck as PDF |
| `Dashboard-One-Page-Summary.jpg` | One-page summary of the whole report: the headline numbers, the revenue and cancellation breakdowns and the findings in one view |
| `Screenshots/01-Bookings-and-Revenue.jpg` | Report page: Hotel Bookings & Revenue Performance |
| `Screenshots/02-Cancellation-Analysis.jpg` | Report page: Cancellation Analysis |
| `Screenshots/03-Guest-and-Stay-Dynamics.jpg` | Report page: Guest & Stay Dynamics |
| `Screenshots/04-Lead-Time-and-Pricing.jpg` | Report page: Lead Time & Pricing Dynamics |
| `Screenshots/05-Country-Details-GBR.jpg` | Report page: Country Details - GBR |
