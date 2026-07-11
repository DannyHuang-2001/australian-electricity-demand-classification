# Data

The analysis expects a file named `combined_demand.csv` in the repository root.
Large source and generated data files are intentionally excluded from version
control.

## Source

Australian Energy Market Operator (AEMO):
[Actual Operational Demand - Half Hourly](https://nemweb.com.au/Reports/Archive/Operational_Demand/ACTUAL_HH/)

The reference dataset combines half-hourly records from 30 March 2025 to
24 May 2025 across:

- NSW1
- QLD1
- SA1
- TAS1
- VIC1

## Required Columns

| Column | Description |
|---|---|
| `INTERVAL_DATETIME` | Half-hour interval timestamp |
| `REGIONID` | National Electricity Market region identifier |
| `OPERATIONAL_DEMAND` | Recorded operational demand in megawatts |

Review AEMO's current data terms before redistributing source files.

