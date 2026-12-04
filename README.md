# EcomeX | E-Commerce Sales Forecasting & Analytics

> **End-to-end analytics portfolio project** — Olist Brazilian marketplace data → BigQuery star schema → Python ML forecasting → executive Power BI dashboard (**EcomeX**).

[![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)](https://www.python.org/)
[![SQL](https://img.shields.io/badge/SQL-BigQuery-4285F4?logo=googlecloud&logoColor=white)](https://cloud.google.com/bigquery)
[![Power BI](https://img.shields.io/badge/Power_BI-Dashboard-F2C811?logo=powerbi&logoColor=black)](https://powerbi.microsoft.com/)
[![ML](https://img.shields.io/badge/Forecasting-SARIMA_|_Prophet_|_LSTM-EE4C2C?logo=pytorch&logoColor=white)](https://pytorch.org/)

**Skills demonstrated:** Data engineering · SQL (staging/marts) · Exploratory analysis · Time-series ML · Model evaluation · DAX / data modeling · Business storytelling  

**Dataset:** [Olist Brazilian E-Commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) · ~97K orders · R$ 15.54M revenue (2017–2018)

---

## At a Glance

| | |
|---|---|
| **Deliverable** | Production-style pipeline + **4-page** interactive dashboard (`ecom_report.pbix`) |
| **Data layers** | Bronze / Silver / Gold in BigQuery (`ecom` → `ecom_staging` → `ecom_marts`) |
| **Models** | SARIMA, Prophet, LSTM — compared on chronological train/val/test split |
| **Best model** | **LSTM** — WMAPE **29.7%** on held-out test period |
| **Documentation** | Full technical write-up in `Technical_Documentation.docx` |

---

## Business Problem

**Olist** connects thousands of sellers to buyers across Brazil. Leadership needs reliable answers to four questions — but the raw data does not make that easy.

| Challenge | Why it matters |
|-----------|----------------|
| **Fragmented source data** | Nine separate CSVs (orders, items, payments, customers, products, geo, etc.) with inconsistent types, Portuguese categories, and canceled orders mixed in |
| **No trusted KPI layer** | Finance and ops rebuild spreadsheets every month; numbers do not match across teams |
| **Limited visibility** | Hard to see which **categories**, **states**, and **payment methods** drive revenue without heavy manual work |
| **No forecast baseline** | Inventory, staffing, and marketing spend lack a data-backed revenue outlook |

**Objective:** Build a repeatable analytics stack — clean data in the warehouse, reproducible analysis in Python, and a **self-serve dashboard** — plus **forecast models** benchmarked on real out-of-sample performance (not training accuracy alone).

---

## Results

What this project produced in practice.

### Platform & analytics

- **Star schema** in BigQuery: `fact_sales` (order-line grain) + `dim_date`, `dim_customer`, `dim_product`, `dim_seller`
- **14 analytical SQL queries** for revenue trends, MoM growth, category/state splits, payment mix, and delivery KPIs
- **Python notebooks** for EDA and forecasting with reproducible outputs (`outputs/*.csv`)
- **EcomeX Power BI report** with global slicers (date, state, category) and DAX measures for KPIs

### Business metrics (dashboard, full period)

| KPI | Result |
|-----|--------|
| Total revenue | **R$ 15.54M** |
| Total orders | **97K** |
| Average order value | **R$ 160.09** |
| Revenue MoM % | **-0.01%** (flat at portfolio level; strong monthly/regional variation underneath) |

### Analytical findings

| Area | Key result |
|------|------------|
| **Growth** | Monthly revenue grew ~**4×** from Feb 2017 (~R$284K) to early 2018 (~R$1.1M+); **Nov 2017 +53% MoM** on Black Friday |
| **Categories** | Top 5 categories each hold **17–23%** share — diversified portfolio (health_beauty, watches_gifts, bed_bath_table, sports_leisure, computers_accessories) |
| **Geography** | **SP + RJ + MG ≈ 63%** of revenue; São Paulo alone ~38% |
| **Payments** | **Credit card** dominates (> R$10M); **boleto** is a material secondary channel |
| **Seasonality** | **Weekdays > weekends**; **Monday** strongest day; Black Friday **R$ 178K** in one day (top anomaly, z ≈ 10.8) |

### Machine learning (test set, ~Jul–Aug 2018)

| Model | MAE (R$) | RMSE (R$) | WMAPE (%) |
|-------|----------|-----------|-----------|
| **LSTM** | 9,862 | 12,651 | **29.7** |
| SARIMA | 10,234 | 12,738 | 30.8 |
| Prophet | 10,541 | 15,202 | 31.8 |

- Chronological **70 / 15 / 15** split; **WMAPE** used as primary selection metric  
- Forecast vs actual surfaced in Power BI via `forecast_comparison` linked to `dim_date`  
- Daily **z-score anomaly detection** exported to `anomalies_daily.csv`

---

## Recommendations

Action-oriented takeaways a stakeholder (or interviewer) can walk through.

| Priority | Recommendation | Rationale |
|----------|----------------|-----------|
| **Planning** | Report **baseline revenue** and **promo uplift** separately in exec reviews | Nov 2017 growth was largely event-driven; avoids over-planning from peak months |
| **Marketing** | Concentrate spend on **top 5 categories** and **SP / RJ / MG** first | ~63% revenue in three states; categories are balanced — no single “hero” SKU |
| **Marketing** | Cross-sell **adjacent categories** (e.g. bed/bath ↔ housewares) before long-tail niches | Long-tail SKUs have low share; cross-sell is cheaper than broad acquisition |
| **Payments** | Keep **boleto** in checkout; optimize **credit card** reliability | Card drives most revenue; boleto supports cash-flow-sensitive regions |
| **Payments** | Test **installments** on high-AOV categories (watches, computers) | `max_installments` available in `fact_sales` for deeper analysis |
| **Ops** | Staff **Monday** peaks; plan **inventory 4–6 weeks** before November | Weekday pattern + Black Friday spike are repeatable signals |
| **Forecasting** | Use **LSTM** for **monthly/quarterly** capacity planning; **retrain monthly** | ~30% WMAPE is directional, not daily-precision; models miss unseen promo spikes |
| **Forecasting** | Add a **promo calendar** feature to models | Black Friday distorts “normal” November without explicit flags |
| **Product (BI)** | Add a **Fulfillment** page: on-time delivery % by state | `delivery_time_days` / `is_late` already in mart; SQL queries ready |

**Data notes for presentations:** Early 2017 is sparse data; late 2018 drop-off is **dataset end**, not a sales collapse.

---

## Dashboard & Data Model

Interactive report: **`PowerBI/ecom_report.pbix`**

### Executive Overview

KPI cards, monthly revenue trend, top 5 categories, payment mix, and daily detail table.

<p align="center">
  <img src="PowerBI/Dashboard/Executive%20Summary.png" alt="EcomeX Executive Overview — revenue KPIs, monthly trend, top categories, payment mix" width="900"/>
</p>

### Sales Trend & Forecasting

Actual vs **SARIMA / Prophet / LSTM**, model accuracy table, revenue by weekday, units by year/quarter.

<p align="center">
  <img src="PowerBI/Dashboard/Sales%20Trend.png" alt="EcomeX Sales Trend — forecast vs actual and model metrics" width="900"/>
</p>

### Star schema (Power BI)

`fact_sales` at center; dimensions and `forecast_comparison` joined to `dim_date` for synchronized time filtering.

<p align="center">
  <img src="PowerBI/Data%20Modelling.png" alt="Power BI star schema — fact_sales and dimensions" width="700"/>
</p>

**Report pages:** Executive Overview · Sales Trend · Product Insights · Regional Analysis

---

## Solution Architecture

```
┌──────────────┐     ┌─────────────────┐     ┌─────────────────┐     ┌──────────────┐
│  Olist CSV   │ ──▶ │    BigQuery     │ ──▶ │  Python EDA/ML  │ ──▶ │   Power BI   │
│  (9 files)   │     │ staging + marts │     │ notebooks/out   │     │    EcomeX    │
└──────────────┘     └─────────────────┘     └─────────────────┘     └──────────────┘
```

| Phase | What I built |
|-------|----------------|
| **1. SQL** | `Database/schema.sql` — staging cleanup, payments rollup, geo dedupe, `fact_sales` + dims |
| **2. EDA** | `notebooks/phase2_data_analysis.ipynb` — trends, aggregates → `outputs/` |
| **3. ML** | `notebooks/phase3_forecasting.ipynb` — SARIMA grid, Prophet tuning, PyTorch LSTM walk-forward |
| **4. BI** | DAX measures, slicers, forecast table integrated into star schema |

**GCP:** `ecommerce-500921` · Region: `us-central1`

---

## Tech Stack

| Layer | Technologies |
|-------|----------------|
| Warehouse | Google BigQuery |
| Transformation | SQL (bronze → silver → gold) |
| Analysis | pandas, NumPy, Matplotlib, Seaborn, Jupyter |
| Forecasting | statsmodels, Prophet, PyTorch, scikit-learn |
| BI | Power BI Desktop, DAX, star schema modeling |


---

## Getting Started

```bash
pip install -r requirements.txt
```

1. Load CSVs to BigQuery `ecom` → run `Database/schema.sql`  
2. Export `fact_sales` → `exports/fact_sales.csv`  
3. Run `notebooks/phase2_data_analysis.ipynb` then `phase3_forecasting.ipynb`  
4. Open `PowerBI/ecom_report.pbix` in Power BI Desktop  


---
