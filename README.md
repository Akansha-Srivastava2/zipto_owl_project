🌙 Zippto Night Owl

Do midnight deliveries build a habit, or burn cash?

Zippto, a 10-minute grocery app, launched 00:00–04:00 IST delivery in 4 cities on 28 Sep 2026 and waived the delivery fee for a random half of users. This project studies 16 weeks of orders (3 Aug to 22 Nov 2026).

👉 Open the live dashboard
Key findings
🌃 Night is 16.89% of orders since launch.
🔁 85.72% of night customers ordered at night 2 or more times.
🚚 Free delivery: +14.85% night orders per assigned user.
🛒 Night baskets are smaller: ₹475 vs ₹575 in the day.
⏱️ Night is more often on time: 80.31% vs 66.58%.
↩️ Night refunds are higher: 2.72% vs 1.81%.
💰 Profitability is still open: contribution margin needs the cost sheet.
Deliverables
Live dashboard- https://akansha-srivastava2.github.io/zipto_owl_project/
Report- https://github.com/Akansha-Srivastava2/zipto_owl_project/blob/main/night_delivery_report%20(1).pdf
SQL queries- [https://github.com/akansha-srivastava2/zipto_owl_project/blob/main/zippto_queries.sql](https://github.com/Akansha-Srivastava2/zipto_owl_project/blob/main/zippto_queries.sql)
Answers to the 12 questions
#	Question	Answer
1	Delivered orders after cleaning	316,981
2	Net GMV by city since launch (INR)	Bengaluru 32.12M, Mumbai 29.16M, Gurugram 17.02M, Hyderabad 16.82M
3	Night share of orders	16.89%
4	AOV night / day (INR)	475.08 / 575.30
5	On-time night / day	80.31% / 66.58%
6	Contribution margin per order night / day	Pending cost sheet
7	Most negative night margin city	Pending cost sheet
8	Night repeat rate	85.72%
9	Refund rate night / day	2.72% / 1.81%
10	Duplicate rows removed	3,702
11	Raw rows in UTC	102,224
12	Night orders per user, free delivery vs control	0.7467 vs 0.6501 (+14.85%)
Data cleaning
Issue	Fix
Test orders	Removed rows with is_test = True
3,702 duplicate rows	Kept one row per order_id
City spellings (Bombay, BLR, Gurgaon, Hyd)	Mapped to 4 city names
102,224 UTC timestamps	Converted to IST (+5:30)
Refunds stored as separate -R rows	Joined back to the original order
Tools

DuckDB SQL for analysis; HTML, CSS and JavaScript for the dashboard; GitHub Pages for hosting.

Run the queries

Put the dataset CSV files in the same folder as zippto_queries.sql, then run it in DuckDB.
