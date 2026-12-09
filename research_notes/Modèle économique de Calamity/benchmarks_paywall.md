# Subscription benchmarks, paywall strategy and Google Play / France / EU rules (as of Dec 2026)

Main datasets used below, so the writer can weigh them:
- RevenueCat, State of Subscription Apps 2026 (SOSA 2026): 115,000+ apps, $16B+ revenue, 1B+ transactions, data year 2025. Covers iOS and Google Play. ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Adapty, State of In-App Subscriptions 2026 (SOIS 2026): 16,000+ apps, 500M transaction events, ~$3B revenue, data year 2025. ([Adapty SOIS 2026 key findings](https://adapty.io/blog/mobile-app-monetization-2026/))
- Adapty, State of Paywalls 2026: 78,000+ paywalls from 30,000+ apps, Oct 2025 to Sep 2026, App Store only (no Android). ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Caveat: the RevenueCat page is very long and my extraction ran through a summariser; it flagged a few internal inconsistencies (noted inline). Figures should be spot-checked against the PDF before being quoted publicly.

## 1. Hard paywall vs freemium: conversion, revenue per install, retention, 12-month LTV

### Takeaway
On RevenueCat's 2025 data, hard paywalls convert about 5x more downloads to paid (10.7% vs 2.1% median at day 35) and earn about 8x more revenue per install by day 60 ($3.09 vs $0.38), while year-one retention of payers is essentially the same (27% vs 28%). Freemium converts later (more conversions after week 6), but never catches up on the medians.

### Cited Findings
- Median day-35 download-to-paid: hard paywall 10.7% (top quartile above 20.0%, top 10% at 38.7%) vs freemium 2.1% (top quartile above 4.5%). RevenueCat 2026 edition, 2025 data ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Median revenue per install (RPI): day 14 hard paywall $2.32 vs freemium $0.27; day 60 hard paywall $3.09 vs freemium $0.38. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps); also summarised in [RevenueCat blog, 2026 benchmarks in 10 minutes](https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026))
- Year-one yearly-plan retention: freemium 28% vs hard paywall 27%, described as nearly identical. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Monthly realised LTV of hard-paywall apps is roughly double freemium (no exact figure in the extracted text). RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Conversion timing: hard paywalls spike on days 4 to 7 (25.7% of conversions, i.e. trial ends); freemium converts later, 22.9% of conversions at week 6+ vs 15.3% for hard paywalls. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Important definition: in RevenueCat's data, "hard paywall" includes apps that lead with a free trial (e.g. Cal AI), so it is not a pure "pay before any use" bucket ([search summary of SOSA 2026 commentary, via RevenueCat](https://www.revenuecat.com/state-of-subscription-apps))
- Same-app A/B evidence (iOS): hard paywalls (no close button) get 4.7% trial starts vs 3.2% for soft paywalls (+48%), but soft paywalls get more direct purchases (0.75% vs 0.50%, hard is -33%). Hard paywalls win on trials + direct purchases combined in 57% of apps (so soft wins in 43%). Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- 57% of hard-paywall views happen during onboarding vs 29% for other paywalls. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Health & Fitness category medians (all monetisation models mixed): D35 download-to-paid 2.9%, download-to-trial 6.9%, trial-to-paid 37.7%, D14 RPI $0.48, D60 RPI $0.66, month-1 realised LTV $24.23, year-1 realised LTV $35.64. Health & Fitness leads iOS D35 download-to-paid at 3.5%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Productivity: year-1 realised LTV $24.95 (RevenueCat 2026, [RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps)); Adapty gives Productivity the highest median 12-month LTV of any category at $46.97 (Adapty 2026, [Adapty trial vs direct](https://adapty.io/blog/free-trial-vs-direct-purchase-subscription-apps/)). The two vendors measure LTV differently, so the gap is methodological, not a contradiction to resolve.
- Reverse trial: the only number found is a vendor claim cited in RevenueCat's report (App Masters) that a post-paywall "reverse trial" lifted a freemium app's conversion from 0.4% to 4.5% ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps)). Single case, not a benchmark.
- RevenueCat's own commentary says freemium still makes sense when free users drive word of mouth, network effects or long-term brand scale ([RevenueCat SOSA 2026, via search summary](https://www.revenuecat.com/state-of-subscription-apps))

