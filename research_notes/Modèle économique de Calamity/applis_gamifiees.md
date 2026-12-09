# How gamified focus, habit and wellness apps make money (state as of Dec 2026)

Notes on sources: most prices come from third-party price trackers and review sites because the Apple App Store blocked direct fetches (HTTP 429) during this research. Revenue trackers disagree a lot: AppMagic reports gross player spending, Appfigures reports net of store fees, Sensor Tower snapshots are partial. Each figure below names its tracker and date.

## 1. Models, prices, trials and free vs paid, app by app

### Takeaway
The dominant model in late 2026 is "free core + subscription" (Finch, Forest since Dec 2025, Habitica, Pokémon Sleep, Fabulous, Plant Nanny, Tide), often with a lifetime option added by small indies (Focus Plant, Focus Friend, Focus Kingdom). Pure one-time models survive only in small apps (Study Bunny, with ads). Forest, the reference app, abandoned its paid-upfront iOS model and its one-time Pro in December 2025 in favour of a Forest Plus subscription.

### Cited Findings

**Forest (Seekrtech, Taiwan)**
- Launched 2014 as a paid app. In December 2025 Seekrtech moved to a free download supported by a "Forest Plus" subscription; core features stay free. ([Wikipedia, citing the App Store listing](https://en.wikipedia.org/wiki/Forest_(application)))
- Official FAQ: "Forest Pro is no longer available for purchase on any platform." Existing Pro owners keep their status. Free tier includes the timer, Deep Focus, Plant Together, Focus Tags, Focus Challenge, basic analytics, with "occasional ads (never during active focus sessions)". Plus adds custom allowlists, focus pauses, all tree species, full soundscapes, a 3x coin boost, VIP events, no ads. Free users cannot redeem real trees; Pro and Plus accounts can plant up to 5 real trees each. Plus price "varies by region and platform", free Plus trial (length not stated). On cancel, Plus stays active to the end of the billing period, then the account "returns to Free". ([forestapp.cc official llms-full.txt](https://forestapp.cc/llms-full.txt))
- Forest Plus price: US $5.99/month "Early Bird", Germany €6.99/month "Early Bird" (date not shown, page © 2026). ([appstoreprice.org](https://appstoreprice.org/en/apps/866450515))
- Annual Plus reported at $32.49 to $35.99 (Early Bird) on the US App Store, around Sept 2026; secondary sites only, not verified on the store. ([getfaithlock](https://www.getfaithlock.com/resources/forest-vs-flora); [unlearnskill](https://unlearnskill.com/blog/how-much-does-forest-focus-app-cost); [illuminationdevelopment](https://illuminationdevelopment.com/costs/is-forest-free))
- Old model (now stale but still repeated by many 2026 review sites): $3.99 one-time on iOS; free with ads on Android, $1.99 to remove ads / unlock Pro. ([Declutter The Mind, July 2026, outdated on this point](https://declutterthemind.com/blog/best-apps-for-focus))
- A Reddit thread from January 2025 titled "All users can purchase Plus exclusive trees and..." suggests a Plus tier already coexisted with Pro before the full switch; exact timeline unclear. ([Reddit mirror](https://axebps-redlib.hf.space/r/forestapp/comments/1i0c48a/all_users_can_purchase_plus_exclusive_trees_and))
- 2019 criticism (Mashable): virtual coin awards are not "very large unless you pay for in-app extras". ([Wikipedia, citing Mashable 2019-05-02](https://en.wikipedia.org/wiki/Forest_(application)))

**Flora (AppFinca, Taiwan)**
- Free, no paid tier, no ads; only "a couple of small scenic tour purchases". Optional "Flora Price" is a self-chosen cash stake, not a Flora revenue line. iOS 4.76 from 82,000 US ratings; Android launched June 2025, still small; 84,500+ real trees via Trees for the Future (Aug 2026). ([Focus Dog magazine, Aug 20 2026, written by a competitor](https://focusdog.app/magazine/best-focus-pet-apps/)); free with optional tours also per ([soothfy](https://soothfy.com/blog-post/flora-focus-app-alternatives-2026))
- Warning: an App Store listing with "Flora Yearly Premium $29.99 / Flora Plus Annual $59.99" belongs to a different app, "Flora - Plant ID & Diagnosis", not the focus app. ([App Store](https://apps.apple.com/us/app/flora-plant-care-identifier/id1556133160))

**Focus Kingdom (Sainath Latkar, solo indie, 2026)**: closest concept to Calamity
- "Turns your real-life focus into a thriving virtual empire"; each session earns buildings, units or terrain; leaving the app stops workers and "buildings may crumble". Described on Product Hunt as "Clash of Clans but for tracking focus". Freemium, 2026 launch. ([Product Hunt](https://www.producthunt.com/products/focus-kingdom-app); [PeerPush](https://peerpush.com/p/focus-kingdom); [AlternativeTo](https://alternativeto.net/software/focus-kingdom/about/))
- App Store Mexico IAP: Weekly Plus MX$19, Monthly Plus MX$89, Plus Yearly MX$499. Version 1.0.119 (21 Oct, 2026) added "a one-time payment for lifetime access" (price not shown). Version 1.0.108 (1 Jul) added accounts, allies and "focus wars". Not enough ratings to show a score. ([App Store MX](https://apps.apple.com/mx/app/focus-kingdom/id6762085398))

**Finch: Self-Care Pet (Finch Care PBC, US)**
- Free core loop (raise the bird, daily goals, mood check-ins, reflections, breathing). Plus adds extra customisation, more shop item slots, more soundscape and breathing durations; some focus timer durations locked to Plus. ([Sparrow Apps, Apr 1 2026](https://blog.sparrowapps.io/p/finch-how-a-self-care-app-hit-30m-arr-without-vc-money); [Focus Dog, Aug 2026](https://focusdog.app/magazine/best-focus-pet-apps/))
- Finch Plus 1 month: US $9.99, Germany €9.99 (undated, © 2026). Other products: Finch Plus 1Y, Guardian Program 1M, Finch Plus 1Y Guardian Program, Finch Family Plan 1Y. ([appstoreprice.org](https://appstoreprice.org/en/apps/1528595748))
- US App Store IAP list shows Finch Plus at $5.99, $9.99, $34.99, $39.99, $41.99, $49.99, $59.99, $69.99 plus "Guardian Program" $7.99, which suggests heavy price testing (Adapty's inference). Paywall screenshots captured Feb 2022 to Jul 2026. ([Adapty paywall library](https://adapty.io/paywall-library/finch/)); annual reported at $39.99 to $79.99 ([Sparrow Apps](https://blog.sparrowapps.io/p/finch-how-a-self-care-app-hit-30m-arr-without-vc-money)); company described Plus as about $40/year in early 2023 ([Review Rounds](https://review-rounds.com/finch-business-model-bootstrapped-self-care-pet-app/))
- Trials: a "3-Day Free Plus Trial" that "ends automatically, no subscription", and a 7-day trial that converts unless cancelled. Cancelling ends Plus at the end of the billing cycle and drops the user to the free app. ([recurdash, quoting Finch policy](https://recurdash.com/guides/how-to-cancel-finch))

**Habitica (HabitRPG Inc.)**
- "Can be fully enjoyed for free". US App Store: 1-month subscription $4.99, 12-month $47.99; gems 4 for $0.99, 21 for $4.99, 84 for $19.99. ([App Store US](https://apps.apple.com/us/app/habitica-gamified-taskmanager/id994882113); [toolradar, read Oct 2 2026](https://toolradar.com/tools/habitica/pricing))
- Subscribers get exclusive monthly "mystery items" and the ability to buy gems with gold; players complain that gems are hard to earn without a subscription. ([choosingtherapy review](https://www.choosingtherapy.com/?p=35258); [App Store reviews](https://apple.co/3WJokY5))

**Fabulous (TheFabulous, France)**
- Subscription app; Adapty lists annual "Premium" prices from $16.99 to $59.99 and a "Fabulous Annual Subscription" at $49.99; no confirmed current 2026 price. ([Adapty](https://adapty.io/paywall-library/fabulous-daily-habit-tracker/))
- Users report a 7-day trial followed by an emailed 30-day trial offer that did not register, then a $39.99 yearly charge. ([justuseapp](https://justuseapp.com/en/app/1203637303/fabulous-daily-routine-planner/reviews); [appsupports](https://appsupports.co/1203637303/fabulous-daily-habit-tracker/negative-reviews); [PissedConsumer](https://www.pissedconsumer.com/fabulous/RT-F.html))

**Pokémon Sleep (The Pokémon Company / Select Button)**
- Free to play. Premium Pass: US $9.99/month or $49.99 for 6 months, 14-day free trial for new subscribers; benefits include sleep diary, Premium Exchange shop, daily Sleep Points, monthly rewards. ([pokedaily](https://pokedaily.net/games/sleep/); [Game8](https://game8.co/games/Pokemon-Sleep/archives/419467))
- Premium Pass 1: US $9.99, Germany €9.99, UK £7.99 (undated). ([appstoreprice.org](https://appstoreprice.org/en/apps/1579464667))

**Pikmin Bloom (Niantic, Scopely since 2025)**
- Free to play; revenue drivers: Event Premium Pass (2023), Mystery Boxes (loot-box like), Community Day tickets and bundles, coin bundles shrunk in 2024, paid real-world events (Tokyo, 10,000+ attendees, special décor and Mii costumes), web shop since Aug 2024. ([PocketGamer.biz, Dec 2 2025](https://www.pocketgamer.biz/pikmin-bloom-hits-100m-after-four-years-as-2025-becomes-its-best-year-yet/))

**Plant Nanny (SPARKFUL, Taiwan)**
- Free, 10 IAPs from $1.99 to $69.99: monthly $7.99, 6 months $44.99, annual $69.99 (May 2026). ([App Pricing Lab](https://apppricinglab.com/app/apple/1424178757)); another review lists $3.99/month or $69.99/year ([habitbox](https://habitbox.app/blog/water-tracker-app))

**Study Bunny (Calvin Tam)**
- Free with ads, one-off purchases only, no subscription: coin packs from $0.99, ad removal bundled into a $14.99 tier; "carrots" earned from ads, capped at 10/day. Android 4.6 (95,000+ reviews), iOS 4.70 (21,000 ratings). ([Focus Dog, Aug 2026](https://focusdog.app/magazine/best-focus-pet-apps/); [awesome-time-tracking](https://github.com/ever-works/awesome-time-tracking/blob/develop/details/study-bunny.md)); a third source claims a $3-5/month premium, likely wrong ([toolfinder](https://toolfinder.com/best/study-timer-apps))

**Focus Plant (Shikudo)**
- Free; monthly subscription $4.99; "Focus Passport Lifetime Upgrade 2" $69.99 on the App Store. 1M+ Play installs. ([mwm.ai App Store data](https://mwm.ai/apps/focus-plant-forest-phone-lock/1459096306); [App Store MD](https://apps.apple.com/md/app/focus-plant-forest-app-blocker/id1459096306))

**Tide (Moreless)**
- Tide Plus about $11.99/month or $59.99/year; a 2026 source gives a garbled range ($54.99 to $59.99/year). No lifetime found. ([mindomax](https://www.mindomax.com/best-focus-apps-for-studying))

**Focus Friend (Hank Green, Aug 2025)**
- Free, no ads; monetised by IAP: bean skins (e.g. "Hank Bean" or "John Bean" at $5.99 each) and a Pro tier sold monthly (reported $1.99/month), yearly, or as a one-off lifetime unlock. ([Yahoo Tech / Business Insider](https://tech.yahoo.com/apps/articles/hank-greens-focus-friend-unseated-170918601.html); [Focus Dog](https://focusdog.app/magazine/best-focus-pet-apps/))

### Inferences
- Android vs iOS split (paid on iOS, freemium on Android) is no longer the Forest model in 2026; it was a 2014-2025 legacy. No other app in the set uses a different model per store.
- EUR prices mostly mirror USD numerically (Finch $9.99 = €9.99; Pokémon Sleep $9.99 = €9.99) or sit slightly above (Forest $5.99 vs €6.99), so a French launch should expect store tiers like €4.99 / €9.99 rather than currency-converted prices.
- Focus Kingdom's yearly MX$499 is roughly US$25-28 at 2026 exchange rates (my estimate, not a store price). It is the most direct concept competitor to Calamity found (empire builder + buildings crumble on distraction), still tiny (no ratings in MX).

### Gaps
- No direct App Store or Play Store page could be read (429 rate limit), so Forest annual, Finch annual, and all French (EUR) prices are unverified; only Germany EUR prices were found.
- Focus Kingdom lifetime price, free vs paid split and trial terms not shown.
- Pokémon Sleep diamond (gem) packs and their share of revenue not found.
- No Bloom-type app ("Bloom" habit app) pricing found; Tide lifetime not found.

## 2. Revenue, downloads and growth stories

### Takeaway
The two biggest earners are IP-backed free-to-play games with event passes (Pokémon Sleep ~$235M gross in 3 years, Pikmin Bloom ~$139M gross lifetime). The best evidence for an original, non-IP app is Finch: bootstrapped, subscription + generous free core, estimated around $1M+/month in 2026. Small cosmetic-led focus apps (Focus Friend) can chart #1 but earn modestly (~$100K/month estimate).

### Cited Findings
- **Pokémon Sleep**: AppMagic gross player spending $103.1M year 1, $79.7M year 2 (77% of year 1), $182.8M over 2 years; best month Oct 2024 at $8.2M, peaks during Legendary events. ([PocketGamer.biz, Jul 21 2025](https://www.pocketgamer.biz/pokmon-sleep-sleepwalks-to-1828m-in-two-years)); 3-year total $234.9M, year 3 $68.2M (-3.2% YoY). ([PocketGamer.biz, ~Jul 2026](https://www.pocketgamer.biz/pokmon-sleep-surpasses-230m-in-three-years/)); Appfigures (net of fees) puts it at ~$100M by July 2025 and ~$112M by ~Sept 2025, versus Sleep Cycle ~$37M cumulative and ~$1.1M/month (Oct 2025), down only slightly from $1.3M pre-launch: Pokémon Sleep grew the category rather than stealing users. ([Appfigures, Oct 3 2025](https://appfigures.com/resources/insights/20251003?f=1))
- Pokémon Sleep downloads: 10M (Aug 25 2023), 20M (Jun 25 2024), 30M (Apr 27 2026). ([Grokipedia, citing The Pokémon Company announcements](https://grokipedia.com/page/Pok%C3%A9mon_Sleep))
- **Pikmin Bloom**: AppMagic yearly revenue $8.4M (2022), $20.9M (2023), $33.4M (2024), $100M lifetime reached Dec 1 2025; installs roughly doubled 2022 to 2025 while revenue more than quadrupled, attributed to in-game monetisation changes; Nov 2025 installs 667,000 vs 4.6M peak in Nov 2021. ([PocketGamer.biz, Dec 2 2025](https://www.pocketgamer.biz/pikmin-bloom-hits-100m-after-four-years-as-2025-becomes-its-best-year-yet/)); 2025 full year $38.1M, H1 2026 $35.7M, lifetime $139.4M, Taiwan 52% of 2026 spending. ([PocketGamer.biz, 2026](https://www.pocketgamer.biz/pikmin-bloom-skyrockets-to-record-revenue-as-taiwanese-spending-surges-902/)); Sensor Tower gives a lower ~$84.8M lifetime as of Oct 2025 ([Grokipedia](https://grokipedia.com/page/Pikmin_Bloom))
- **Finch**: about 80,000 users early 2023 (company); Sensor Tower ~$380K/month (June 2025) and ~$1M/month plus ~300K iOS downloads/month (June 2026); 10M+ Play installs; ~766,000 US App Store ratings at 4.9 (Oct 22 2026); founders ex-Quora, App Store launch May 12 2021, only a small friends-and-family round end 2021. ([Review Rounds](https://review-rounds.com/finch-business-model-bootstrapped-self-care-pet-app/)); AppRank estimate $2.0M/month and 400K downloads (snapshot Jan 22 2026) ([AppRank](https://apprank.io/finch-self-care-pet)); "~$30-40M ARR", $0 VC, unconfirmed by Finch ([Sparrow Apps, Apr 1 2026](https://blog.sparrowapps.io/p/finch-how-a-self-care-app-hit-30m-arr-without-vc-money)); ~$12M annual revenue and 44 employees as of Aug 2025 (Tracxn via note.com) ([note.com](https://note.com/pubvoice/n/n9f2a0fe8d290?hl=en))
- Finch growth engine: Meta ads grew from 58 active creatives (Jan 2025) to 660 (Jan 2026), mostly UGC, reused on TikTok; web-to-app funnel; Apple Search Ads for brand protection. ([Sparrow Apps](https://blog.sparrowapps.io/p/finch-how-a-self-care-app-hit-30m-arr-without-vc-money))
- **Forest**: "Trusted by 60 million people since 2014", 1M+ ratings, 4.8 on the App Store, 2M+ real trees funded. ([forestapp.cc](https://forestapp.cc/llms-full.txt)); 2,153,829 trees as of Aug 2026 ([Focus Dog](https://focusdog.app/magazine/best-focus-pet-apps/)). No revenue estimate found.
- **Focus Friend**: reached #1 on the US App Store days after its Aug 2025 debut, above ChatGPT ([Yahoo Tech](https://tech.yahoo.com/apps/articles/hank-greens-focus-friend-unseated-170918601.html)); ~$100K revenue and ~200K downloads in a single month (Sensor Tower snapshot, ~2025) ([Sensor Tower](https://app.sensortower.com/overview/6742278016?country=US)); another source claims ~$100K monthly from 1.4M downloads ([builtbyfoundry](https://www.builtbyfoundry.io/blog/hank-green-focus-friend-app)); 1M+ installs ([Focus Dog](https://focusdog.app/magazine/best-focus-pet-apps/))
- RevenueCat 2026 report covers ~115,000 apps; Health & Fitness median download-to-paid reported at 2.9% vs 2.0% overall. ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps); [sahha.ai](https://sahha.ai/blog/health-app-monetization-first-month/))

### Inferences
- Finch's trajectory (bootstrapped, generous free core, subscription, earned-only cosmetics, heavy paid UGC acquisition) is the most transferable success story for an indie wellness game; but its scale came with a large ad spend, which a solo developer cannot match.
- Pikmin Bloom shows monetisation design (passes, event tickets) can quadruple revenue with flat installs; this is event/live-ops work, heavy for a solo dev.
- Forest's switch from one-time to subscription after 11 years and 60M users suggests one-time payment did not sustain the business long term, although no revenue figure confirms it.

### Gaps
- No revenue estimates found for Forest, Habitica, Flora, Study Bunny, Plant Nanny, Focus Plant, Tide, Fabulous or Focus Kingdom.
- Finch figures range from $12M to $40M/year; trackers disagree and Sensor Tower's "$12M lifetime" conflicts with "$1M/month". No figure is from Finch itself.
- No founder interview with hard numbers found for any of these apps; no GDC or Deconstructor of Fun teardown found in the time available.

## 3. Cosmetics without pay-to-win

### Takeaway
Cosmetics work as a secondary revenue line in this category, usually bought with an earned currency (Finch rainbow stones, Forest coins, Habitica gold) while real money goes to a subscription or to direct skin purchases (Focus Friend). No source gives the share of revenue that cosmetics represent. In the EU, any currency sold for real money now carries price-transparency expectations.

### Cited Findings
- Habitica's community wiki states that gems and subscriptions fund the game, there is no "pay to win" scenario, gem items are mostly cosmetic (quests are the main exception), and without that revenue Habitica could not keep nearly all features free. ([Habitica Wiki: Play to Win, Not Pay to Win](https://habitica.fandom.com/wiki/Play_to_Win,_Not_Pay_to_Win))
- Finch: rainbow stones are earned from positive habits and spent on clothes and furniture for the bird ([Internet Matters](https://www.internetmatters.org/advice/apps-and-platforms/wellbeing/finch/)); cosmetics cost 300-900 stones and there are no stone packs, energy systems or limited-time offers for sale; the author says Finch is "leaving money on the table" ([Sparrow Apps](https://blog.sparrowapps.io/p/finch-how-a-self-care-app-hit-30m-arr-without-vc-money)). Plus gives "more item slots in shops" and "extra customisation", so the subscription itself sells cosmetic breadth.
- Focus Friend sells skins directly for real money ($5.99 per celebrity bean skin), no ads. ([Yahoo Tech](https://tech.yahoo.com/apps/articles/hank-greens-focus-friend-unseated-170918601.html))
- Forest: coins earned from sessions buy ambient sounds and fund real trees; Plus triples coin earnings and unlocks all species. ([forestapp.cc](https://forestapp.cc/llms-full.txt))
- Pikmin Bloom's paid layer is largely décor, costumes and event rewards (Event Premium Pass, Community Day bundles, paid real-world events with special décor and Mii costumes). ([PocketGamer.biz](https://www.pocketgamer.biz/pikmin-bloom-hits-100m-after-four-years-as-2025-becomes-its-best-year-yet/))
- EU: the CPC Network adopted "Key Principles on In-Game Virtual Currencies" in March 2025 (non-binding): prices must be shown in both virtual and real money, no design forcing users to buy more currency than needed; currencies obtainable only through play are out of scope; action opened against Star Stable. ([Reed Smith](https://www.reedsmith.com/articles/qas-on-the-eu-consumer-protection-authorities-joint-guidance-paper/); [Linklaters](https://techinsights.linklaters.com/post/102k6t4/game-changer-eu-introduces-consumer-protection-guidance-for-in-game-virtual-curr); [European Commission, Jun 3 2025](https://commission.europa.eu/news-and-media/news/european-commission-hosts-stakeholders-talks-application-cpc-networks-key-principles-games-virtual-2025-06-03_en))

### Inferences
- For a "no pay-to-win" app launching in France, the simplest compliant pattern is: cosmetics priced directly in euros (one item, one price) or included in a subscription, and keep any in-app currency earn-only (then it falls outside the CPC principles).
- Finch's success without selling currency suggests cosmetics can be the reward for the habit rather than the revenue engine; the subscription carries revenue.

### Gaps
- No source quantifies the cosmetic share of revenue for any of these apps.
- No data on Focus Friend's split between skins and Pro.

## 4. Endowed progress, IKEA effect, paywall timing and trial end

### Takeaway
The lab evidence is solid (head-start doubles completion; self-built items are valued ~63% more, but only when completed). App industry evidence supports early (onboarding) paywalls and personalisation, but no study found tests a paywall that shows the user's own creation. Every app examined downgrades to free at trial or subscription end; none deletes or freezes the user's world, and the documented backlash is about billing and hidden trial terms, not about lost progress.

### Cited Findings
- Nunes & Drèze (2006, Journal of Consumer Research 32(4):504-512): 300 car-wash loyalty cards; a 10-stamp card with 2 free stamps got ~34% completion vs ~19% for a blank 8-stamp card with the same effort; customers sped up as they neared the goal; effect depends on the reason given for the head start and on the unit of progress. ([RePEc](https://ideas.repec.org/a/oup/jconrs/v32y2006i4p504-512.html); [changingminds summary](https://www.changingminds.org/explanations/theories/endowed_progress.htm))
- Norton, Mochon & Ariely (2012, Journal of Consumer Psychology 22(3):453-460): people valued their own assembled IKEA boxes, origami and Lego more; the effect appeared only when the build was completed successfully; willingness to pay ~63% more for a self-assembled box; partial builders paid less than full builders. ([Harvard DASH](https://dash.harvard.edu/entities/publication/73120378-ce76-6bd4-e053-0100007fdf3b); [Colby CogBlog](https://web.colby.edu/cogblog/?p=2602); [Wikipedia](https://en.wikipedia.org/wiki/IKEA_effect)); a follow-up links the premium to feelings of competence ([Mochon, Norton, Ariely 2012](https://dash.harvard.edu/bitstream/1/11320608/1/mochon,norton,ariely_bolstering.pdf))
- RevenueCat: one app's onboarding paywall drove over half of its trial conversions; it recommends using goals collected in onboarding to personalise the paywall. ([RevenueCat codelab](https://revenuecat.github.io/codelabs/monetization-strategies.html)); RevenueCat engineering post on generating paywall copy from onboarding answers ([RevenueCat blog](https://www.revenuecat.com/blog/engineering/how-to-create-ultra-personalized-paywalls-with-apple-s-foundation-models))
- RevenueCat 2026 data: 82.1% of Health & Fitness trial starts happen on Day 0 ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps)); H&F median trial-to-paid 37.7%, top quartile 51.4% ([sahha.ai, secondary](https://sahha.ai/blog/health-app-monetization-first-month/)); H&F trials of 5-9 days convert at 46.8% vs 40.4% for 10-16 days ([RevenueCat trial length post](https://www.revenuecat.com/blog/growth/free-trial-length)); hard-paywall apps reach a 10.7% median Day-35 conversion vs 2.1% for freemium (correlational, secondary) ([revenuedot](https://revenuedot.app/blog/paywall-best-practices-2026)); 55% of 3-day trial cancellations happen on Day 0 ([setgreet citing RevenueCat](https://www.setgreet.com/blog/onboarding-paywall-placement))
- Trial and subscription end in practice: Forest "returns to Free" ([forestapp.cc](https://forestapp.cc/llms-full.txt)); Finch drops to the free app, and its 3-day trial ends without converting ([recurdash](https://recurdash.com/guides/how-to-cancel-finch)). No examined app removes built content.
- Backlash cases are about billing: Fabulous trial charges and failed refunds ([PissedConsumer](https://www.pissedconsumer.com/fabulous/RT-F.html); [justuseapp](https://justuseapp.com/en/app/1203637303/fabulous-daily-routine-planner/reviews)); hard paywalls "bring backlash from the stores, ratings will suffer" ([Growth Gems](https://growthgems.substack.com/p/should-you-have-a-hard-paywall)); users who feel an app marketed as free is a "bait and switch" leave the harshest reviews ([unstar.app, vendor data](https://unstar.app/blog/app-onboarding-mistakes-users-hate-2026)); unclear trial terms show up "a week later as refunds, chargebacks and one-star reviews", and a close button hidden for 5 seconds yields more accidental trials, refunds and 1-star reviews (one of these two vendor blogs; the search tool did not pin which says which: [funnelfox](https://blog.funnelfox.com/keeping-users-after-first-payment/), [applica](https://applica.agency/blog/mobile-paywall-design-best-practices))
- Forest: legacy Pro buyers complain they were not moved to Plus benefits; an AI-generated audit page reports the change "alienating long-time buyers" (low-quality source). ([marlvel.ai, May 2026](https://marlvel.ai/apps/forest-focus-for-productivity))

### Inferences
- Applied to Calamity: the IKEA effect argues for asking only after the user has completed something visible (a first building or tier), not mid-build, since partial builds earn less attachment.
- Because Day 0 dominates trial starts, a paywall shown later (after a first built milestone) trades volume for fit; there is no data to say which wins for a world-builder, so it is a test, not a rule.
- The safe trial-end pattern in this category is "downgrade, keep everything built". Freezing or damaging a user's city to force payment has no precedent found and would sit close to the "bait and switch" complaints.

### Gaps
- No A/B test or case study found that measures a paywall showing the user's own creation (pet, city, garden).
- No documented case found of a wellness game deleting or freezing progress at trial end, nor any store policy action about it.
- The 34%/19% figures come from a secondary summary, not the paper itself.

## 5. Cozy, subscription-averse audiences: lifetime and one-time options

### Takeaway
Indies in this niche commonly answer subscription fatigue with a lifetime unlock alongside the subscription (Focus Plant $69.99, Focus Friend, Focus Dog, Focus Kingdom since Oct 2026) and with a free core that is genuinely usable (Finch, Habitica, Forest free tier). Lifetime is a minority of plans offered across apps (5-18%). The largest players went the other way: Forest dropped one-time Pro for a subscription.

### Cited Findings
- RevenueCat 2026: lifetime products shown by 5-18% of apps depending on category (Gaming highest, Shopping lowest); annual plans shown by 28-44%, Health & Fitness highest. ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps))
- Lifetime options: Focus Plant "Lifetime Upgrade" $69.99 next to $4.99/month ([mwm.ai](https://mwm.ai/apps/focus-plant-forest-phone-lock/1459096306)); Focus Friend Pro monthly, yearly or one-off lifetime; Focus Dog Pro subscription or lifetime ([Focus Dog](https://focusdog.app/magazine/best-focus-pet-apps/)); Focus Kingdom added lifetime in v1.0.119, 21 Oct 2026 ([App Store MX](https://apps.apple.com/mx/app/focus-kingdom/id6762085398)); focus tools outside games also sell lifetime (Freedom $99.50, Declutter The Mind $219, Cold Turkey $39 one-time, July 2026) ([Declutter The Mind](https://declutterthemind.com/blog/best-apps-for-focus))
- One-time only: Study Bunny (ads + one-off purchases, no subscription) ([Focus Dog](https://focusdog.app/magazine/best-focus-pet-apps/))
- A 1-3 star review analysis described Forest as the popular focus app that "largely avoids the subscription backlash" thanks to its one-time purchase (written before or around the switch). ([unstar.app](https://unstar.app/blog/opal-forest-freedom-one-sec-jomo-screen-time-apps-ranked-2026)); a Jan 2025 Reddit commenter preferred Pro to Plus ([Reddit mirror](https://axebps-redlib.hf.space/r/forestapp/comments/1i0c48a/all_users_can_purchase_plus_exclusive_trees_and))
- Finch softens the subscription with a 3-day trial that ends without charging, a Family plan and a "Guardian Program" tier. ([recurdash](https://recurdash.com/guides/how-to-cancel-finch); [appstoreprice.org](https://appstoreprice.org/en/apps/1528595748))
- Lifetime risk: Lose It lifetime buyers report no refund after the app changed. ([Trustpilot](https://nl.trustpilot.com/review/loseit.com))

### Inferences
- A subscription plus a clearly priced lifetime unlock (roughly 2 to 3 years of annual) is the norm among small cozy focus apps; it costs little to offer and answers the "no subscription" crowd.
- Forest's move and Finch's revenue suggest recurring revenue is what sustains these apps over years; lifetime works best as an option, not the only offer.

### Gaps
- No data on what share of revenue lifetime purchases bring in for any cozy wellness app.
- No survey found specifically on cozy-game players' attitude to subscriptions in wellness apps.
