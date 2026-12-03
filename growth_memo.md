# Growth Memo: Simplified Onboarding Screen
**To:** Head of Growth | **From:** Growth Analytics | **Data:** 3,000 sign-ups (Jan–Apr 2026), A/B test, seed-77 dataset

## Result
Group B (simplified sign-up screen) converted at **13.81%** (215 / 1,557) versus **10.46%** for control A (151 / 1,443): **+3.34 percentage points, a +32% relative lift**. The difference is statistically significant (chi-square = 7.82, p = 0.005). The 95% confidence interval for the gap is **+1.0 to +5.7 pp**. The groups are balanced on county, acquisition channel and signup month.

## Impact
Per **10,000 new sign-ups**, the new screen would add about **334 extra converted users** (plausible range 101–567). If each extra converted user behaves like an average activated PesaPap user (about KES 4,034 GMV to date), that is roughly **KES 1.3M of additional GMV per 10,000 sign-ups** (range ≈ KES 0.4M–2.3M). This is GMV, not revenue, and is an upper-end illustration because it assumes marginal converts are as valuable as existing users.
Context from the wider scorecard: 90.5% of sign-ups activate, May 2026 MAU was 1,690, and GMV reached KES 10.96M on valid transactions. The funnel is healthy after sign-up, so the onboarding step is where the measurable upside sits.

## Recommendation
**Roll out the simplified screen, in stages.** Ramp to 100% over two weeks while keeping a 10% control holdout for 4 weeks to confirm the lift and to check that converted users transact at normal rates. Proceed unless the holdout lift falls below +1 pp or downstream activity per converted user drops materially. Meanwhile ask Engineering to fix the date-integrity issue below.

## Caveats
- **Wide interval:** the true lift could be as small as +1 pp or as large as +5.7 pp. The test could only reliably detect about 3.3 pp, so the observed effect sits near the edge of what this sample resolves.
- **Mild group imbalance:** B holds 51.9% of users (sample-ratio p = 0.039). Not alarming by the usual 0.001 standard, but assignment and logging should be verified.
- **Conversion ≠ value:** the experiment records conversion only. We have not shown that B-converts transact as much as A-converts, hence the holdout.
- **Data-quality issue:** 31.1% of transactions (3,737; 31.4% of value; 1,749 users) are dated *before* the user's signup date. They were excluded from all KPIs, so GMV and activity figures are conservative and depend on that choice. The cause (wrong signup date vs. wrong transaction date) is unknown.
- **Short window:** 4.5 months of data, with Jan and Jun partial. Month-over-month growth mainly reflects the growing user base, not a change in per-user behaviour, and retention beyond 5 months is unknown.