### Inferences
- The hard paywall advantage is large on revenue per install but comes mostly from trial-led hard paywalls; "hard paywall with a trial" is the reference model, not "pay before seeing anything".
- Because year-one retention of payers is the same in both models, the decision is mainly about how many installs become payers, not about payer quality. Freemium's argument has to come from elsewhere (word of mouth, store ratings, a free tier that keeps the habit going), which matters for a product whose value builds over weeks.
- For a city that grows over weeks, the 43% of same-app tests where soft paywalls won suggest testing both rather than assuming the hard paywall wins.

### Gaps
- No public split of hard vs freemium by category (Health & Fitness or Productivity) or by store (Android vs iOS) was found.
- No 12-month LTV figure split by hard vs freemium (only "monthly RLTV roughly double"). 
- Secondary summaries say RevenueCat's 2025 edition had hard-paywall D35 conversion at 12.1% (so it slipped to 10.7%); I saw this only in a search snippet and did not verify it in the 2025 report.
- No robust multi-app dataset on reverse trials was found.

## 2. Free trial vs no trial, trial length, card-upfront vs cardless, reverse trials

### Takeaway
Longer trials convert better but are a shrinking share: median trial-to-paid is 25.5% for trials of 4 days or less, 37.4% for 5 to 9 days, 35.4% for 10 to 16 days and 42.5% for 17 to 32 days (RevenueCat 2026). Short trials are cancelled fast (55.4% of 3-day trials cancelled on day 0). In Health & Fitness, trials raise 12-month LTV by about 64% vs direct buyers, but in Productivity direct buyers are worth about 14 to 16% more.

### Cited Findings
- Median trial-to-paid by length: 4 days or less 25.5%; 5 to 9 days 37.4%; 10 to 16 days 35.4%; 17 to 32 days 42.5%. RevenueCat 2026, 2025 data ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Trial length mix is moving shorter: 4 days or less went from 42.1% to 46.5% of trials year over year; 5 to 9 days fell from 43.5% to 39.9%; 17 to 32 days fell from 6.1% to 5.0%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Share of trials cancelled on day 0: 3-day 55.4%; 7-day 39.8%; 14-day 35.7%; 30-day 31.1%. 84% of 3-day and 64% of 7-day trial cancellations occur between day 0 and day 1. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Health & Fitness: 54% of trials are 5 to 9 days; 59% of apps use a mixed trial strategy and only 18.3% use no trial (lowest of any category). RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Adapty paywall data (iOS): 79% of trial starts are 1 to 3 days, 20% are 4 to 7 days; 3-day trials convert better on weekly plans, 7-day trials convert better on monthly and annual plans; 32% of trials are cancelled within 1 hour and 44% within 24 hours. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Day-one trial cancellations within 24 hours: Europe 55%, US 40%, MEA 34%. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- 66% of paywalls offer a free trial; 78% of trial paywalls pre-select the annual plan vs 48% without a trial. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Trial-to-paid, global: Adapty gives 10.9% install-to-trial and 25.6% trial-to-paid; Health & Fitness leads at 35.0%, Entertainment trails at 19.1%. Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/), figures via [Adapty report page](https://adapty.io/state-of-in-app-subscriptions-report/))
- Health & Fitness weekly plan with trial: 9.5% install-to-trial, 42.2% trial-to-paid, 67.7% first renewal. Adapty 2026 (seen in search snippet of [Adapty H&F benchmarks](https://adapty.io/blog/health-fitness-app-subscription-benchmarks/), not fetched in full). Not comparable to the blended 35.0%.
- Health & Fitness trial-to-paid by region (iOS): from 19.8% (MEA) to 33.3% (US); it converts the most trials of any category in every region; but its trial-start rate ranks last in every non-US region (Europe 2.93%). Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Trial LTV premium over direct buyers at day 380: Utilities +85.1%, Health & Fitness +63.6%, Education +50.4%, Productivity -13.7%, Lifestyle -21.2%. Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))
- Productivity 12-month LTV: trial $49.13 vs direct $56.95 (direct +16%). Adapty 2026 ([Adapty trial vs direct](https://adapty.io/blog/free-trial-vs-direct-purchase-subscription-apps/))
- Renewal: trial users renew 8 to 60% better at first renewal depending on plan; on weekly plans, first renewal is 59.2% for trial users vs 37.0% for direct buyers, and one-year retention is about 19% vs 13%. Adapty 2026 ([Adapty trial vs direct](https://adapty.io/blog/free-trial-vs-direct-purchase-subscription-apps/); [Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))
- Best paywall configuration by one-year LTV in Adapty's data: weekly $5.99 with a 3-day trial (1.5x average); worst by LTV: annual $79.99 with no trial. Adapty 2026 ([Adapty trial vs direct](https://adapty.io/blog/free-trial-vs-direct-purchase-subscription-apps/))
- Trial experiments have a 59.6% win rate for LTV uplift, the second highest experiment type after locale (62.3%). Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))

### Inferences
- For a product whose value shows over several days (Health & Fitness-like), a 7-day trial fits the data: 5 to 9 days converts far better than 3 days (37.4% vs 25.5%), Health & Fitness buyers cluster on days 4 to 7, and 7-day trials do better on annual plans. A 14-day trial does not beat 7 days on RevenueCat's medians (35.4% vs 37.4%). 30-day trials convert best per trial but delay revenue and are rare (5%).
- Europe cancels trials faster (55% within 24h vs 40% US), so a trial that shows real progress inside the first day matters more for a France/EU launch.
- If Calamity behaves more like a Productivity app (utility, monthly) than Health & Fitness (goal, annual), the trial is less clearly positive; the category the stores and users assign matters.

### Gaps
- Card-upfront vs cardless trials: no data found. On Google Play and the App Store, in-app trials go through store billing with a payment method on file, so "cardless" trials would have to be an in-app free period (that is, a reverse trial); I found no benchmark for that.
- No trial-length data split by store (Android) or by Europe/France.
- RevenueCat's trial-length conversion is not split by category in the extracted text.

## 3. Paywall placement: onboarding vs after first value vs delayed

### Takeaway
Almost all paying starts happen on day 0: Adapty finds 93% of first purchases on day 0 (iOS), 89.4% of trial starts on day 0 globally, and RevenueCat 82.1% of Health & Fitness trial starts on day 0. Onboarding paywalls convert views to paid almost 4x better than later paywalls (0.85% vs 0.23%), yet later paywalls still bring 38% of revenue. Productivity is the category with the largest share of delayed trial starts (22%).

### Cited Findings
- Onboarding paywalls convert 0.85% of views to paid vs 0.23% for later paywalls (almost 4x); about $170 vs $40 per 1,000 views. Adapty State of Paywalls 2026, App Store only ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- About 7 in 10 paywall views happen after the first session and those later paywalls generate 38% of subscription revenue; 53% of subscription revenue starts in the first session. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- 93% of first purchases happen on day 0; 60% of buyers buy on the first paywall view, another 15% on the second. Health & Fitness: 40% of buyers buy on the first view (lower than average). Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Only 4% of apps show a "second chance" paywall right after the first is closed; it converts at 0.88x the main paywall; the typical second-chance discount is 38%. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Trial starts on day 0 by category: Business 89.9%, Health & Fitness 82.1%, Gaming 81.5%, Productivity 78% (Productivity has the highest delayed-start share at 22%). RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Paid conversions on day 0: 50.6% overall, Productivity 71.9%, Education 28.5%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps)). The summariser noted the report also states "one third" in another place, so this figure needs a check.
- Trial starts on day 0: 89.4% globally (Entertainment 94.5%, Education 71.3%); days 1 to 3 hold 2.0% of trial starts, days 4 to 14 under 1.4%, days 15 to 30 under 1%, day 31+ 6.3% (Education 23.5% at day 31+). Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))
- Onboarding with a trial converts install-to-paid at 1.78% vs 0.89% for an in-app paywall with a trial. Adapty data via Airbridge summary (search snippet, not fetched) ([Airbridge, paywall structural decisions](https://www.airbridge.io/en/blog/paywall-conversion-structural-decisions))
- Multi-page onboarding paywalls converted at 12.41% vs 9.07% for single-page (+37%), on about 40 million onboarding paywall opens, excluding paywalls with zero transactions. Superwall, May 2026 ([Superwall blog](https://www.superwall.com/blog/new-postmulti-page-onboarding-paywalls-convert-37-better-than-single-page-heres-why)) (search snippet, not fetched in full)
- Case: Rizz App's two-step onboarding paywall lifted onboarding conversion by 10% (Superwall case study, [Superwall Rizz](https://superwall.com/case-studies/rizz-god)). Case: Mojo's weekly paywall on app open for free users drove 15% of new revenue; a long paywall lifted revenue 20% in Japan but failed in the US (RevenueCat 2026, [RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps)).
- Two plan lengths: apps offering two plan lengths show 67% higher conversion; but adding more products won only 53% of A/B tests; 62% of paywalls show two plans. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))

### Inferences
- A paywall that never appears in the first session gives up most of the market's paying behaviour (93% of first purchases on day 0). "After the first build" only works if that first build happens inside the onboarding session.
- The best fit for the data and for a long-progress product is probably: short onboarding that delivers a first visible result (first build, first focus minute), then the paywall in the same session, plus recurring later placements (which still make 38% of revenue).
- Productivity users start trials later more often (22% delayed), so if Calamity is perceived as productivity, later placements matter more than average.

### Gaps
- No direct dataset compares "paywall before any value" vs "paywall right after a first aha in the same session". The Adapty onboarding vs later split mixes both.
- No data found on the effect of long, personalised (quiz-style) onboarding on conversion, beyond Superwall's multi-page paywall comparison and anecdotal cases.
- No Android-specific placement data (Adapty's paywall report is App Store only).

## 4. Plan mix and prices: weekly / monthly / annual / lifetime, category medians, elasticity, Europe vs US, Android vs iOS

### Takeaway
Health & Fitness is the annual-plan category (about 60 to 68% of its revenue or subscriptions annual), with typical prices around $4.99 to $5.33 weekly, $9.99 monthly and $29.99 to $39.99 yearly. European prices now run 29 to 39% above North America. Android converts far fewer downloads to paid (RevenueCat median D35 0.9% on Google Play vs 2.6% on the App Store) even though trial-to-paid is the same (32.5% vs 32.6%), and iOS still takes about 85% of subscription revenue.

### Cited Findings
Plan mix
- Overall: weekly, monthly and annual each hold about a third of subscriptions; annual share fell from 41.4% to 33.6% year over year; about one in four apps offer a lifetime plan. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- By revenue (Adapty): weekly rose from 43.3% (2023) to 55.5% (2025) of app revenue; monthly fell from 21.1% to 11.7%; annual fell from 29.2% to 22.5%. Health & Fitness is the only category where annual dominates: 60.6% of revenue in 2025 (51% in 2023). Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))
- Health & Fitness: 62% of revenue from annual plans; 20% of Health & Fitness apps sell a lifetime plan (highest category share). Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- RevenueCat Health & Fitness: 68% of subscriptions annual; Productivity: 77% monthly. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps)). Conflict: a second pass over the same page produced "Health & Fitness 68% monthly / Productivity 77% yearly"; the annual-dominant reading for Health & Fitness matches both Adapty reports, so the first reading is more likely correct, but check the PDF.
- Health & Fitness paywalls: 60% show two plans (highest), and annual plans are displayed most often. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))

Prices
- RevenueCat overall medians: yearly $34.80 (up from $31.60), monthly $8 (up from $7), weekly $5 to $5.90; most common price points $5 weekly, $10 monthly, $30 yearly; P90 yearly up to $90. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Health & Fitness medians: weekly $4.99, monthly $9.99, yearly clustering at $39.94 (i.e. $39.99 tier). RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Health & Fitness typical prices in Adapty's paywall data: $5.33/week and $29.99/year, the lowest of 8 categories. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Typical app overall: $6.99/week, $9.99/month, $39.99/year; Europe median $8.06/week, $11.55/month, $40.88/year. Lifetime typically costs about 1.3x the annual plan and is 5.6% of revenue for apps that sell it. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Europe vs North America monthly price: $15.25 vs $10.95 (39% gap in 2025, up from 6% in 2023); European prices 29 to 39% above North America across billing periods. Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/)). Note RevenueCat shows a much smaller gap (yearly NA $39.99 vs Western Europe $39.44; weekly WE $7.03 vs NA $6.99) ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps)); the two datasets disagree on the size of the European price premium.
- Annual price display: 62% of paywalls show the full yearly amount, 24% a monthly breakdown, 4% a weekly price. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/)). Google Play lists "annual plans that prominently display a monthly price" as a policy violation (see section 6).

Price elasticity
- By price tier (RevenueCat 2026): high tier D35 download-to-paid 2.8%, download-to-trial 8.9%, month-1 RLTV $35.89, year-1 RLTV $62.19; mid tier 2.0% / 5.4% / $15.78 / $28.75; low tier 1.4% / 4.4% / $6.67 / $10.69. Higher-priced apps convert more, not less (selection effect, not a causal elasticity) ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- First annual renewal by price tier: low 37%, mid 27%, high 24%. Refund rate by price tier: low 2.7%, mid 3.9%, high 4.5%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Price increases account for 0.5% or less of cancellations. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Discounts: up to 30% off keeps 90% of full-price six-month revenue; 31 to 60% off keeps 70%; over 60% off keeps 46%. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Price experiments win 45.5% of the time for LTV, with a 28.3% conversion uplift when they do. Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))

Europe vs North America
- Western Europe vs North America (RevenueCat 2026): D35 download-to-paid 2.0% vs 2.6% (2.8% in another section); D14 RPI $0.25 vs $0.38; D60 RPI $0.33 vs $0.55; trial-to-paid 29.7% vs 34.2%; download-to-trial 5.0% vs 7.1%; year-1 RLTV about $25 to $26.64 vs $26.07 to $32 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- First renewal: weekly NA 55% vs Western Europe 42%; monthly 55% both; yearly NA 26% vs WE 28%. Plan mix: NA 36% monthly / 40% yearly; WE 41% monthly / 35% yearly. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Median view-to-paid at 30 days (iOS): US 2.75%, Europe 1.38%; but Europe improved +18% from FY24 to FY26 while the US fell 14%; US-to-Europe gap narrowed from 2.7x to 2x. Adapty State of Paywalls 2026 ([Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/))
- Install-to-trial: 14.5% in North America vs 7.6 to 10.2% elsewhere. Annual retention at day 380: Europe 21.3%, North America 20.0%. Adapty 2026 ([Adapty trial vs direct](https://adapty.io/blog/free-trial-vs-direct-purchase-subscription-apps/); [Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))

Android vs iOS
- Median D35 download-to-paid: App Store 2.6% vs Google Play 0.9%. Trial-to-paid: App Store 32.6% vs Google Play 32.5%. Year-1 realised LTV: App Store $23.38 vs Google Play $21.62. D60 RPI: App Store $0.42 vs Google Play $0.16 (one section) or $0.23 (summary); inconsistent in the source. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- First renewal: Google Play leads on monthly (+3.5 pts) and annual (+7.6 pts); iOS leads on weekly (+4.4 pts). Intro offers used on 72.9% of Play subscriptions vs 41.2% on the App Store. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Billing errors (involuntary churn) are 32.2% of cancellations on Google Play vs 15.2% on the App Store (another section says about 31% vs 14%). RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- New subscription app launches: about 77% iOS (up from 67% in 2023); Android launches grew from about 700 to 3,300 per month. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Android has about 70% of global mobile users but 15.25% of subscription revenue (iOS 84.75%); revenue per subscriber on iOS is about 5.5x Android. Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))

### Inferences
- Health & Fitness anchor for a price grid: annual around 30 to 40 USD (in euros, likely 29.99 to 39.99 EUR), monthly around 9.99, weekly around 5. Europe can carry prices at or above US levels per Adapty.
- On Android, plan for roughly a third of iOS's download-to-paid rate: the gap is at trial start or purchase, not at trial-to-paid. Once on a trial, Android users convert like iOS users and renew annual plans better.
- Billing errors are about a third of Play cancellations, so Play's grace period / account hold and payment-fix prompts matter more on Android than on iOS.
- Weekly plans dominate revenue market-wide but not in Health & Fitness, and weekly plans have very poor long retention (see section 5). For a weeks-to-months product with "no aggressive monetisation" ethics, annual + monthly (two plans) fits the category norm.

### Gaps
- No Productivity median prices were in the extracted RevenueCat text.
- No France-specific prices or conversion rates were found; only "Western Europe" or "Europe".
- No price elasticity study (same app, randomised prices) with category splits; only tier comparisons and discount retention.
- No Android-specific price medians.

## 5. Churn, refunds, trial cancellations; behaviour-change apps

### Takeaway
Long retention is weak for all short plans: year-one retention is about 1 to 2% for weekly, 6 to 14% for monthly and 20 to 40% for yearly plans (RevenueCat 2026). Health & Fitness has the lowest first-renewal retention in Adapty's data (30.3%). Refunds run around 3 to 5% (Productivity highest at 4.7%). On Google Play, 26 to 40% of cancellations cite "not enough usage", which is the risk for an app whose success means less phone use.

### Cited Findings
- Retention at 12 months: weekly 1 to 2%; monthly 6 to 14%; yearly 20 to 40% (Travel leads yearly at 39%, Productivity lags at 23%). Year-one change 2023 to 2024: yearly 31% to 28%, monthly 10% to 8%, weekly 1.7% to 1.2%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Retention at 6 months: weekly 3 to 6% (key takeaway) or 5 to 15% (benchmark table); monthly median 14 to 26%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Annual plan first renewal: 23 to 40% median by category (Productivity lowest at 23%, Business highest at 40%); second renewal 44 to 64%; third 56 to 70%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Active renewal rate (share of active subscribers with auto-renew on), yearly: overall 83.4%, Health & Fitness 86.4%, Productivity 85.6%; monthly: overall 39.2%, Productivity 28.2%; weekly overall 18.7%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Month 1 accounts for 35% of annual-plan cancellations; month 12 shows an uptick of 9 to 14%. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Google Play cancellation survey reasons: "cost related" 25 to 45%, "not enough usage" 26 to 40%; Productivity has the highest cost-related share (44%). RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Productivity monthly reactivation rate 36% (highest category). RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- First-renewal retention by category (Adapty): Utilities 58.1% highest, Health & Fitness 30.3% lowest. Adapty SOIS 2026 ([Adapty SOIS 2026](https://adapty.io/blog/mobile-app-monetization-2026/))
- Refund rates: Productivity 4.7% median (highest category), Travel 2.5% (lowest); North America 3.4%, India/SEA 7.7%; AI apps 4.2% vs non-AI 3.5%. Health & Fitness and Western Europe refund rates not in the extracted text. RevenueCat 2026 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Trial refund rates: APAC 5.3%, MEA 3.1%; refunds reach up to 14% of subscription revenue in the worst category-region combinations. Adapty 2026 ([Adapty trial vs direct](https://adapty.io/blog/free-trial-vs-direct-purchase-subscription-apps/))
- Trial cancellations: see section 2 (55.4% of 3-day trials cancelled on day 0; 44% of trials cancelled within 24 hours on iOS; Europe 55% within 24 hours).

### Inferences
- An annual plan is the only plan type with meaningful one-year retention (20 to 40%), which fits a city that grows over months; monthly plans for a "habit fixed, I can stop" product risk the Productivity pattern (low renewal, high cost-sensitivity, but high reactivation).
- "Not enough usage" is a top cancellation reason on Play; for a behaviour-change app, success (less scrolling) could look like low usage. The product should make the city itself the reason to keep paying, rather than the blocking.
- The 36% reactivation in Productivity suggests win-back offers are worth planning for users who leave after the habit is fixed.

### Gaps
- No dataset or report on "behaviour change" apps where success reduces need (quit-smoking, screen-time, habit apps) was found. No public churn data for screen-time apps (e.g. Opal, one sec) was found in this pass.
- No Health & Fitness refund rate and no Europe or France refund rate in the extracted text.
- No Android-specific churn by category.

## 6. Rules: Google Play, France and EU

### Takeaway
Google Play allows a required subscription (hard paywall) but demands full disclosure (price, period, renewal, trial conversion date, how to cancel), an easy online cancellation, and a visible dismiss when the app is usable without paying; since 30 June 2026 the subscription fee in the EEA, UK and US is 10% + 5% billing fee (15% total). France has required an online "résilier" function since 1 June 2023 (fines up to 15,000 EUR / 75,000 EUR). The EU withdrawal button applies since 19 June 2026. The Digital Fairness Act, proposed 11 November 2026, would add trial-to-paid reminders, conscious renewal choices and a ban list of dark patterns, but is still a proposal.

### Cited Findings
Google Play
- Subscriptions policy: you must be transparent about offer terms, cost, billing frequency, auto-renewal, and "whether the app requires a subscription", without extra steps; benefits must be truthful. ([Google Play Console Help, Subscriptions policy](https://support.google.com/googleplay/android-developer/answer/9900533), no last-updated date shown, read Dec 2026)
- Free trials and intro offers: before enrolment, describe duration, pricing and accessible content; tell users "how and when a free trial will convert to a paid subscription" and how to cancel before conversion. ([Google Play Subscriptions policy](https://support.google.com/googleplay/android-developer/answer/9900533)); same rules first introduced with a 16 June 2020 compliance deadline ([Android Developers Blog, April 2020](https://android-developers.googleblog.com/2020/04/building-user-trust-through-more.html))
- Cancellation: apps must explain how to manage or cancel and provide "an easy-to-use, online method to cancel the subscription"; linking to Google Play's subscription center is acceptable. Cancellation usually takes effect at the end of the paid period, without a refund for that period, though some regions allow immediate cancellation with prorated refund. ([Google Play Subscriptions policy](https://support.google.com/googleplay/android-developer/answer/9900533))
- Listed violations include: dismiss button missing or not clearly visible; promotions that do not show users can access content without subscribing (when they can); annual plans that prominently display a monthly price; auto-renewing plans that do not clearly say they renew; incomplete localisation of price or terms; SKU names describing a paid plan as "free"; flows where repeated taps can trigger a subscription; benefits that drop to negligible after the first period. ([Google Play Subscriptions policy](https://support.google.com/googleplay/android-developer/answer/9900533))
- "Subscriptions must provide sustained or recurring value"; one-time benefits should be in-app products, not subscriptions. ([Google Play Subscriptions policy](https://support.google.com/googleplay/android-developer/answer/9900533))
- An upcoming policy change on subscriptions with ongoing eligibility-based discounts takes effect 27 January 2027 (details not extracted). ([Google Play Subscriptions policy](https://support.google.com/googleplay/android-developer/answer/9900533))
- Service fees, auto-renewing subscriptions: in Australia, EEA, Japan, UK and US, 10% + 5% billing fee for new and existing installs; other markets 15% regardless of revenue. New structure effective 30 June 2026 in the EEA, UK and US, 30 September 2026 in Australia and Japan. In the EEA, developers may steer users to outside offers and may offer alternative billing, under program rules. ([Google Play Console Help, Service fees](https://support.google.com/googleplay/android-developer/answer/112622))
- One-time digital goods (e.g. a lifetime unlock) in those regions: 20% + 5% billing fee on the first $1M for new installs (25% + 5% for existing installs), lower in some programs. ([Google Play Service fees](https://support.google.com/googleplay/android-developer/answer/112622))

France
- "Résiliation en trois clics": article L. 215-1-1 of the Code de la consommation, created by the law of 16 August 2022 on purchasing power, in force since 1 June 2023; applies to professionals who let consumers subscribe online, including through an application; decree no. 2023-417 of 31 May 2023 added articles D. 215-1 to D. 215-3; the button must carry a clear label such as "résilier votre contrat". ([service-public.gouv.fr, Contrat en ligne](https://www.service-public.gouv.fr/particuliers/actualites/A16599); [INC, résilier en quelques clics](https://www.inc-conso.fr/content/vous-pouvez-resilier-votre-contrat-dabonnement-en-quelques-clics)). Seen through search summaries; verify text on Légifrance.
- Sanctions under article L. 241-3-1: administrative fine up to 15,000 EUR for an individual and 75,000 EUR for a company. ([INC](https://www.inc-conso.fr/content/vous-pouvez-resilier-votre-contrat-dabonnement-en-quelques-clics); [Selectra](https://selectra.info/finance/actualites/marche/bouton-resiliation-absent-amende-recours)). Sources differ on whether the cap is per breach.
- The button speeds up cancellation but does not remove a commitment period the consumer accepted. ([Victoris Avocat](https://www.victorisavocat.com/blog/abonnement-consommateur-reconduction-tacite-resiliation-trois-clics), search summary)
- Right of withdrawal for distance purchases: 14 calendar days, with exceptions, articles L. 221-18 to L. 221-28 and R. 221-3 of the Code de la consommation. ([service-public.gouv.fr F10485](https://www.service-public.gouv.fr/particuliers/vosdroits/F10485))
- ECC-Net notes both Germany and France already mandate a clear, accessible "cancel button" on sites offering subscriptions and calls for EU harmonisation. ([ECC-Net report](https://www.eccnet.eu/media/990/download))

EU
- Withdrawal button: Article 11a, inserted into the Consumer Rights Directive 2011/83/EU by Directive (EU) 2023/2673, requires a withdrawal function for distance contracts concluded via an online interface (websites and apps, including subscriptions and digital services), applicable from 19 June 2026; it also reaches non-EU traders targeting EU consumers. Law-firm commentary differs on whether a two-step confirmation is required. ([Hogan Lovells](https://www.hoganlovells.com/en/publications/eu-consumer-protection-law-update-new-mandatory-withdrawal-button-what-online-traders-need-to-know); [Crowell](https://www.crowell.com/en/insights/client-alerts/from-checkout-to-opt-out-the-eu-withdrawal-button-is-here-what-e-commerce-businesses-need-to-know); [GT Law, May 2026](https://www.gtlaw.com/en/insights/2026/5/eu-consumer-law-new-withdrawal-button-requirements-for-online-contracts); [Chambers, three months in](https://chambers.com/articles/three-months-into-the-eu-withdrawal-button-regime-operational-impacts-for-online-traders))
- Digital Fairness Act: proposed by the Commission on 11 November 2026 as a Regulation (COM(2026) 1100 final, procedure 2026/0356(COD)), replacing the Unfair Commercial Practices Directive; covers dark patterns, addictive design, influencer marketing and some video game monetisation; still a proposal. ([Wikipedia, Digital Fairness Act](https://en.wikipedia.org/wiki/Digital_Fairness_Act); [EUR-Lex proposal](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:52026PC1100))
- DFA subscription content per press: subscriptions "must also be easier to cancel"; "consumers would receive reminders before free trials turn into paid subscriptions"; "automatic renewals would require a conscious choice rather than being a forgotten obligation"; option to disable addictive design features such as endless scroll and autoplay; restrictions on loot boxes and practices pushing children to overspend; clearer virtual currency conversion. ([Euronews, 11 Nov 2026](https://www.euronews.com/2026/11/11/eu-targets-subscription-traps-addictive-design-and-hidden-fees-with-new-digital-rules))
- DFA dark patterns: Annex I would list ten practices unfair in all circumstances; press names fabricated urgency or fake scarcity, false exclusivity, repeated re-prompting, and friction that makes refusing or withdrawing harder than accepting. ([Axeptio](https://www.axept.io/blog/digital-fairness-act-dark-patterns); [dr-dsgvo](https://dr-dsgvo.de/digital-fairness-act-dark-patterns-en/)), from search summaries; one analysis relied on a leaked draft, so the exact list needs checking against EUR-Lex.
- Other reported DFA items (press, unverified against the text): a labelled online cancellation button, access to a human in customer service, express consent before a trial converts, and a cap of one month on cancellation notice for auto-renewed subscriptions. ([Digital Fairness Act overviews, search summaries](https://www.techrepublic.com/article/news-eu-digital-fairness-subscription-traps-emea/))
- Enforcement: under a parallel revision of the Consumer Protection Cooperation Regulation, fines could reach 6% of annual global turnover; non-EU firms would need an EU legal representative. MEPs began debating on 1 December 2026; no adoption date set. ([Euronews](https://www.euronews.com/2026/11/11/eu-targets-subscription-traps-addictive-design-and-hidden-fees-with-new-digital-rules); [Continental Brief](https://continentalbrief.org/policy/digital-fairness-act-proposal-november-2026))
- DSA Article 25 bans dark patterns only for "online platforms" (narrow scope that excludes many online traders), with an exclusion clause where the UCPD already applies; academics call it vaguer than the UCPD. ([Cambridge analysis](https://www.cambridge.org/core/product/B2C04326235DD360A456762AEB5BAB76/core-reader))

### Inferences
- A hard paywall is allowed on Google Play if the store listing and paywall clearly say a subscription is required; if any part of Calamity is usable for free, the paywall must have a clearly visible close button.
- Showing an annual price mainly as "x EUR per month" is explicitly listed as a Play violation; show the full yearly amount first.
- Calamity sells on Google Play with Play Billing, so cancellation goes through Play's subscription center; a visible in-app "Résilier" link to it is the safest reading of both Play's "easy online cancellation" rule and the French L. 215-1-1 / EU withdrawal-button rules. Whether store-billed subscriptions fall under the developer's own French "résiliation" obligation was not confirmed.
- With the DFA likely to require trial-end reminders and bar friction or re-prompting dark patterns, designing now for a pre-conversion reminder, a single clear paywall per session, and no "lose your city if you leave" pressure would avoid rework.
- Net fee on subscriptions: 15% in the EEA, UK and US (10% + 5%), so take-home on a 29.99 EUR annual plan is roughly 29.99 / 1.20 (French VAT) x 0.85, about 21 EUR before tax; VAT handling by Google not verified here.

### Gaps
- Google Play grace period and account hold rules (lengths, defaults) were not fetched; they matter given 32% of Play cancellations are billing errors.
- No source found that specifically addresses "holding user progress hostage" (e.g. locking a user's built city behind a paywall after a trial) under French or EU law; the closest are the DFA's planned dark-pattern list and Play's "benefits that drop to negligible after the first period" violation.
- The 2019 Omnibus Directive (prior-price rule for announced discounts, transparency on personalised pricing) and the Commission's 2021 UCPD guidance on dark patterns were not covered by fetched sources.
- Whether the digital-content exception to the 14-day withdrawal right (with express consent and waiver) applies to app subscriptions bought through Google Play was not confirmed in a fetched source.
- The DFA official annex list and article numbers were not read directly; EUR-Lex text should be checked.
